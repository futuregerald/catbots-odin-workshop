package game

// Default physics tuning for Catbot's Workshop Cartridge.
// When launching from Catbot's Odin Workshop (`POST /api/launch-raylib`), the
// server copies `starter-project/` to a temporary build folder and replaces ONLY
// this file with validated, finite, clamped `f32` constants.
JUMP_VEL :: f32(-380.0)
GRAVITY  :: f32(980.0)
