package workshop_server

import "core:mem"
import "core:strings"

Harness_Mode :: enum {
	Standalone_Main,
	Bench_State_Fini,
	Tracking_Harness,
}

Mission_Line :: struct {
	line_num:       int    `json:"lineNum"`,
	text:           string `json:"text"`,
	toy_id:         string `json:"toyId"`,
	plain_english:  string `json:"plainEnglish"`,
	compare_bridge: string `json:"compareBridge"`,
}

Dare_Preset :: struct {
	id:    string `json:"id"`,
	label: string `json:"label"`,
	code:  string `json:"code"`,
	hint:  string `json:"hint"`,
}

Level_Beat :: struct {
	id:                  string   `json:"id"`,
	kind:                string   `json:"kind"`,
	intended_difficulty: int      `json:"intendedDifficulty"`,
	rules:               []string `json:"rules"`,
	new_concepts:        []string `json:"newConcepts"`,
	goal:                string   `json:"goal"`,
	minutes:             int      `json:"minutes"`,
}

Source_Dive :: struct {
	title:   string `json:"title"`,
	path:    string `json:"path"`,
	excerpt: string `json:"excerpt"`,
	note:    string `json:"note"`,
}

Mission_Spec :: struct {
	id:            string         `json:"id"`,
	number:        int            `json:"number"`,
	act:           int            `json:"act"`,
	title:         string         `json:"title"`,
	subtitle:      string         `json:"subtitle"`,
	badge:         string         `json:"badge"`,
	file_name:     string         `json:"fileName"`,
	minutes:       int            `json:"minutes"`,
	harness_mode:  Harness_Mode   `json:"-"`,
	toy_kind:      string         `json:"toyKind"`,
	uses_mock_rl:  bool           `json:"usesMockRl"`,
	can_launch_rl: bool           `json:"canLaunchRaylib"`,
	launch_kind:   string         `json:"launchKind"`,
	goal_summary:     string         `json:"goalSummary"`,
	stage_hint:       string         `json:"stageHint"`,
	provided_types:   string         `json:"providedTypes"`,
	harness_entry:    string         `json:"harnessEntry"`,
	harness_note:     string         `json:"harnessNote"`,
	raw_harness_main: string         `json:"-"`,
	starter_code:     string         `json:"starterCode"`,
	solution_code: string         `json:"solutionCode"`,
	lines:         []Mission_Line `json:"lines"`,
	dares:         []Dare_Preset  `json:"dares"`,
	source_dive:   Source_Dive    `json:"sourceDive"`,
	beat:          Level_Beat     `json:"beat"`,
}

Missions_Payload :: struct {
	version:         int             `json:"version"`,
	session_minutes: int             `json:"sessionMinutes"`,
	missions:        []Mission_Spec  `json:"missions"`,
	beats:           []Level_Beat    `json:"beats"`,
	blueprints:      []Act_Blueprint `json:"blueprints"`,
}

Sandbox_File :: struct {
	rel_path: string,
	content:  string,
}

@(private = "file")
g_all_missions: [len(MISSIONS_ACT1_2) + len(MISSIONS_ACT3_TD) + len(MISSIONS_ACT4_CONC) + len(MISSIONS_ACT5_REST)]Mission_Spec

@(init)
init_all_missions :: proc "contextless" () {
	offset := 0
	copy(g_all_missions[offset:], MISSIONS_ACT1_2[:])
	offset += len(MISSIONS_ACT1_2)
	copy(g_all_missions[offset:], MISSIONS_ACT3_TD[:])
	offset += len(MISSIONS_ACT3_TD)
	copy(g_all_missions[offset:], MISSIONS_ACT4_CONC[:])
	offset += len(MISSIONS_ACT4_CONC)
	copy(g_all_missions[offset:], MISSIONS_ACT5_REST[:])
}

get_all_missions :: proc() -> []Mission_Spec {
	return g_all_missions[:]
}

find_mission :: proc(id: string) -> (Mission_Spec, bool) {
	for m in g_all_missions {
		if m.id == id {
			return m, true
		}
	}
	return {}, false
}

