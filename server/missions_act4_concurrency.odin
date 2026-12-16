package workshop_server

import "core:mem"

@(private = "file")
M18_STARTER :: `package main

import "core:sync"
import "core:thread"

ITERATIONS :: 4000

// BUG: Unsynchronized read-yield-write on s.count causes lost updates (data race)!
arm_worker :: proc(s: ^Shared_Hopper) {
	for i in 0 ..< s.iterations {
		tmp := s.count
		if i % 8 == 0 {
			thread.yield()
		}
		s.count = tmp + 1
	}
}

run_dual_arms :: proc(iterations: int) -> (actual: int, used_mutex: bool) {
	hopper := Shared_Hopper{iterations = iterations}
	t1 := thread.create_and_start_with_poly_data(&hopper, arm_worker)
	t2 := thread.create_and_start_with_poly_data(&hopper, arm_worker)
	thread.join(t1)
	thread.join(t2)
	thread.destroy(t1)
	thread.destroy(t2)
	_ = sync.Mutex{}
	return hopper.count, false
}
`

@(private = "file")
M18_SOLUTION :: `package main

import "core:sync"
import "core:thread"

ITERATIONS :: 4000

arm_worker :: proc(s: ^Shared_Hopper) {
	for _ in 0 ..< s.iterations {
		if sync.guard(&s.mu) {
			s.count += 1
		}
	}
}

run_dual_arms :: proc(iterations: int) -> (actual: int, used_mutex: bool) {
	hopper := Shared_Hopper{iterations = iterations}
	t1 := thread.create_and_start_with_poly_data(&hopper, arm_worker)
	t2 := thread.create_and_start_with_poly_data(&hopper, arm_worker)
	thread.join(t1)
	thread.join(t2)
	thread.destroy(t1)
	thread.destroy(t2)
	return hopper.count, true
}
`

@(private = "file")
M18_DARE_NO_JOIN :: `package main

import "core:sync"
import "core:thread"
import "core:time"

ITERATIONS :: 4000

arm_worker :: proc(s: ^Shared_Hopper) {
	time.sleep(20 * time.Millisecond)
	for _ in 0 ..< s.iterations {
		if sync.guard(&s.mu) {
			s.count += 1
		}
	}
}

run_dual_arms :: proc(iterations: int) -> (actual: int, used_mutex: bool) {
	hopper := Shared_Hopper{iterations = iterations}
	t1 := thread.create_and_start_with_poly_data(&hopper, arm_worker)
	t2 := thread.create_and_start_with_poly_data(&hopper, arm_worker)
	// Reading hopper.count BEFORE calling thread.join returns a stale partial count!
	early_count := 0
	if sync.guard(&hopper.mu) {
		early_count = hopper.count
	}
	thread.join(t1)
	thread.join(t2)
	thread.destroy(t1)
	thread.destroy(t2)
	return early_count, true
}
`

@(private = "file")
M18_SOURCE_DIVE_EXCERPT :: `// core/sync/primitives.odin
@(deferred_in=mutex_unlock)
mutex_guard :: proc(m: ^Mutex) -> bool {
    mutex_lock(m)
    return true
}
guard :: proc{mutex_guard, rw_mutex_guard, recursive_mutex_guard}
// Every thread.create_and_start_* must be paired with thread.join + thread.destroy!`

@(private = "file")
M19_STARTER :: `package main

import "core:sync/chan"
import "core:thread"

PARCEL_COUNT :: 8
BUF_CAP      :: 4

Producer_Ctx :: struct {
	tx:    chan.Chan(Parcel, .Send),
	ch:    chan.Chan(Parcel),
	count: int,
}

producer_proc :: proc(ctx: ^Producer_Ctx) {
	for i in 1 ..= ctx.count {
		_ = chan.send(ctx.tx, Parcel{id = i, weight = i * 10})
	}
	// BUG: Forgot chan.close(ctx.ch) — consumer's recv loop stalls forever!
}

pipe_parcels :: proc(count: int, buf_cap: int) -> (sent, received: int, closed_ok: bool) {
	ch, err := chan.create(chan.Chan(Parcel), buf_cap, context.allocator)
	if err != nil {
		return 0, 0, false
	}
	defer chan.destroy(ch)

	pctx := Producer_Ctx{
		tx    = chan.as_send(ch),
		ch    = ch,
		count = count,
	}
	prod := thread.create_and_start_with_poly_data(&pctx, producer_proc)

	rx := chan.as_recv(ch)
	for p in chan.recv(rx) {
		if p.weight > 0 {
			received += 1
		}
	}

	thread.join(prod)
	thread.destroy(prod)
	return count, received, true
}
`

@(private = "file")
M19_SOLUTION :: `package main

import "core:sync/chan"
import "core:thread"

PARCEL_COUNT :: 8
BUF_CAP      :: 4

Producer_Ctx :: struct {
	tx:    chan.Chan(Parcel, .Send),
	ch:    chan.Chan(Parcel),
	count: int,
}

producer_proc :: proc(ctx: ^Producer_Ctx) {
	for i in 1 ..= ctx.count {
		_ = chan.send(ctx.tx, Parcel{id = i, weight = i * 10})
	}
	chan.close(ctx.ch)
}

pipe_parcels :: proc(count: int, buf_cap: int) -> (sent, received: int, closed_ok: bool) {
	ch, err := chan.create(chan.Chan(Parcel), buf_cap, context.allocator)
	if err != nil {
		return 0, 0, false
	}
	defer chan.destroy(ch)

	pctx := Producer_Ctx{
		tx    = chan.as_send(ch),
		ch    = ch,
		count = count,
	}
	prod := thread.create_and_start_with_poly_data(&pctx, producer_proc)

	rx := chan.as_recv(ch)
	for p in chan.recv(rx) {
		if p.weight > 0 {
			received += 1
		}
	}

	thread.join(prod)
	thread.destroy(prod)
	return count, received, true
}
`

@(private = "file")
M19_DARE_TINY_BUF :: `package main

import "core:sync/chan"
import "core:thread"

PARCEL_COUNT :: 32
BUF_CAP      :: 1

Producer_Ctx :: struct {
	tx:    chan.Chan(Parcel, .Send),
	ch:    chan.Chan(Parcel),
	count: int,
}

producer_proc :: proc(ctx: ^Producer_Ctx) {
	for i in 1 ..= ctx.count {
		_ = chan.send(ctx.tx, Parcel{id = i, weight = i * 10})
	}
	chan.close(ctx.ch)
}

pipe_parcels :: proc(count: int, buf_cap: int) -> (sent, received: int, closed_ok: bool) {
	ch, err := chan.create(chan.Chan(Parcel), buf_cap, context.allocator)
	if err != nil {
		return 0, 0, false
	}
	defer chan.destroy(ch)

	pctx := Producer_Ctx{
		tx    = chan.as_send(ch),
		ch    = ch,
		count = count,
	}
	prod := thread.create_and_start_with_poly_data(&pctx, producer_proc)

	rx := chan.as_recv(ch)
	for p in chan.recv(rx) {
		if p.weight > 0 {
			received += 1
		}
	}

	thread.join(prod)
	thread.destroy(prod)
	return count, received, true
}
`

@(private = "file")
M19_SOURCE_DIVE_EXCERPT :: `// core/sync/chan/chan.odin
Chan :: struct($T: typeid, $D: Direction = .Both) {
    using impl: ^Raw_Chan,
}
// Because Chan embeds ^Raw_Chan, ALWAYS pass ch BY VALUE to chan.close(ch)
// and chan.destroy(ch) — never &ch! Use chan.as_send / chan.as_recv for directional safety.`

