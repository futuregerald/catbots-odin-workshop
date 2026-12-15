package td_game

import "core:c"
import "core:encoding/json"
import rl "vendor:raylib"

CREEP_PNG  :: #load("assets/clockwork_creep.png")
CREEP_JSON :: #load("assets/clockwork_creep.json")
TOWER_PNG  :: #load("assets/brass_towers.png")
TOWER_JSON :: #load("assets/brass_towers.json")
FX_PNG     :: #load("assets/fx_sparks.png")
FX_JSON    :: #load("assets/fx_sparks.json")

Aseprite_Rect :: struct {
	x: int `json:"x"`,
	y: int `json:"y"`,
	w: int `json:"w"`,
	h: int `json:"h"`,
}

Aseprite_Frame :: struct {
	filename: string        `json:"filename"`,
	frame:    Aseprite_Rect `json:"frame"`,
	duration: int           `json:"duration"`,
}

Aseprite_Frame_Tag :: struct {
	name:      string `json:"name"`,
	from:      int    `json:"from"`,
	to:        int    `json:"to"`,
	direction: string `json:"direction"`,
}

Aseprite_Meta :: struct {
	image:      string               `json:"image"`,
	frame_tags: []Aseprite_Frame_Tag `json:"frameTags"`,
}

Aseprite_Sheet :: struct {
	frames: []Aseprite_Frame `json:"frames"`,
	meta:   Aseprite_Meta    `json:"meta"`,
}

parse_aseprite_sheet :: proc(raw_json: []byte, alloc := context.allocator) -> (sheet: Aseprite_Sheet, err: json.Unmarshal_Error) {
	err = json.unmarshal(raw_json, &sheet, allocator = alloc)
	return sheet, err
}

destroy_aseprite_sheet :: proc(sheet: ^Aseprite_Sheet, alloc := context.allocator) {
	for f in sheet.frames {
		delete(f.filename, alloc)
	}
	delete(sheet.frames, alloc)
	for tag in sheet.meta.frame_tags {
		delete(tag.name, alloc)
		delete(tag.direction, alloc)
	}
	delete(sheet.meta.frame_tags, alloc)
	delete(sheet.meta.image, alloc)
	sheet^ = {}
}

advance_aseprite_tag :: proc(sheet: Aseprite_Sheet, tag_name: string, elapsed_ms: int) -> (frame_idx: int, rect: Aseprite_Rect, ok: bool) {
	if len(sheet.frames) == 0 {
		return 0, {}, false
	}

	found_tag := false
	tag: Aseprite_Frame_Tag
	for t in sheet.meta.frame_tags {
		if t.name == tag_name {
			tag = t
			found_tag = true
			break
		}
	}
	if !found_tag {
		return 0, {}, false
	}

	from := clamp(tag.from, 0, len(sheet.frames) - 1)
	to := clamp(tag.to, from, len(sheet.frames) - 1)
	span := to - from + 1
	if span == 1 {
		return from, sheet.frames[from].frame, true
	}

	seq_buf: [64]int
	seq_len := 0
	for i in from ..= to {
		if seq_len < len(seq_buf) {
			seq_buf[seq_len] = i
			seq_len += 1
		}
	}
	if tag.direction == "pingpong" && span > 2 {
		for i := to - 1; i > from; i -= 1 {
			if seq_len < len(seq_buf) {
				seq_buf[seq_len] = i
				seq_len += 1
			}
		}
	}

	total_ms := 0
	for s in 0 ..< seq_len {
		dur := max(sheet.frames[seq_buf[s]].duration, 1)
		total_ms += dur
	}
	if total_ms <= 0 {
		return from, sheet.frames[from].frame, true
	}

	t_ms := elapsed_ms % total_ms
	if t_ms < 0 {
		t_ms += total_ms
	}

	acc := 0
	for s in 0 ..< seq_len {
		idx := seq_buf[s]
		dur := max(sheet.frames[idx].duration, 1)
		acc += dur
		if t_ms < acc {
			return idx, sheet.frames[idx].frame, true
		}
	}
	last := seq_buf[seq_len - 1]
	return last, sheet.frames[last].frame, true
}

load_pixel_texture :: proc(png_bytes: []byte) -> rl.Texture2D {
	img := rl.LoadImageFromMemory(".png", raw_data(png_bytes), c.int(len(png_bytes)))
	defer rl.UnloadImage(img)
	tex := rl.LoadTextureFromImage(img)
	rl.SetTextureFilter(tex, .POINT)
	return tex
}

rect_to_rl :: proc(r: Aseprite_Rect) -> rl.Rectangle {
	return rl.Rectangle{f32(r.x), f32(r.y), f32(r.w), f32(r.h)}
}