build_missions_payload :: proc(alloc: mem.Allocator) -> Missions_Payload {
	src := get_all_missions()
	missions := make([]Mission_Spec, len(src), alloc)
	copy(missions, src)
	beats := make([]Level_Beat, len(src), alloc)
	for m, i in src {
		if len(m.raw_harness_main) > 0 {
			missions[i].harness_entry = sanitize_harness_for_display(m.raw_harness_main, alloc)
		}
		beats[i] = m.beat
	}
	return Missions_Payload{
		version         = 1,
		session_minutes = 15,
		missions        = missions,
		beats           = beats,
		blueprints      = get_all_blueprints(),
	}
}

@(private = "file")
strip_line_comment_code :: proc(line: string) -> string {
	in_dq := false
	in_bq := false
	in_sq := false
	i := 0
	for i < len(line) {
		ch := line[i]
		if in_dq {
			if ch == '\\' && i + 1 < len(line) {
				i += 2
				continue
			}
			if ch == '"' {
				in_dq = false
			}
			i += 1
			continue
		}
		if in_bq {
			if ch == '`' {
				in_bq = false
			}
			i += 1
			continue
		}
		if in_sq {
			if ch == '\\' && i + 1 < len(line) {
				i += 2
				continue
			}
			if ch == '\'' {
				in_sq = false
			}
			i += 1
			continue
		}
		if ch == '"' {
			in_dq = true
		} else if ch == '`' {
			in_bq = true
		} else if ch == '\'' {
			in_sq = true
		} else if ch == '/' && i + 1 < len(line) && line[i + 1] == '/' {
			return line[:i]
		}
		i += 1
	}
	return line
}

@(private = "file")
line_brace_delta :: proc(line: string) -> int {
	code := strip_line_comment_code(line)
	delta := 0
	in_dq := false
	in_bq := false
	in_sq := false
	i := 0
	for i < len(code) {
		ch := code[i]
		if in_dq {
			if ch == '\\' && i + 1 < len(code) {
				i += 2
				continue
			}
			if ch == '"' {
				in_dq = false
			}
			i += 1
			continue
		}
		if in_bq {
			if ch == '`' {
				in_bq = false
			}
			i += 1
			continue
		}
		if in_sq {
			if ch == '\\' && i + 1 < len(code) {
				i += 2
				continue
			}
			if ch == '\'' {
				in_sq = false
			}
			i += 1
			continue
		}
		if ch == '"' {
			in_dq = true
		} else if ch == '`' {
			in_bq = true
		} else if ch == '\'' {
			in_sq = true
		} else if ch == '{' {
			delta += 1
		} else if ch == '}' {
			delta -= 1
		}
		i += 1
	}
	return delta
}