@(private = "file")
M20_STARTER :: `package main

import "core:fmt"
import "core:mem/virtual"
import "core:sync"
import "core:sync/chan"
import "core:thread"

WORKERS :: 4
JOBS    :: 24

Manifold_Job_Ctx :: struct {
	tx:      chan.Chan(int, .Send),
	wg:      ^sync.Wait_Group,
	tracker: ^Manifold_Tracker,
}

manifold_task :: proc(task: thread.Task) {
	ctx := (^Manifold_Job_Ctx)(task.data)
	defer sync.wait_group_done(ctx.wg)

	// BUG 1: Per-worker virtual.Arena is created but never destroyed -> leaks every task!
	local_arena: virtual.Arena
	scratch_alloc := init_worker_arena(&local_arena, ctx.tracker)
	label := fmt.aprintf("parcel-%d", task.user_index, allocator = scratch_alloc)
	_ = chan.send(ctx.tx, len(label) + task.user_index)
}

// BUG 2: Missing worker_count <= 0 guard before thread.pool_init (which clamps to 1)!
run_sorting_manifold :: proc(worker_count, job_count: int, tracker: ^Manifold_Tracker) -> (jobs_done, total_checksum: int) {
	ch, err := chan.create(chan.Chan(int), job_count, context.allocator)
	if err != nil {
		return 0, 0
	}
	defer chan.destroy(ch)

	pool: thread.Pool
	thread.pool_init(&pool, context.allocator, worker_count)
	defer thread.pool_destroy(&pool)
	thread.pool_start(&pool)

	wg: sync.Wait_Group
	sync.wait_group_add(&wg, job_count)

	ctx := Manifold_Job_Ctx{
		tx      = chan.as_send(ch),
		wg      = &wg,
		tracker = tracker,
	}
	for i in 1 ..= job_count {
		thread.pool_add_task(&pool, context.allocator, manifold_task, &ctx, i)
	}

	sync.wait_group_wait(&wg)
	thread.pool_finish(&pool)
	chan.close(ch)

	rx := chan.as_recv(ch)
	for val in chan.recv(rx) {
		jobs_done += 1
		total_checksum += val
	}
	return jobs_done, total_checksum
}
`

@(private = "file")
M20_SOLUTION :: `package main

import "core:fmt"
import "core:mem/virtual"
import "core:sync"
import "core:sync/chan"
import "core:thread"

WORKERS :: 4
JOBS    :: 24

Manifold_Job_Ctx :: struct {
	tx:      chan.Chan(int, .Send),
	wg:      ^sync.Wait_Group,
	tracker: ^Manifold_Tracker,
}

manifold_task :: proc(task: thread.Task) {
	ctx := (^Manifold_Job_Ctx)(task.data)
	defer sync.wait_group_done(ctx.wg)

	local_arena: virtual.Arena
	scratch_alloc := init_worker_arena(&local_arena, ctx.tracker)
	defer destroy_worker_arena(&local_arena, ctx.tracker)

	label := fmt.aprintf("parcel-%d", task.user_index, allocator = scratch_alloc)
	_ = chan.send(ctx.tx, len(label) + task.user_index)
}

run_sorting_manifold :: proc(worker_count, job_count: int, tracker: ^Manifold_Tracker) -> (jobs_done, total_checksum: int) {
	if worker_count <= 0 || job_count <= 0 {
		return 0, 0
	}

	ch, err := chan.create(chan.Chan(int), job_count, context.allocator)
	if err != nil {
		return 0, 0
	}
	defer chan.destroy(ch)

	pool: thread.Pool
	thread.pool_init(&pool, context.allocator, worker_count)
	defer thread.pool_destroy(&pool)
	thread.pool_start(&pool)

	wg: sync.Wait_Group
	sync.wait_group_add(&wg, job_count)

	ctx := Manifold_Job_Ctx{
		tx      = chan.as_send(ch),
		wg      = &wg,
		tracker = tracker,
	}
	for i in 1 ..= job_count {
		thread.pool_add_task(&pool, context.allocator, manifold_task, &ctx, i)
	}

	sync.wait_group_wait(&wg)
	thread.pool_finish(&pool)
	chan.close(ch)

	rx := chan.as_recv(ch)
	for val in chan.recv(rx) {
		jobs_done += 1
		total_checksum += val
	}
	return jobs_done, total_checksum
}
`

@(private = "file")
M20_DARE_ZERO :: `package main

import "core:fmt"
import "core:mem/virtual"
import "core:sync"
import "core:sync/chan"
import "core:thread"

WORKERS :: 0
JOBS    :: 24

Manifold_Job_Ctx :: struct {
	tx:      chan.Chan(int, .Send),
	wg:      ^sync.Wait_Group,
	tracker: ^Manifold_Tracker,
}

manifold_task :: proc(task: thread.Task) {
	ctx := (^Manifold_Job_Ctx)(task.data)
	defer sync.wait_group_done(ctx.wg)

	local_arena: virtual.Arena
	scratch_alloc := init_worker_arena(&local_arena, ctx.tracker)
	defer destroy_worker_arena(&local_arena, ctx.tracker)

	label := fmt.aprintf("parcel-%d", task.user_index, allocator = scratch_alloc)
	_ = chan.send(ctx.tx, len(label) + task.user_index)
}

run_sorting_manifold :: proc(worker_count, job_count: int, tracker: ^Manifold_Tracker) -> (jobs_done, total_checksum: int) {
	if worker_count <= 0 || job_count <= 0 {
		return 0, 0
	}

	ch, err := chan.create(chan.Chan(int), job_count, context.allocator)
	if err != nil {
		return 0, 0
	}
	defer chan.destroy(ch)

	pool: thread.Pool
	thread.pool_init(&pool, context.allocator, worker_count)
	defer thread.pool_destroy(&pool)
	thread.pool_start(&pool)

	wg: sync.Wait_Group
	sync.wait_group_add(&wg, job_count)

	ctx := Manifold_Job_Ctx{
		tx      = chan.as_send(ch),
		wg      = &wg,
		tracker = tracker,
	}
	for i in 1 ..= job_count {
		thread.pool_add_task(&pool, context.allocator, manifold_task, &ctx, i)
	}

	sync.wait_group_wait(&wg)
	thread.pool_finish(&pool)
	chan.close(ch)

	rx := chan.as_recv(ch)
	for val in chan.recv(rx) {
		jobs_done += 1
		total_checksum += val
	}
	return jobs_done, total_checksum
}
`

