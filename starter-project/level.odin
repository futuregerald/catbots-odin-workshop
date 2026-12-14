package game

import "core:encoding/json"
import "core:mem"
import "core:mem/virtual"
import "core:os"

Save_Error :: union #shared_nil {
	json.Marshal_Error,
	os.Error,
}

Load_Error :: union #shared_nil {
	json.Unmarshal_Error,
	os.Error,
}

Level_File :: struct {
	name:      string,
	platforms: []Rect,
	coins:     []Coin,
}

Level_Runtime :: struct {
	arena:     virtual.Arena,
	alloc:     mem.Allocator,
	name:      string,
	platforms: [dynamic]Rect,
	coins:     [dynamic]Coin,
}

level_init_default :: proc(lv: ^Level_Runtime) -> (err: virtual.Allocator_Error) {
	virtual.arena_init_growing(&lv.arena) or_return
	lv.alloc = virtual.arena_allocator(&lv.arena)
	lv.name = "CATBOT-WORKSHOP-1"
	lv.platforms = make([dynamic]Rect, 0, 16, lv.alloc)
	lv.coins = make([dynamic]Coin, 0, 16, lv.alloc)

	append(&lv.platforms, Rect{x = 200, y = 340, w = 130, h = 16})
	append(&lv.platforms, Rect{x = 390, y = 270, w = 140, h = 16})
	append(&lv.platforms, Rect{x = 590, y = 210, w = 140, h = 16})

	append(&lv.coins, Coin{pos = {265, 316}})
	append(&lv.coins, Coin{pos = {460, 246}})
	append(&lv.coins, Coin{pos = {660, 186}})
	return nil
}

level_destroy :: proc(lv: ^Level_Runtime) {
	virtual.arena_destroy(&lv.arena)
}

save_level_json :: proc(path: string, lv: ^Level_Runtime) -> (err: Save_Error) {
	payload := Level_File{
		name      = lv.name,
		platforms = lv.platforms[:],
		coins     = lv.coins[:],
	}
	bytes := json.marshal(payload, {pretty = true}, context.temp_allocator) or_return
	os.write_entire_file(path, bytes) or_return
	return nil
}

load_level_json :: proc(path: string, alloc: mem.Allocator) -> (file: Level_File, err: Load_Error) {
	raw := os.read_entire_file(path, context.temp_allocator) or_return
	json.unmarshal(raw, &file, allocator = alloc) or_return
	return file, nil
}

build_frame_commands :: proc(platforms: []Rect, alloc: mem.Allocator) -> int {
	cmds := make([dynamic]Rect, 0, len(platforms), alloc)
	defer delete(cmds)

	{
		scratch_tags := make([]u8, max(len(platforms), 1), alloc)
		defer delete(scratch_tags, alloc)
		scratch_tags[0] = u8(len(platforms) & 0xFF)
	}

	for plat in platforms {
		append(&cmds, plat)
	}
	return len(cmds)
}

Tracking_Allocator_State :: struct {
	inner: mem.Tracking_Allocator,
}

init_tracking_allocator :: proc(track: ^mem.Tracking_Allocator, backing: mem.Allocator) -> mem.Allocator {
	mem.tracking_allocator_init(track, backing)
	return mem.tracking_allocator(track)
}

report_and_destroy_tracking :: proc(track: ^mem.Tracking_Allocator) -> (leaks: int, bad_frees: int) {
	leaks = len(track.allocation_map)
	bad_frees = len(track.bad_free_array)
	mem.tracking_allocator_destroy(track)
	return leaks, bad_frees
}