sanitize_harness_for_display :: proc(raw: string, alloc: mem.Allocator) -> string {
	if len(raw) == 0 {
		return ""
	}
	lines := strings.split_lines(raw, context.temp_allocator)
	kept := make([dynamic]string, 0, len(lines), context.temp_allocator)

	i := 0
	for i < len(lines) {
		line := lines[i]
		trimmed := strings.trim_space(line)

		// 1. Strip brace-balanced Bench_M*_Event :: struct { ... } (and preceding @(private = "file"))
		if strings.has_prefix(trimmed, "Bench_M") && strings.contains(trimmed, "_Event :: struct") {
			if len(kept) > 0 && strings.trim_space(kept[len(kept) - 1]) == `@(private = "file")` {
				pop(&kept)
			}
			depth := line_brace_delta(line)
			i += 1
			for i < len(lines) && depth > 0 {
				depth += line_brace_delta(lines[i])
				i += 1
			}
			continue
		}

		// 2. Strip brace-balanced evt := Bench_M*_Event{ ... } + paired json.marshal + @@CATBOT_EVENT block
		if strings.contains(trimmed, ":= Bench_M") && strings.contains(trimmed, "_Event{") {
			depth := line_brace_delta(line)
			i += 1
			for i < len(lines) && depth > 0 {
				depth += line_brace_delta(lines[i])
				i += 1
			}
			if i < len(lines) && strings.contains(lines[i], "json.marshal(evt,") {
				i += 1
				if i < len(lines) && strings.has_prefix(strings.trim_space(lines[i]), "if ") {
					block_end := i
					d := line_brace_delta(lines[block_end])
					has_catbot := strings.contains(lines[block_end], "@@CATBOT_EVENT")
					block_end += 1
					for block_end < len(lines) && d > 0 {
						if strings.contains(lines[block_end], "@@CATBOT_EVENT") {
							has_catbot = true
						}
						d += line_brace_delta(lines[block_end])
						block_end += 1
					}
					if has_catbot {
						i = block_end
					}
				}
			}
			continue
		}

		// 3. Drop any stray telemetry / mock_state lines if present
		if strings.contains(trimmed, "@@CATBOT_EVENT") ||
		   strings.contains(trimmed, "__NONCE__") ||
		   strings.contains(trimmed, "mock_state") {
			i += 1
			continue
		}

		// 4. Rewrite mock_rl import to vendor:raylib
		if strings.contains(line, `"./mock_rl"`) {
			rewritten, _ := strings.replace_all(line, `"./mock_rl"`, `"vendor:raylib"`, context.temp_allocator)
			append(&kept, rewritten)
		} else {
			append(&kept, line)
		}
		i += 1
	}

	// Check whether json. or fmt. are still used in non-import, non-comment code
	uses_json := false
	uses_fmt := false
	for line in kept {
		t := strings.trim_space(line)
		if strings.has_prefix(t, "import ") || strings.has_prefix(t, "//") {
			continue
		}
		code := strip_line_comment_code(line)
		if strings.contains(code, "json.") {
			uses_json = true
		}
		if strings.contains(code, "fmt.") {
			uses_fmt = true
		}
	}

	filtered := make([dynamic]string, 0, len(kept), context.temp_allocator)
	for line in kept {
		t := strings.trim_space(line)
		if !uses_json && t == `import "core:encoding/json"` {
			continue
		}
		if !uses_fmt && t == `import "core:fmt"` {
			continue
		}
		append(&filtered, line)
	}

	// Collapse consecutive blank lines, trim leading/trailing blank lines,
	// and drop blank lines immediately preceding a closing brace.
	cleaned := make([dynamic]string, 0, len(filtered), context.temp_allocator)
	for line, idx in filtered {
		is_blank := len(strings.trim_space(line)) == 0
		if is_blank {
			if len(cleaned) == 0 {
				continue
			}
			if len(strings.trim_space(cleaned[len(cleaned) - 1])) == 0 {
				continue
			}
			// Look ahead to next non-blank line; if none or it starts with '}', skip this blank line.
			next_non_blank := ""
			for j := idx + 1; j < len(filtered); j += 1 {
				nt := strings.trim_space(filtered[j])
				if len(nt) > 0 {
					next_non_blank = nt
					break
				}
			}
			if len(next_non_blank) == 0 || strings.has_prefix(next_non_blank, "}") {
				continue
			}
			append(&cleaned, "")
		} else {
			append(&cleaned, line)
		}
	}

	sb := strings.builder_make(alloc)
	for line, idx in cleaned {
		if idx > 0 {
			strings.write_byte(&sb, '\n')
		}
		strings.write_string(&sb, line)
	}
	return strings.to_string(sb)
}

@(private = "file")
segment_starts_with_import :: proc(seg: string) -> bool {
	s := strings.trim_left_space(seg)
	for strings.has_prefix(s, "/*") {
		end_idx := strings.index(s[2:], "*/")
		if end_idx < 0 {
			return false
		}
		s = strings.trim_left_space(s[2 + end_idx + 2:])
	}
	if !strings.has_prefix(s, "import") {
		return false
	}
	if len(s) == len("import") {
		return false
	}
	next_ch := s[len("import")]
	return next_ch == ' ' || next_ch == '\t' || next_ch == '"' || next_ch == '`'
}

@(private = "file")
rewrite_import_segment :: proc(seg: string, alloc: mem.Allocator) -> string {
	if !segment_starts_with_import(seg) {
		return seg
	}
	cur := seg
	if strings.contains(cur, `"vendor:raylib"`) {
		cur, _ = strings.replace_all(cur, `"vendor:raylib"`, `"./mock_rl"`, alloc)
	}
	if strings.contains(cur, "`vendor:raylib`") {
		cur, _ = strings.replace_all(cur, "`vendor:raylib`", `"./mock_rl"`, alloc)
	}
	return cur
}

