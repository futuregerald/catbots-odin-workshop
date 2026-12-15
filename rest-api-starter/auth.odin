package rest_api

import "core:crypto"
import "core:crypto/hmac"
import "core:encoding/hex"
import "core:math"
import "core:mem"
import "core:strings"
import "core:sync"
import "core:time"

MAX_RATE_LIMIT_BUCKETS :: 1024
MAX_BUCKET_KEY_LEN     :: 64
STALE_BUCKET_NS        :: i64(60_000_000_000)

Token_Bucket :: struct {
	tokens:         f64,
	last_refill_ns: i64,
}

Rate_Limiter :: struct {
	mu:             sync.Mutex,
	capacity:       f64,
	refill_per_sec: f64,
	buckets:        map[string]Token_Bucket,
	alloc:          mem.Allocator,
}

// Computes lowercase hex HMAC-SHA256.
// Note Odin's verified argument order: hmac.sum(algorithm, dst, msg, key) — msg BEFORE key!
compute_hmac_hex :: proc(msg, key: []byte, alloc: mem.Allocator) -> string {
	mac: [32]byte
	hmac.sum(.SHA256, mac[:], msg, key)
	encoded := hex.encode(mac[:], alloc)
	return string(encoded)
}

// Verifies an X-Signature header (supports raw hex or "sha256=<hex>") in constant time.
// crypto.compare_constant_time returns int (1 if equal, 0 otherwise).
verify_hmac_signature :: proc(msg, key: []byte, sig_header: string) -> bool {
	trimmed := strings.trim_space(sig_header)
	if strings.has_prefix(trimmed, "sha256=") {
		trimmed = trimmed[len("sha256="):]
	}
	if len(trimmed) != 64 {
		return false
	}

	mac: [32]byte
	hmac.sum(.SHA256, mac[:], msg, key)

	provided, dec_err := hex.decode(transmute([]byte)trimmed, context.temp_allocator)
	if dec_err != nil || len(provided) != len(mac) {
		return false
	}
	return crypto.compare_constant_time(mac[:], provided) == 1
}

rate_limiter_init :: proc(rl: ^Rate_Limiter, capacity, refill_per_sec: f64, alloc: mem.Allocator) {
	rl.capacity = max(capacity, 1.0)
	rl.refill_per_sec = max(refill_per_sec, 0.1)
	rl.alloc = alloc
	rl.buckets = make(map[string]Token_Bucket, 16, alloc)
}

rate_limiter_destroy :: proc(rl: ^Rate_Limiter) {
	if sync.guard(&rl.mu) {
		for k in rl.buckets {
			delete(k, rl.alloc)
		}
		delete(rl.buckets)
	}
}

@(private = "file")
evict_buckets_locked :: proc(rl: ^Rate_Limiter, now_ns: i64) {
	if len(rl.buckets) < MAX_RATE_LIMIT_BUCKETS {
		return
	}

	stale: [64]string
	stale_count := 0
	for k, b in rl.buckets {
		is_stale := (now_ns - b.last_refill_ns > STALE_BUCKET_NS)
		if !is_stale && now_ns > b.last_refill_ns {
			elapsed_sec := f64(now_ns - b.last_refill_ns) / 1e9
			if b.tokens + elapsed_sec * rl.refill_per_sec >= rl.capacity {
				is_stale = true
			}
		}
		if is_stale && stale_count < len(stale) {
			stale[stale_count] = k
			stale_count += 1
		}
	}
	for i in 0 ..< stale_count {
		k := stale[i]
		delete_key(&rl.buckets, k)
		delete(k, rl.alloc)
	}

	for len(rl.buckets) >= MAX_RATE_LIMIT_BUCKETS {
		oldest_key := ""
		oldest_ns: i64 = max(i64)
		found_oldest := false
		for k, b in rl.buckets {
			if !found_oldest || b.last_refill_ns < oldest_ns {
				oldest_ns = b.last_refill_ns
				oldest_key = k
				found_oldest = true
			}
		}
		if !found_oldest {
			break
		}
		delete_key(&rl.buckets, oldest_key)
		delete(oldest_key, rl.alloc)
	}
}

rate_limiter_allow :: proc(rl: ^Rate_Limiter, client_key: string, now_ns_in: i64 = 0) -> (allowed: bool, retry_after_sec: int) {
	now_ns := now_ns_in if now_ns_in > 0 else time.to_unix_nanoseconds(time.now())
	key := client_key if len(client_key) > 0 else "unknown"
	if len(key) > MAX_BUCKET_KEY_LEN {
		key = key[:MAX_BUCKET_KEY_LEN]
	}

	if sync.guard(&rl.mu) {
		_, exists := rl.buckets[key]
		if !exists {
			evict_buckets_locked(rl, now_ns)
			key_copy := strings.clone(key, rl.alloc)
			rl.buckets[key_copy] = Token_Bucket{
				tokens         = rl.capacity,
				last_refill_ns = now_ns,
			}
		}

		bucket := &rl.buckets[key]
		if now_ns > bucket.last_refill_ns {
			elapsed_sec := f64(now_ns - bucket.last_refill_ns) / 1e9
			bucket.tokens = min(rl.capacity, bucket.tokens + elapsed_sec * rl.refill_per_sec)
			bucket.last_refill_ns = now_ns
		}

		if bucket.tokens >= 1.0 {
			bucket.tokens -= 1.0
			return true, 0
		}

		needed := 1.0 - bucket.tokens
		wait_sec := int(math.ceil(needed / rl.refill_per_sec))
		return false, max(wait_sec, 1)
	}
	return false, 1
}
