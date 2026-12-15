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
	goal_summary:  string         `json:"goalSummary"`,
	stage_hint:    string         `json:"stageHint"`,
	starter_code:  string         `json:"starterCode"`,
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
	missions := get_all_missions()
	beats := make([]Level_Beat, len(missions), alloc)
	for m, i in missions {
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

rewrite_raylib_import_for_sandbox :: proc(code: string, alloc: mem.Allocator) -> string {
	sb := strings.builder_make(alloc)
	first := true
	rest := code
	for line in strings.split_lines_iterator(&rest) {
		if !first {
			strings.write_byte(&sb, '\n')
		}
		first = false
		trimmed := strings.trim_space(line)
		if strings.has_prefix(trimmed, "import ") && strings.contains(line, `"vendor:raylib"`) {
			replaced, _ := strings.replace_all(line, `"vendor:raylib"`, `"./mock_rl"`, context.temp_allocator)
			strings.write_string(&sb, replaced)
		} else {
			strings.write_string(&sb, line)
		}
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