rewrite_raylib_import_for_sandbox :: proc(code: string, alloc: mem.Allocator) -> string {
	sb := strings.builder_make(alloc)
	first := true
	in_block_comment := false
	rest := code
	for line in strings.split_lines_iterator(&rest) {
		if !first {
			strings.write_byte(&sb, '\n')
		}
		first = false

		cur_line := line
		if in_block_comment {
			end_idx := strings.index(cur_line, "*/")
			if end_idx < 0 {
				strings.write_string(&sb, cur_line)
				continue
			}
			strings.write_string(&sb, cur_line[:end_idx + 2])
			in_block_comment = false
			cur_line = cur_line[end_idx + 2:]
			if len(cur_line) == 0 {
				continue
			}
		}

		in_dquote := false
		in_bquote := false
		comment_start := len(cur_line)
		i := 0
		for i < len(cur_line) {
			ch := cur_line[i]
			if in_dquote {
				if ch == '\\' && i + 1 < len(cur_line) {
					i += 2
					continue
				}
				if ch == '"' {
					in_dquote = false
				}
				i += 1
				continue
			}
			if in_bquote {
				if ch == '`' {
					in_bquote = false
				}
				i += 1
				continue
			}
			if ch == '"' {
				in_dquote = true
				i += 1
				continue
			}
			if ch == '`' {
				in_bquote = true
				i += 1
				continue
			}
			if ch == '/' && i + 1 < len(cur_line) && cur_line[i + 1] == '/' {
				comment_start = i
				break
			}
			if ch == '/' && i + 1 < len(cur_line) && cur_line[i + 1] == '*' {
				close_idx := strings.index(cur_line[i + 2:], "*/")
				if close_idx < 0 {
					comment_start = i
					in_block_comment = true
					break
				}
				i = i + 2 + close_idx + 2
				continue
			}
			i += 1
		}

		code_part := cur_line[:comment_start]
		tail_part := cur_line[comment_start:]

		seg_start := 0
		in_dq := false
		in_bq := false
		j := 0
		for j < len(code_part) {
			ch := code_part[j]
			if in_dq {
				if ch == '\\' && j + 1 < len(code_part) {
					j += 2
					continue
				}
				if ch == '"' {
					in_dq = false
				}
				j += 1
				continue
			}
			if in_bq {
				if ch == '`' {
					in_bq = false
				}
				j += 1
				continue
			}
			if ch == '"' {
				in_dq = true
			} else if ch == '`' {
				in_bq = true
			} else if ch == ';' {
				seg := code_part[seg_start:j]
				strings.write_string(&sb, rewrite_import_segment(seg, context.temp_allocator))
				strings.write_byte(&sb, ';')
				seg_start = j + 1
			}
			j += 1
		}
		strings.write_string(&sb, rewrite_import_segment(code_part[seg_start:], context.temp_allocator))
		strings.write_string(&sb, tail_part)
	}
	if strings.has_suffix(code, "\n") {
		strings.write_byte(&sb, '\n')
	}
	return strings.to_string(sb)
}

inject_nonce :: proc(tmpl, nonce: string, alloc: mem.Allocator) -> string {
	out, _ := strings.replace_all(tmpl, "__NONCE__", nonce, alloc)
	return out
}