@(private = "file")
M20_DARE_OVERDRIVE :: `package main

import "core:fmt"
import "core:mem/virtual"
import "core:sync"
import "core:sync/chan"
import "core:thread"

WORKERS :: 64
JOBS    :: 24

Manifold_Job_Ctx :: struct {
	tx:      chan.Chan(int, .Send),
	wg:      ^sync.Wait_Group,
	tracker: ^Manifold_Tracker,
}

manifold_task :: proc(task: thread.Task) {
	ctx := (^Manifold_Job_Ctx)(task.data)
	defer sync.wait_group_done(ctx.wg)

	local_arena: virtual.Arena
	scratch_alloc := init_worker_arena(&local_arena, ctx.tracker)
	defer destroy_worker_arena(&local_arena, ctx.tracker)

	label := fmt.aprintf("parcel-%d", task.user_index, allocator = scratch_alloc)
	_ = chan.send(ctx.tx, len(label) + task.user_index)
}

run_sorting_manifold :: proc(worker_count, job_count: int, tracker: ^Manifold_Tracker) -> (jobs_done, total_checksum: int) {
	if worker_count <= 0 || job_count <= 0 {
		return 0, 0
	}

	ch, err := chan.create(chan.Chan(int), job_count, context.allocator)
	if err != nil {
		return 0, 0
	}
	defer chan.destroy(ch)

	pool: thread.Pool
	thread.pool_init(&pool, context.allocator, worker_count)
	defer thread.pool_destroy(&pool)
	thread.pool_start(&pool)

	wg: sync.Wait_Group
	sync.wait_group_add(&wg, job_count)

	ctx := Manifold_Job_Ctx{
		tx      = chan.as_send(ch),
		wg      = &wg,
		tracker = tracker,
	}
	for i in 1 ..= job_count {
		thread.pool_add_task(&pool, context.allocator, manifold_task, &ctx, i)
	}

	sync.wait_group_wait(&wg)
	thread.pool_finish(&pool)
	chan.close(ch)

	rx := chan.as_recv(ch)
	for val in chan.recv(rx) {
		jobs_done += 1
		total_checksum += val
	}
	return jobs_done, total_checksum
}
`

@(private = "file")
M21_STARTER :: `package main

import "core:sync"
import "core:time"

// BUG 1: Naive non-atomic check-then-write clobbers a higher peak written by another thread!
atomic_update_max :: proc(target: ^i64, candidate: i64) -> bool {
	cur := target^
	if candidate <= cur {
		return false
	}
	if candidate < 5000 {
		time.sleep(8 * time.Millisecond)
	}
	target^ = candidate
	return true
}

// BUG 2: Ignores stop_flag instead of exiting cooperatively on sync.atomic_load(stop_flag)!
run_drain_worker :: proc(w: ^Valve_Worker) {
	w.arena_open = true
	for i in 0 ..< 40 {
		_ = sync.atomic_add(w.ticks, 1) // returns PREVIOUS value!
		time.sleep(1 * time.Millisecond)
		if i == 39 {
			// Forced stop without draining cleanly!
			return
		}
	}
	w.arena_open = false
	w.drained = true
}
`

@(private = "file")
M21_SOLUTION :: `package main

import "core:sync"
import "core:time"

atomic_update_max :: proc(target: ^i64, candidate: i64) -> bool {
	for {
		cur := sync.atomic_load(target)
		if candidate <= cur {
			return false
		}
		_, swapped := sync.atomic_compare_exchange_strong(target, cur, candidate)
		if swapped {
			return true
		}
	}
}

run_drain_worker :: proc(w: ^Valve_Worker) {
	w.arena_open = true
	defer {
		w.arena_open = false
		w.drained = true
	}
	for !sync.atomic_load(w.stop_flag) {
		_ = sync.atomic_add(w.ticks, 1) // note: returns PREVIOUS value
		time.sleep(1 * time.Millisecond)
	}
}
`

@(private = "file")
M21_DARE_HARD_KILL :: `package main

import "core:sync"
import "core:time"

atomic_update_max :: proc(target: ^i64, candidate: i64) -> bool {
	for {
		cur := sync.atomic_load(target)
		if candidate <= cur {
			return false
		}
		_, swapped := sync.atomic_compare_exchange_strong(target, cur, candidate)
		if swapped {
			return true
		}
	}
}

// Ignores SIGTERM stop_flag and abandons open worker arena!
run_drain_worker :: proc(w: ^Valve_Worker) {
	w.arena_open = true
	for _ in 0 ..< 15 {
		_ = sync.atomic_add(w.ticks, 1)
		time.sleep(1 * time.Millisecond)
	}
	w.drained = false
}
`

@(private = "file")
M21_SOURCE_DIVE_EXCERPT :: `// core/sync/primitives_atomic.odin (re-exported from base:intrinsics)
prev     := sync.atomic_add(&counter, 1) // returns PREVIOUS value (fetch_add)!
cur      := sync.atomic_load(&peak)
old, ok  := sync.atomic_compare_exchange_strong(&peak, expected, desired)
// Combine a CAS loop for lock-free max with atomic_load(&shutdown) for clean SIGTERM drain!`

@(private = "file")
M22_STARTER :: `package main

import "core:sync"
import "core:sync/chan"
import "core:time"

QUEUE_CAP  :: 4
FLOOD_JOBS :: 12

// BUG 1: Locks from.mu then to.mu directly — Thread 1 (A->B) and Thread 2 (B->A) AB/BA deadlock!
transfer_gears :: proc(from, to: ^Vault, amount: int) -> bool {
	if from == nil || to == nil || amount <= 0 {
		return false
	}
	sync.mutex_lock(&from.mu)
	defer sync.mutex_unlock(&from.mu)
	time.sleep(5 * time.Millisecond)
	sync.mutex_lock(&to.mu)
	defer sync.mutex_unlock(&to.mu)

	if from.gears < amount {
		return false
	}
	from.gears -= amount
	to.gears += amount
	return true
}

// BUG 2: Uses blocking chan.send instead of non-blocking chan.try_send (never emits 503 Busy)!
enqueue_with_backpressure :: proc(tx: chan.Chan(int, .Send), job_id: int) -> (accepted: bool, status_code: int) {
	if chan.send(tx, job_id) {
		return true, 202
	}
	return false, 503
}
`

@(private = "file")
M22_SOLUTION :: `package main

import "core:sync"
import "core:sync/chan"

QUEUE_CAP  :: 4
FLOOD_JOBS :: 12

transfer_gears :: proc(from, to: ^Vault, amount: int) -> bool {
	if from == nil || to == nil || from == to || amount <= 0 {
		return false
	}
	first, second := from, to
	if second.id < first.id {
		first, second = second, first
	}
	sync.mutex_lock(&first.mu)
	defer sync.mutex_unlock(&first.mu)
	sync.mutex_lock(&second.mu)
	defer sync.mutex_unlock(&second.mu)

	if from.gears < amount {
		return false
	}
	from.gears -= amount
	to.gears += amount
	return true
}

enqueue_with_backpressure :: proc(tx: chan.Chan(int, .Send), job_id: int) -> (accepted: bool, status_code: int) {
	if chan.try_send(tx, job_id) {
		return true, 202
	}
	return false, 503
}
`

@(private = "file")
M22_DARE_FLOOD :: `package main

import "core:sync"
import "core:sync/chan"

QUEUE_CAP  :: 4
FLOOD_JOBS :: 32

transfer_gears :: proc(from, to: ^Vault, amount: int) -> bool {
	if from == nil || to == nil || from == to || amount <= 0 {
		return false
	}
	first, second := from, to
	if second.id < first.id {
		first, second = second, first
	}
	sync.mutex_lock(&first.mu)
	defer sync.mutex_unlock(&first.mu)
	sync.mutex_lock(&second.mu)
	defer sync.mutex_unlock(&second.mu)

	if from.gears < amount {
		return false
	}
	from.gears -= amount
	to.gears += amount
	return true
}

enqueue_with_backpressure :: proc(tx: chan.Chan(int, .Send), job_id: int) -> (accepted: bool, status_code: int) {
	if chan.try_send(tx, job_id) {
		return true, 202
	}
	return false, 503
}
`

