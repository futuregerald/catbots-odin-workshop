package rest_api

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:os"
import "core:slice"
import "core:strings"
import "core:sync"
import "core:time"

Score_Entry :: struct {
	id:         int    `json:"id"`,
	player:     string `json:"player"`,
	game:       string `json:"game"`,
	score:      int    `json:"score"`,
	created_at: i64    `json:"createdAt"`,
}

@(private = "file")
Store_Snapshot :: struct {
	next_id: int           `json:"nextId"`,
	entries: []Score_Entry `json:"entries"`,
}

// Thread-safe leaderboard store backed by RW_Mutex + atomic temp-file-rename JSON snapshots.
//
// C FFI SQLite Seam:
// To swap JSON snapshots for SQLite without changing router.odin or api_test.odin,
// keep store_init / store_destroy / store_add_score / store_list_by_game identical and
// bind SQLite via Odin's foreign import:
//
//   foreign import sqlite "system:sqlite3"
//   foreign sqlite {
//       sqlite3_open  :: proc "c" (filename: cstring, db: ^rawptr) -> i32 ---
//       sqlite3_close :: proc "c" (db: rawptr) -> i32 ---
//       sqlite3_exec  :: proc "c" (db: rawptr, sql: cstring, cb: rawptr, arg: rawptr, errmsg: ^cstring) -> i32 ---
//   }
Score_Store :: struct {
	rw:        sync.RW_Mutex,
	alloc:     mem.Allocator,
	data_file: string,
	next_id:   int,
	entries:   [dynamic]Score_Entry,
}

store_init :: proc(s: ^Score_Store, data_file: string, alloc: mem.Allocator) {
	s.alloc = alloc
	s.next_id = 1
	s.entries = make([dynamic]Score_Entry, 0, 32, alloc)
	if len(data_file) > 0 {
		s.data_file = strings.clone(data_file, alloc)
		_ = store_load_from_file(s)
	}
}

store_destroy :: proc(s: ^Score_Store) {
	if sync.rw_mutex_guard(&s.rw) {
		for e in s.entries {
			delete(e.player, s.alloc)
			delete(e.game, s.alloc)
		}
		delete(s.entries)
		delete(s.data_file, s.alloc)
		s.data_file = ""
	}
}

store_load_from_file :: proc(s: ^Score_Store) -> bool {
	if len(s.data_file) == 0 || !os.exists(s.data_file) {
		return false
	}
	raw, read_err := os.read_entire_file(s.data_file, context.temp_allocator)
	if read_err != nil || len(raw) == 0 {
		return false
	}
	snap: Store_Snapshot
	if err := json.unmarshal(raw, &snap, allocator = context.temp_allocator); err != nil {
		return false
	}
	if sync.rw_mutex_guard(&s.rw) {
		for e in s.entries {
			delete(e.player, s.alloc)
			delete(e.game, s.alloc)
		}
		clear(&s.entries)
		max_id := 0
		for e in snap.entries {
			cloned := Score_Entry{
				id         = e.id,
				player     = strings.clone(e.player, s.alloc),
				game       = strings.clone(e.game, s.alloc),
				score      = e.score,
				created_at = e.created_at,
			}
			append(&s.entries, cloned)
			if e.id > max_id {
				max_id = e.id
			}
		}
		s.next_id = max(snap.next_id, max_id + 1)
	}
	return true
}

@(private = "file")
persist_locked :: proc(s: ^Score_Store) -> bool {
	if len(s.data_file) == 0 {
		return true
	}
	snap := Store_Snapshot{
		next_id = s.next_id,
		entries = s.entries[:],
	}
	raw, err := json.marshal(snap, {pretty = true}, context.temp_allocator)
	if err != nil {
		return false
	}
	tmp_path := fmt.tprintf("%s.tmp", s.data_file)
	if w_err := os.write_entire_file(tmp_path, raw); w_err != nil {
		return false
	}
	if r_err := os.rename(tmp_path, s.data_file); r_err != nil {
		_ = os.remove(tmp_path)
		return false
	}
	return true
}

store_add_score :: proc(s: ^Score_Store, player, game: string, score: int, out_alloc: mem.Allocator) -> (created: Score_Entry, persisted: bool) {
	if sync.rw_mutex_guard(&s.rw) {
		entry := Score_Entry{
			id         = s.next_id,
			player     = strings.clone(player, s.alloc),
			game       = strings.clone(game, s.alloc),
			score      = score,
			created_at = time.to_unix_seconds(time.now()),
		}
		s.next_id += 1
		append(&s.entries, entry)
		persisted = persist_locked(s)

		created = Score_Entry{
			id         = entry.id,
			player     = strings.clone(entry.player, out_alloc),
			game       = strings.clone(entry.game, out_alloc),
			score      = entry.score,
			created_at = entry.created_at,
		}
	}
	return created, persisted
}

store_list_by_game :: proc(s: ^Score_Store, game_filter: string, limit: int, out_alloc: mem.Allocator) -> []Score_Entry {
	out := make([dynamic]Score_Entry, 0, 16, out_alloc)
	if sync.rw_mutex_shared_guard(&s.rw) {
		for e in s.entries {
			if len(game_filter) > 0 && e.game != game_filter {
				continue
			}
			append(&out, Score_Entry{
				id         = e.id,
				player     = strings.clone(e.player, out_alloc),
				game       = strings.clone(e.game, out_alloc),
				score      = e.score,
				created_at = e.created_at,
			})
		}
	}
	slice.sort_by(out[:], proc(a, b: Score_Entry) -> bool {
		if a.score != b.score {
			return a.score > b.score
		}
		return a.id < b.id
	})
	if limit > 0 && len(out) > limit {
		return out[:limit]
	}
	return out[:]
}