// Pure-Odin headless mock of `vendor:raylib` used inside sandbox missions so
// real `import rl "vendor:raylib"` syntax compiles and runs in <200ms with zero
// Cocoa/OpenGL window hang. Native desktop launches always link real `vendor:raylib`.
MOCK_RL_SOURCE :: `package mock_rl

import "core:c"

Color :: struct {
	r, g, b, a: u8,
}

Vector2 :: [2]f32

Rectangle :: struct {
	x, y, width, height: f32,
}

Image :: struct {
	data:    rawptr,
	width:   i32,
	height:  i32,
	mipmaps: i32,
	format:  i32,
}

Texture2D :: struct {
	id:     u32,
	width:  i32,
	height: i32,
}

TextureFilter :: enum c.int {
	POINT           = 0,
	BILINEAR        = 1,
	TRILINEAR       = 2,
	ANISOTROPIC_4X  = 3,
	ANISOTROPIC_8X  = 4,
	ANISOTROPIC_16X = 5,
}

Camera2D :: struct {
	offset:   Vector2,
	target:   Vector2,
	rotation: f32,
	zoom:     f32,
}

KeyboardKey :: enum i32 {
	SPACE = 32,
	A     = 65,
	D     = 68,
	W     = 87,
	RIGHT = 262,
	LEFT  = 263,
	UP    = 265,
	F2    = 291,
}

WHITE    :: Color{255, 255, 255, 255}
BLACK    :: Color{0, 0, 0, 255}
RAYWHITE :: Color{245, 245, 245, 255}
BLANK    :: Color{0, 0, 0, 0}

Mock_State :: struct {
	window_opened:  bool,
	window_closed:  bool,
	frames:         int,
	max_frames:     int,
	in_drawing:     bool,
	draw_calls:     int,
	mirrored:       bool,
	last_dst_w:     f32,
	last_dst_h:     f32,
	pressed_space:  bool,
	point_filtered: bool,
}

mock_state := Mock_State{max_frames = 3}

InitWindow :: proc(width, height: i32, title: cstring) {
	_ = width
	_ = height
	_ = title
	mock_state.window_opened = true
}

CloseWindow :: proc() {
	mock_state.window_closed = true
}

SetTargetFPS :: proc(fps: i32) {
	_ = fps
}

WindowShouldClose :: proc() -> bool {
	if mock_state.frames >= mock_state.max_frames {
		return true
	}
	return false
}

BeginDrawing :: proc() {
	mock_state.in_drawing = true
}

ClearBackground :: proc(color: Color) {
	_ = color
}

EndDrawing :: proc() {
	if mock_state.in_drawing {
		mock_state.frames += 1
		mock_state.in_drawing = false
	}
}

GetFrameTime :: proc() -> f32 {
	return 1.0 / 60.0
}

IsKeyPressed :: proc(key: KeyboardKey) -> bool {
	if key == .SPACE {
		return mock_state.pressed_space
	}
	return false
}

IsKeyDown :: proc(key: KeyboardKey) -> bool {
	return IsKeyPressed(key)
}

LoadImageFromMemory :: proc(file_type: cstring, file_data: rawptr, data_size: c.int) -> Image {
	_ = file_type
	_ = file_data
	_ = data_size
	return Image{width = 32, height = 32, mipmaps = 1}
}

UnloadImage :: proc(image: Image) {
	_ = image
}

LoadTextureFromImage :: proc(image: Image) -> Texture2D {
	return Texture2D{id = 1, width = image.width, height = image.height}
}

SetTextureFilter :: proc(texture: Texture2D, filter: TextureFilter) {
	_ = texture
	if filter == .POINT {
		mock_state.point_filtered = true
	}
}

DrawTexturePro :: proc(texture: Texture2D, srcrec, dstrec: Rectangle, origin: Vector2, rotation: f32, tint: Color) {
	_ = texture
	_ = origin
	_ = rotation
	_ = tint
	mock_state.draw_calls += 1
	if srcrec.width < 0 {
		mock_state.mirrored = true
	}
	mock_state.last_dst_w = dstrec.width
	mock_state.last_dst_h = dstrec.height
}

GetScreenToWorld2D :: proc(pos: Vector2, camera: Camera2D) -> Vector2 {
	z := camera.zoom if camera.zoom != 0 else f32(1.0)
	return Vector2{
		(pos.x - camera.offset.x) / z + camera.target.x,
		(pos.y - camera.offset.y) / z + camera.target.y,
	}
}

DrawRectangle :: proc(x, y, w, h: i32, color: Color) {
	_ = x; _ = y; _ = w; _ = h; _ = color
}

DrawRectangleRec :: proc(rec: Rectangle, color: Color) {
	_ = rec; _ = color
}

DrawText :: proc(text: cstring, x, y, font_size: i32, color: Color) {
	_ = text; _ = x; _ = y; _ = font_size; _ = color
}
`

build_mission_sandbox_files :: proc(
	mission: Mission_Spec,
	user_code: string,
	nonce: string,
	alloc: mem.Allocator,
) -> []Sandbox_File {
	files := make([dynamic]Sandbox_File, 0, 4, alloc)

	staged_user := user_code
	if mission.uses_mock_rl {
		staged_user = rewrite_raylib_import_for_sandbox(user_code, alloc)
		append(&files, Sandbox_File{
			rel_path = "mock_rl/raylib.odin",
			content  = MOCK_RL_SOURCE,
		})
	}
	append(&files, Sandbox_File{
		rel_path = "user.odin",
		content  = staged_user,
	})

	if build_act1_2_sandbox_files(mission.id, nonce, &files, alloc) {
		return files[:]
	}
	if build_act3_sandbox_files(mission.id, nonce, &files, alloc) {
		return files[:]
	}
	if build_act4_sandbox_files(mission.id, nonce, &files, alloc) {
		return files[:]
	}
	_ = build_act5_sandbox_files(mission.id, nonce, &files, alloc)
	return files[:]
}