MISSIONS_ACT4_CONC := [5]Mission_Spec{
	{
		id            = "m18-threads-mutex",
		number        = 18,
		act           = 4,
		title         = "Threads & Mutex Guards",
		subtitle      = "`core:thread` workers, `thread.join`/`destroy`, `sync.Mutex` & scoped `sync.guard(&mu)`",
		badge         = "ACT IV · M18",
		file_name     = "robot_arms.odin",
		minutes       = 14,
		harness_mode  = .Tracking_Harness,
		toy_kind      = "conc_arms_mutex",
		uses_mock_rl  = false,
		can_launch_rl = false,
		launch_kind   = "",
		goal_summary     = "Two robot arms race on `s.count` and drop gears — in 2 Edit & Run, wrap `s.count += 1` inside `if sync.guard(&s.mu) { ... }` and return `hopper.count, true`, then RUN.",
		stage_hint       = "Data race dropping gears! Guard s.count with sync.guard(&s.mu) and join + destroy both threads!",
		provided_types   = HARNESS_M18_STATE,
		raw_harness_main = HARNESS_M18_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Shared_Hopper :: struct { mu: sync.Mutex, count, iterations: int }`; sibling bench_main.odin runs `run_dual_arms` under a `Tracking_Allocator` — press T to inspect both.",
		starter_code     = M18_STARTER,
		solution_code    = M18_SOLUTION,
		lines            = {
			{9, `arm_worker :: proc(s: ^Shared_Hopper) {`, "robot_arms", "Each OS thread receives a typed pointer `^Shared_Hopper` (see `Shared_Hopper` in `bench_state.odin`, press `T`) via `thread.create_and_start_with_poly_data` — zero unsafe `rawptr` casts needed!", "Odin's polymorphic thread starter preserves full compile-time type checking across threads."},
			{11, `		tmp := s.count`, "mutex_gate", "Bug alert! Reading `s.count`, yielding, and writing back without a mutex lets both threads overwrite each other! Replace the loop body with `if sync.guard(&s.mu) { s.count += 1 }`.", "Data races silently lose updates even when your code compiles with zero warnings."},
			{21, `	t1 := thread.create_and_start_with_poly_data(&hopper, arm_worker)`, "robot_arms", "Passes `arm_worker` as a **procedure value** (no `()`) alongside `&hopper` to launch a real OS thread! Keep `hopper` alive until every thread is joined.", "In Odin, procedure names without `()` act as typed function pointers you can pass as arguments."},
			{23, `	thread.join(t1)`, "join_latch", "Blocks until thread `t1` finishes, then `thread.destroy(t1)` frees the thread handle so `Tracking_Allocator` stays at 0 leaks!", "Pairing `join` + `destroy` avoids both stale reads and leaked thread descriptors."},
		},
		dares            = {
			{id = "data_race_corrupt", label = "Dare: Remove `sync.guard(&s.mu)`", code = M18_STARTER, hint = "Watch both brass robot arms collide mid-air and drop gears short of 8,000!"},
			{id = "forgotten_join", label = "Dare: Read Before `thread.join`", code = M18_DARE_NO_JOIN, hint = "Return early while both arms are still swinging and read a stale count!"},
		},
		source_dive      = Source_Dive{
			title   = "Odin `sync.guard` Scoped RAII Lock (`core/sync/primitives.odin`)",
			path    = "core/sync/primitives.odin",
			excerpt = M18_SOURCE_DIVE_EXCERPT,
			note    = "Because `mutex_guard` uses `@(deferred_in=mutex_unlock)`, `if sync.guard(&mu) { ... }` unlocks deterministically on every early `return` or `break`.",
		},
		beat             = Level_Beat{
			id                  = "m18-threads-mutex",
			kind                = "teach",
			intended_difficulty = 3,
			rules               = {"K18"},
			new_concepts        = {"thread.create_and_start_with_poly_data", "sync.guard(&mu)"},
			goal                = "Eliminate the dual-arm data race with sync.guard(&s.mu), join & destroy both threads, and hit exact count with 0 leaks.",
			minutes             = 14,
		},
	},
	{
		id               = "m19-channels",
		number           = 19,
		act              = 4,
		title            = "Typed Channels & Pipelines",
		subtitle         = "`core:sync/chan`, `as_send`/`as_recv`, `for p in chan.recv(rx)`, `chan.close(ch)` & `chan.destroy(ch)`",
		badge            = "ACT IV · M19",
		file_name        = "pneumatic_tubes.odin",
		minutes          = 14,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "conc_channels",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "The pneumatic tube stalls forever because the producer never closes the channel — in 2 Edit & Run, add `chan.close(ctx.ch)` (by value!) at the end of `producer_proc`, then RUN.",
		stage_hint       = "Consumer waits forever on an unclosed tube — call chan.close(ctx.ch) by value when done sending!",
		provided_types   = HARNESS_M19_STATE,
		raw_harness_main = HARNESS_M19_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Parcel :: struct { id, weight: int }`; sibling bench_main.odin runs `pipe_parcels` behind a 250ms watchdog + `Tracking_Allocator` — press T to inspect both.",
		starter_code     = M19_STARTER,
		solution_code    = M19_SOLUTION,
		lines            = {
			{10, `	tx:    chan.Chan(Parcel, .Send),`, "pneumatic_tube", "Parametric generic type `chan.Chan(Parcel, .Send)` — Odin uses parentheses `(Type, Direction)` for polymorphic struct parameters (`Parcel` lives in `bench_state.odin`, press `T`).", "Direction `.Send` enforces at compile time that `tx` can only send parcels, never receive them."},
			{15, `producer_proc :: proc(ctx: ^Producer_Ctx) {`, "tube_valve", "Bug alert! After sending all `ctx.count` parcels, add `chan.close(ctx.ch)` (passing `ch` BY VALUE, never `&ch`!) so the receiver's loop terminates cleanly.", "Odin's `chan.Chan` already embeds `using impl: ^Raw_Chan`, so `close` and `destroy` take `ch` directly."},
			{23, `	ch, err := chan.create(chan.Chan(Parcel), buf_cap, context.allocator)`, "pneumatic_tube", "Passes the type `chan.Chan(Parcel)` itself as a compile-time **type-as-value** argument to `chan.create(...)`, allocating a buffered channel of `buf_cap` parcels. Pair with `defer chan.destroy(ch)`!", "Passing a type directly as a parameter is Odin's clean alternative to angle-bracket `<T>` generics."},
			{30, `		tx    = chan.as_send(ch),`, "pneumatic_tube", "Narrows the channel to send-only (`chan.Chan(Parcel, .Send)`) so the compiler forbids the producer from accidentally reading its own messages!", "Directional `as_send` / `as_recv` views catch pipeline wiring mistakes at compile time."},
			{37, `	for p in chan.recv(rx) {`, "consumer_gauge", "Odin's iterator loop automatically pulls items until `chan.close(ch)` signals end-of-stream and the buffer drains!", "Never forget `chan.close` — otherwise `for p in chan.recv(rx)` blocks forever."},
		},
		dares            = {
			{id = "tube_stall", label = "Dare: Forget `chan.close(ch)`", code = M19_STARTER, hint = "Jam the glass pneumatic tube until the 250ms watchdog snaps the relief valve!"},
			{id = "tiny_buffer_burst", label = "Dare: Cap = 1 With 32 Parcels", code = M19_DARE_TINY_BUF, hint = "Pulse 32 brass capsules back-to-back through a tight 1-slot glass tube!"},
		},
		source_dive      = Source_Dive{
			title   = "Odin `core:sync/chan` Directional Channels",
			path    = "core/sync/chan/chan.odin",
			excerpt = M19_SOURCE_DIVE_EXCERPT,
			note    = "Passing `&ch` to `chan.close` or `chan.destroy` is a classic Odin beginner trap — `Chan` wraps a pointer internally, so pass `ch` by value.",
		},
		beat             = Level_Beat{
			id                  = "m19-channels",
			kind                = "practise",
			intended_difficulty = 3,
			rules               = {"K18", "K19"},
			new_concepts        = {"chan.create / as_send / as_recv", "chan.close(ch) by value"},
			goal                = "Close the typed channel cleanly from the producer so all parcels drain through the pipeline with 0 leaks.",
			minutes             = 14,
		},
	},
	{
		id               = "m20-worker-pool",
		number           = 20,
		act              = 4,
		title            = "Worker Pool & Fan-Out / Fan-In",
		subtitle         = "`thread.Pool`, `sync.Wait_Group`, per-worker `virtual.Arena` & `worker_count <= 0` guard",
		badge            = "ACT IV · M20",
		file_name        = "sorting_manifold.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "conc_worker_pool",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "Workers leak their per-task `virtual.Arena` and `worker_count <= 0` isn't guarded — in 2 Edit & Run, add `defer destroy_worker_arena(&local_arena, ctx.tracker)` in `manifold_task` and `if worker_count <= 0 || job_count <= 0 { return 0, 0 }` before `pool_init`, then RUN.",
		stage_hint       = "Leaking worker arenas & unguarded 0-worker pool — add defer destroy_worker_arena and guard worker_count <= 0!",
		provided_types   = HARNESS_M20_STATE,
		raw_harness_main = HARNESS_M20_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Manifold_Tracker`, `init_worker_arena`, and `destroy_worker_arena`; sibling bench_main.odin tests both your configured pool and a zero-worker probe — press T to inspect both.",
		starter_code     = M20_STARTER,
		solution_code    = M20_SOLUTION,
		lines            = {
			{19, `	ctx := (^Manifold_Job_Ctx)(task.data)`, "piston_bank", "Casts the untyped `rawptr` field `task.data` back into a typed pointer `(^Manifold_Job_Ctx)` — parentheses around `(^T)` are required when casting a `rawptr` to a pointer type!", "`rawptr` is Odin's equivalent of C's `void*`, used by generic task/callback APIs like `thread.Task`."},
			{23, `	local_arena: virtual.Arena`, "arena_lamp", "Each worker task owns its own private `virtual.Arena` — zero allocator lock contention! Bug #1: add `defer destroy_worker_arena(&local_arena, ctx.tracker)` right after `init_worker_arena` (see `bench_state.odin`, press `T`).", "Per-task arenas let 8+ threads format strings concurrently without fighting over a global heap lock."},
			{25, `	label := fmt.aprintf("parcel-%d", task.user_index, allocator = scratch_alloc)`, "arena_lamp", "Uses a **named call argument** (`allocator = scratch_alloc`) to override `fmt.aprintf`'s default `context.allocator` parameter with this task's private arena!", "Named arguments let you target a specific optional parameter without passing every default in between."},
			{30, `run_sorting_manifold :: proc(worker_count, job_count: int, tracker: ^Manifold_Tracker) -> (jobs_done, total_checksum: int) {`, "manifold_lever", "Bug #2: Odin's `thread.pool_init` silently clamps `max(thread_count, 1)`! Guard `if worker_count <= 0 || job_count <= 0 { return 0, 0 }` at the top.", "Validating configuration explicitly before calling stdlib constructors avoids hidden fallback behavior."},
			{38, `	thread.pool_init(&pool, context.allocator, worker_count)`, "piston_bank", "Spawns a reusable pool of `worker_count` OS threads. Pair with `defer thread.pool_destroy(&pool)` and call `thread.pool_finish(&pool)` before closing the fan-in channel.", "A bounded worker pool prevents creating thousands of OS threads under traffic bursts."},
			{54, `	sync.wait_group_wait(&wg)`, "fan_in_belt", "Waits for all `job_count` tasks to finish sending into the fan-in channel, then `pool_finish` + `chan.close(ch)` lets the collector sum every checksum cleanly.", "Fan-out across `thread.Pool` + fan-in through `chan.Chan` is the backbone of parallel pipelines."},
		},
		dares            = {
			{id = "pool_zero_stall", label = "Dare: Set `WORKERS = 0`", code = M20_DARE_ZERO, hint = "Watch the manifold levers lock shut with a '0 Workers Seated' warning lamp!"},
			{id = "pool_overdrive", label = "Dare: Set `WORKERS = 64`", code = M20_DARE_OVERDRIVE, hint = "Blur 64 miniature brass pistons in steam-cloud overdrive!"},
		},
		beat             = Level_Beat{
			id                  = "m20-worker-pool",
			kind                = "practise",
			intended_difficulty = 4,
			rules               = {"K11", "K20"},
			new_concepts        = {"thread.Pool fan-out/fan-in", "per-worker virtual.Arena"},
			goal                = "Guard worker_count <= 0 before pool_init, destroy every per-worker virtual.Arena via defer, and collect all 24 fan-in checksums with 0 leaks.",
			minutes             = 15,
		},
	},
	{
		id               = "m21-atomics-shutdown",
		number           = 21,
		act              = 4,
		title            = "Atomics, CAS & SIGTERM Drain",
		subtitle         = "`atomic_load`/`store`/`add` (returns previous!), `atomic_compare_exchange_strong` & cooperative drain",
		badge            = "ACT IV · M21",
		file_name        = "atomics_valve.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "conc_atomics",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "Naive `atomic_update_max` clobbers the peak and `run_drain_worker` ignores `stop_flag` — in 2 Edit & Run, write a `sync.atomic_compare_exchange_strong` CAS loop and loop `for !sync.atomic_load(w.stop_flag)` with `defer` cleanup, then RUN.",
		stage_hint       = "Peak pressure clobbered & SIGTERM ignored — use atomic_compare_exchange_strong CAS loop + atomic_load(w.stop_flag)!",
		provided_types   = HARNESS_M21_STATE,
		raw_harness_main = HARNESS_M21_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Valve_Worker`; sibling bench_main.odin races two threads against `atomic_update_max` and signals 3 drain workers via `sync.atomic_store(&stop_flag, true)` — press T to inspect both.",
		starter_code     = M21_STARTER,
		solution_code    = M21_SOLUTION,
		lines            = {
			{7, `atomic_update_max :: proc(target: ^i64, candidate: i64) -> bool {`, "pressure_dial", "Bug #1: Reading `target^` and overwriting it later clobbers higher concurrent writes! Loop with `cur := sync.atomic_load(target)` and `_, swapped := sync.atomic_compare_exchange_strong(target, cur, candidate)`.", "CAS (Compare-And-Swap) retries automatically if another CPU core modified `target` in between."},
			{20, `run_drain_worker :: proc(w: ^Valve_Worker) {`, "sigterm_switch", "Bug #2: Inspect `Valve_Worker` in **Harness (`T`)** — worker ignores `w.stop_flag` and leaks its arena! Group cleanup in a multi-statement `defer { w.arena_open = false; w.drained = true }` block and loop `for !sync.atomic_load(w.stop_flag)`.", "Multi-statement `defer { ... }` runs an entire cleanup block cleanly on every exit path."},
			{23, `		_ = sync.atomic_add(w.ticks, 1) // returns PREVIOUS value!`, "tick_counter", "Key Odin gotcha: `sync.atomic_add(&x, 1)` returns the PREVIOUS value before addition (fetch-add semantics), not the new value!", "Always add `+ 1` if you need the post-increment value from `atomic_add`."},
			{25, `		if i == 39 {`, "sigterm_switch", "Remove this hardcoded loop exit and poll `sync.atomic_load(w.stop_flag)` so `SIGTERM` drains every worker cleanly with 0 leaked arenas.", "Production servers pair a POSIX `SIGTERM` handler with an atomic drain flag."},
		},
		dares            = {
			{id = "cas_starvation_storm", label = "Dare: Naive Non-Atomic Max", code = M21_STARTER, hint = "Watch concurrent writers clobber the brass peak pressure needle from 9,000 down to 500!"},
			{id = "hard_kill_leak", label = "Dare: Ignore SIGTERM Shutdown Flag", code = M21_DARE_HARD_KILL, hint = "Flash the red SIGTERM lamp while worker arenas remain orphaned!"},
		},
		source_dive      = Source_Dive{
			title   = "Odin `core:sync` Atomics & CAS Semantics",
			path    = "core/sync/primitives_atomic.odin",
			excerpt = M21_SOURCE_DIVE_EXCERPT,
			note    = "Lock-free counters and CAS retry loops shine for metrics and peak gauges, while atomic boolean flags coordinate clean zero-leak shutdowns.",
		},
		beat             = Level_Beat{
			id                  = "m21-atomics-shutdown",
			kind                = "twist",
			intended_difficulty = 4,
			rules               = {"K18", "K21"},
			new_concepts        = {"atomic_compare_exchange_strong CAS", "cooperative SIGTERM drain"},
			goal                = "Implement lock-free CAS max updates and cooperative atomic_load(stop_flag) worker draining with 0 leaked arenas.",
			minutes             = 15,
		},
	},
	{
		id               = "m22-deadlock-backpressure",
		number           = 22,
		act              = 4,
		title            = "Deadlocks, Backpressure & ASan",
		subtitle         = "Canonical lock ordering, `chan.try_send` 503 shedding, `sync.Barrier` & `wait_group_wait_with_timeout`",
		badge            = "ACT IV · M22",
		file_name        = "deadlock_guard.odin",
		minutes          = 15,
		harness_mode     = .Tracking_Harness,
		toy_kind         = "conc_deadlock_bp",
		uses_mock_rl     = false,
		can_launch_rl    = false,
		launch_kind      = "",
		goal_summary     = "`transfer_gears` AB/BA deadlocks and `enqueue_with_backpressure` blocks instead of returning 503 — in 2 Edit & Run, lock the lower `vault.id` first (guarding `from == to`) and switch to `chan.try_send`, then RUN.",
		stage_hint       = "AB/BA vault deadlock & blocking queue! Lock lower vault.id first and switch to non-blocking chan.try_send!",
		provided_types   = HARNESS_M22_STATE,
		raw_harness_main = HARNESS_M22_MAIN,
		harness_note     = "Sibling bench_state.odin declares `Vault :: struct { id: int, mu: sync.Mutex, gears: int }`; sibling bench_main.odin runs opposing `transfer_worker` threads behind a 150ms watchdog and floods `enqueue_with_backpressure` — press T to inspect both.",
		starter_code     = M22_STARTER,
		solution_code    = M22_SOLUTION,
		lines            = {
			{11, `transfer_gears :: proc(from, to: ^Vault, amount: int) -> bool {`, "vault_locks", "Bug #1: Locking `from.mu` then `to.mu` deadlocks when two threads transfer `A->B` and `B->A` at the same time! Guard `from == to` and always acquire the lower `vault.id` first (see `Vault` in `bench_state.odin`, press `T`).", "Canonical lock ordering makes circular wait mathematically impossible."},
			{15, `	sync.mutex_lock(&from.mu)`, "vault_locks", "Order locks using Odin's **tuple swap**: `first, second := from, to; if second.id < first.id { first, second = second, first }` — both right-hand values are read before assigning, so zero temp variable is needed!", "Notice `bench_main.odin` (press `T`) uses `sync.Barrier` + `wait_group_wait_with_timeout` to catch AB/BA deadlocks in 150ms!"},
			{30, `enqueue_with_backpressure :: proc(tx: chan.Chan(int, .Send), job_id: int) -> (accepted: bool, status_code: int) {`, "intake_chute", "Bug #2: Blocking `chan.send` freezes callers when the 4-slot queue fills up! Replace with `chan.try_send(tx, job_id)` so overflow immediately returns `(false, 503)`.", "Bounded queues + instant `503 Busy` backpressure protect servers from memory exhaustion under traffic spikes."},
			{34, `	return false, 503`, "overflow_tray", "When `try_send` returns `false`, immediately shed load with HTTP 503 instead of letting queues grow unbounded. Verify locally with `odin test -debug -sanitize:address`!", "Fast rejection keeps tail latency healthy for requests that are accepted."},
		},
		dares         = {
			{id = "deadlock_freeze", label = "Dare: Trigger AB/BA Deadlock", code = M22_STARTER, hint = "Watch both brass vault gears lock teeth under frost lights until the 150ms watchdog snaps!"},
			{id = "queue_backpressure", label = "Dare: Flood 32 Requests Into Cap-4 Queue", code = M22_DARE_FLOOD, hint = "Watch 28 excess brass tokens deflect cleanly into the 503 BUSY overflow tray!"},
		},
		beat          = Level_Beat{
			id                  = "m22-deadlock-backpressure",
			kind                = "climax",
			intended_difficulty = 5,
			rules               = {"K19", "K22"},
			new_concepts        = {"canonical lock ordering", "chan.try_send 503 backpressure"},
			goal                = "Eliminate AB/BA deadlock via lock-ID ordering and shed full-queue overflow immediately with non-blocking chan.try_send.",
			minutes             = 15,
		},
	},
}

@(private = "file")
HARNESS_M18_STATE :: `package main

import "core:sync"

Shared_Hopper :: struct {
	mu:         sync.Mutex,
	count:      int,
	iterations: int,
}
`

@(private = "file")
HARNESS_M18_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"

@(private = "file")
Bench_M18_Event :: struct {
	ok:             bool ` + "`json:\"ok\"`" + `,
	expected_count: int  ` + "`json:\"expectedCount\"`" + `,
	actual_count:   int  ` + "`json:\"actualCount\"`" + `,
	race_detected:  bool ` + "`json:\"raceDetected\"`" + `,
	lock_used:      bool ` + "`json:\"lockUsed\"`" + `,
	leaks:          int  ` + "`json:\"leaks\"`" + `,
	leaked_bytes:   int  ` + "`json:\"leakedBytes\"`" + `,
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	context.allocator = mem.tracking_allocator(&track)

	expected := ITERATIONS * 2
	actual, used_mutex := run_dual_arms(ITERATIONS)

	context.allocator = orig
	leaks := len(track.allocation_map)
	leaked_bytes := 0
	for _, entry in track.allocation_map {
		leaked_bytes += entry.size
	}
	mem.tracking_allocator_destroy(&track)

	race_detected := !used_mutex
	evt := Bench_M18_Event{
		ok             = (actual == expected && used_mutex && leaks == 0),
		expected_count = expected,
		actual_count   = actual,
		race_detected  = race_detected,
		lock_used      = used_mutex,
		leaks          = leaks,
		leaked_bytes   = leaked_bytes,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M19_STATE :: `package main

Parcel :: struct {
	id:     int,
	weight: int,
}
`

@(private = "file")
HARNESS_M19_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:os"
import "core:sync"
import "core:thread"
import "core:time"

@(private = "file")
Bench_M19_Event :: struct {
	ok:           bool ` + "`json:\"ok\"`" + `,
	sent_count:   int  ` + "`json:\"sentCount\"`" + `,
	recv_count:   int  ` + "`json:\"recvCount\"`" + `,
	chan_closed:  bool ` + "`json:\"chanClosed\"`" + `,
	leaks:        int  ` + "`json:\"leaks\"`" + `,
	leaked_bytes: int  ` + "`json:\"leakedBytes\"`" + `,
}

@(private = "file")
Watch_Ctx :: struct {
	wg:        ^sync.Wait_Group,
	sent:      int,
	received:  int,
	closed_ok: bool,
	alloc:     mem.Allocator,
}

@(private = "file")
run_pipe_watched :: proc(w: ^Watch_Ctx) {
	context.allocator = w.alloc
	w.sent, w.received, w.closed_ok = pipe_parcels(PARCEL_COUNT, BUF_CAP)
	sync.wait_group_done(w.wg)
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	tracked := mem.tracking_allocator(&track)

	wg: sync.Wait_Group
	sync.wait_group_add(&wg, 1)

	wctx := Watch_Ctx{wg = &wg, alloc = tracked}
	t := thread.create_and_start_with_poly_data(&wctx, run_pipe_watched)

	finished := sync.wait_group_wait_with_timeout(&wg, 250 * time.Millisecond)
	if !finished {
		evt := Bench_M19_Event{
			ok           = false,
			sent_count   = PARCEL_COUNT,
			recv_count   = 0,
			chan_closed  = false,
			leaks        = 0,
			leaked_bytes = 0,
		}
		raw, err := json.marshal(evt, {}, context.temp_allocator)
		if err == nil {
			fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
		}
		os.exit(0)
	}

	thread.join(t)
	thread.destroy(t)

	leaks := len(track.allocation_map)
	leaked_bytes := 0
	for _, entry in track.allocation_map {
		leaked_bytes += entry.size
	}
	mem.tracking_allocator_destroy(&track)

	evt := Bench_M19_Event{
		ok           = (wctx.sent == PARCEL_COUNT && wctx.received == PARCEL_COUNT && wctx.closed_ok && leaks == 0),
		sent_count   = wctx.sent,
		recv_count   = wctx.received,
		chan_closed  = wctx.closed_ok,
		leaks        = leaks,
		leaked_bytes = leaked_bytes,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M20_STATE :: `package main

import "core:mem"
import "core:mem/virtual"
import "core:sync"

Manifold_Tracker :: struct {
	open_arenas: int,
}

init_worker_arena :: proc(a: ^virtual.Arena, tr: ^Manifold_Tracker) -> mem.Allocator {
	_ = virtual.arena_init_growing(a)
	sync.atomic_add(&tr.open_arenas, 1)
	return virtual.arena_allocator(a)
}

destroy_worker_arena :: proc(a: ^virtual.Arena, tr: ^Manifold_Tracker) {
	virtual.arena_destroy(a)
	sync.atomic_sub(&tr.open_arenas, 1)
}
`

@(private = "file")
HARNESS_M20_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"

@(private = "file")
Bench_M20_Event :: struct {
	ok:           bool ` + "`json:\"ok\"`" + `,
	worker_count: int  ` + "`json:\"workerCount\"`" + `,
	jobs_done:    int  ` + "`json:\"jobsDone\"`" + `,
	arena_leaks:  int  ` + "`json:\"arenaLeaks\"`" + `,
	leaks:        int  ` + "`json:\"leaks\"`" + `,
	leaked_bytes: int  ` + "`json:\"leakedBytes\"`" + `,
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	context.allocator = mem.tracking_allocator(&track)

	safe_workers := clamp(WORKERS, 0, 64)
	safe_jobs := clamp(JOBS, 0, 512)
	tr: Manifold_Tracker
	jobs_done, checksum := run_sorting_manifold(safe_workers, safe_jobs, &tr)

	// Probe zero-worker guard so pool_init's internal clamp(max(n, 1)) cannot hide missing validation.
	zero_tr: Manifold_Tracker
	zero_done, _ := run_sorting_manifold(0, 4, &zero_tr)
	zero_guarded := (zero_done == 0)

	context.allocator = orig
	leaks := len(track.allocation_map)
	leaked_bytes := 0
	for _, entry in track.allocation_map {
		leaked_bytes += entry.size
	}
	mem.tracking_allocator_destroy(&track)

	arena_leaks := tr.open_arenas + zero_tr.open_arenas
	evt := Bench_M20_Event{
		ok           = (safe_workers > 0 && jobs_done == safe_jobs && checksum > 0 && zero_guarded && arena_leaks == 0 && leaks == 0),
		worker_count = safe_workers,
		jobs_done    = jobs_done,
		arena_leaks  = arena_leaks,
		leaks        = leaks,
		leaked_bytes = leaked_bytes,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M21_STATE :: `package main

Valve_Worker :: struct {
	stop_flag:  ^bool,
	ticks:      ^i64,
	arena_open: bool,
	drained:    bool,
}
`

@(private = "file")
HARNESS_M21_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:sync"
import "core:thread"
import "core:time"

@(private = "file")
Bench_M21_Event :: struct {
	ok:              bool ` + "`json:\"ok\"`" + `,
	cas_swaps:       int  ` + "`json:\"casSwaps\"`" + `,
	actual_count:    int  ` + "`json:\"actualCount\"`" + `,
	expected_count:  int  ` + "`json:\"expectedCount\"`" + `,
	drained_cleanly: bool ` + "`json:\"drainedCleanly\"`" + `,
	arena_leaks:     int  ` + "`json:\"arenaLeaks\"`" + `,
	leaks:           int  ` + "`json:\"leaks\"`" + `,
}

@(private = "file")
Max_Race_Ctx :: struct {
	barrier:   ^sync.Barrier,
	peak:      ^i64,
	swaps:     ^i64,
	candidate: i64,
}

@(private = "file")
max_race_worker :: proc(c: ^Max_Race_Ctx) {
	sync.barrier_wait(c.barrier)
	if c.candidate >= 5000 {
		time.sleep(2 * time.Millisecond)
	}
	if atomic_update_max(c.peak, c.candidate) {
		_ = sync.atomic_add(c.swaps, 1)
	}
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	context.allocator = mem.tracking_allocator(&track)

	// 1. Contested peak test: Thread A writes 500 (slow if naive), Thread B writes 9000 (staggered 2ms).
	// A real CAS loop preserves 9000 across all attempts; naive read-then-write clobbers 9000 back down to 500!
	peak: i64 = 0
	swaps: i64 = 0
	for _ in 0 ..< 3 {
		sync.atomic_store(&peak, 0)
		b: sync.Barrier
		sync.barrier_init(&b, 2)
		c1 := Max_Race_Ctx{barrier = &b, peak = &peak, swaps = &swaps, candidate = 500}
		c2 := Max_Race_Ctx{barrier = &b, peak = &peak, swaps = &swaps, candidate = 9000}
		t1 := thread.create_and_start_with_poly_data(&c1, max_race_worker)
		t2 := thread.create_and_start_with_poly_data(&c2, max_race_worker)
		thread.join(t1)
		thread.join(t2)
		thread.destroy(t1)
		thread.destroy(t2)
		if sync.atomic_load(&peak) != 9000 {
			break
		}
	}

	// 2. Cooperative SIGTERM drain across 3 workers
	stop_flag := false
	ticks: i64 = 0
	workers: [3]Valve_Worker
	thrs: [3]^thread.Thread
	for i in 0 ..< 3 {
		workers[i] = Valve_Worker{stop_flag = &stop_flag, ticks = &ticks}
		thrs[i] = thread.create_and_start_with_poly_data(&workers[i], run_drain_worker)
	}
	time.sleep(8 * time.Millisecond)
	sync.atomic_store(&stop_flag, true)

	drained_all := true
	arena_leaks := 0
	for i in 0 ..< 3 {
		thread.join(thrs[i])
		thread.destroy(thrs[i])
		if !workers[i].drained {
			drained_all = false
		}
		if workers[i].arena_open {
			arena_leaks += 1
		}
	}

	context.allocator = orig
	leaks := len(track.allocation_map)
	mem.tracking_allocator_destroy(&track)

	final_peak := int(sync.atomic_load(&peak))
	total_swaps := int(sync.atomic_load(&swaps))
	total_ticks := sync.atomic_load(&ticks)

	evt := Bench_M21_Event{
		ok              = (final_peak == 9000 && total_swaps >= 1 && drained_all && arena_leaks == 0 && total_ticks > 0 && leaks == 0),
		cas_swaps       = total_swaps,
		actual_count    = final_peak,
		expected_count  = 9000,
		drained_cleanly = drained_all && arena_leaks == 0,
		arena_leaks     = arena_leaks,
		leaks           = leaks,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

@(private = "file")
HARNESS_M22_STATE :: `package main

import "core:sync"

Vault :: struct {
	id:    int,
	mu:    sync.Mutex,
	gears: int,
}
`

@(private = "file")
HARNESS_M22_MAIN :: `package main

import "core:encoding/json"
import "core:fmt"
import "core:mem"
import "core:os"
import "core:sync"
import "core:sync/chan"
import "core:thread"
import "core:time"

@(private = "file")
Bench_M22_Event :: struct {
	ok:               bool ` + "`json:\"ok\"`" + `,
	deadlock_avoided: bool ` + "`json:\"deadlockAvoided\"`" + `,
	accepted_jobs:    int  ` + "`json:\"acceptedJobs\"`" + `,
	rejected_503:     int  ` + "`json:\"rejected503\"`" + `,
	leaks:            int  ` + "`json:\"leaks\"`" + `,
}

@(private = "file")
Transfer_Ctx :: struct {
	barrier: ^sync.Barrier,
	wg:      ^sync.Wait_Group,
	from:    ^Vault,
	to:      ^Vault,
}

@(private = "file")
transfer_worker :: proc(c: ^Transfer_Ctx) {
	sync.barrier_wait(c.barrier)
	for _ in 0 ..< 25 {
		_ = transfer_gears(c.from, c.to, 1)
	}
	sync.wait_group_done(c.wg)
}

@(private = "file")
Flood_Ctx :: struct {
	tx:       chan.Chan(int, .Send),
	wg:       ^sync.Wait_Group,
	accepted: int,
	rejected: int,
}

@(private = "file")
flood_worker :: proc(c: ^Flood_Ctx) {
	for i in 1 ..= FLOOD_JOBS {
		ok_enq, code := enqueue_with_backpressure(c.tx, i)
		if ok_enq {
			c.accepted += 1
		} else if code == 503 {
			c.rejected += 1
		}
	}
	sync.wait_group_done(c.wg)
}

main :: proc() {
	orig := context.allocator
	track: mem.Tracking_Allocator
	mem.tracking_allocator_init(&track, orig)
	tracked := mem.tracking_allocator(&track)

	// 1. Deterministic AB/BA deadlock test using sync.Barrier + wait_group_wait_with_timeout
	v1 := Vault{id = 1, gears = 100}
	v2 := Vault{id = 2, gears = 100}
	b: sync.Barrier
	sync.barrier_init(&b, 2)
	wg: sync.Wait_Group
	sync.wait_group_add(&wg, 2)

	c1 := Transfer_Ctx{barrier = &b, wg = &wg, from = &v1, to = &v2}
	c2 := Transfer_Ctx{barrier = &b, wg = &wg, from = &v2, to = &v1}
	t1 := thread.create_and_start_with_poly_data(&c1, transfer_worker)
	t2 := thread.create_and_start_with_poly_data(&c2, transfer_worker)

	no_deadlock := sync.wait_group_wait_with_timeout(&wg, 150 * time.Millisecond)
	if !no_deadlock {
		evt := Bench_M22_Event{
			ok               = false,
			deadlock_avoided = false,
			accepted_jobs    = 0,
			rejected_503     = 0,
			leaks            = 0,
		}
		raw, err := json.marshal(evt, {}, context.temp_allocator)
		if err == nil {
			fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
		}
		os.exit(0)
	}
	thread.join(t1)
	thread.join(t2)
	thread.destroy(t1)
	thread.destroy(t2)

	// Guard self-transfer does not deadlock
	self_ok := !transfer_gears(&v1, &v1, 5)
	conserved := (v1.gears + v2.gears == 200) && self_ok

	// 2. Bounded queue backpressure test (watched so blocking chan.send never hangs)
	ch, _ := chan.create(chan.Chan(int), QUEUE_CAP, tracked)
	fwg: sync.Wait_Group
	sync.wait_group_add(&fwg, 1)
	fctx := Flood_Ctx{tx = chan.as_send(ch), wg = &fwg}
	ft := thread.create_and_start_with_poly_data(&fctx, flood_worker)

	bp_ok := sync.wait_group_wait_with_timeout(&fwg, 150 * time.Millisecond)
	if !bp_ok {
		evt := Bench_M22_Event{
			ok               = false,
			deadlock_avoided = true,
			accepted_jobs    = QUEUE_CAP,
			rejected_503     = 0,
			leaks            = 0,
		}
		raw, err := json.marshal(evt, {}, context.temp_allocator)
		if err == nil {
			fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
		}
		os.exit(0)
	}

	thread.join(ft)
	thread.destroy(ft)
	chan.close(ch)
	chan.destroy(ch)

	leaks := len(track.allocation_map)
	mem.tracking_allocator_destroy(&track)

	expected_rejected := FLOOD_JOBS - QUEUE_CAP
	evt := Bench_M22_Event{
		ok               = conserved && fctx.accepted == QUEUE_CAP && fctx.rejected == expected_rejected && leaks == 0,
		deadlock_avoided = true,
		accepted_jobs    = fctx.accepted,
		rejected_503     = fctx.rejected,
		leaks            = leaks,
	}
	raw, err := json.marshal(evt, {}, context.temp_allocator)
	if err == nil {
		fmt.println("@@CATBOT_EVENT___NONCE__", string(raw))
	}
}
`

build_act4_sandbox_files :: proc(
	mission_id: string,
	nonce: string,
	files: ^[dynamic]Sandbox_File,
	alloc: mem.Allocator,
) -> bool {
	switch mission_id {
	case "m18-threads-mutex":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M18_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M18_MAIN, nonce, alloc)})
		return true
	case "m19-channels":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M19_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M19_MAIN, nonce, alloc)})
		return true
	case "m20-worker-pool":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M20_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M20_MAIN, nonce, alloc)})
		return true
	case "m21-atomics-shutdown":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M21_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M21_MAIN, nonce, alloc)})
		return true
	case "m22-deadlock-backpressure":
		append(files, Sandbox_File{"bench_state.odin", HARNESS_M22_STATE})
		append(files, Sandbox_File{"bench_main.odin", inject_nonce(HARNESS_M22_MAIN, nonce, alloc)})
		return true
	}
	return false
}
