package td_game

// Default tuning for Brass Bastion Tower Defense.
// When launched from Catbot's Odin Workshop (`POST /api/launch-tower-defense`),
// the server copies `tower-defense-starter/` into a temporary build folder and
// replaces ONLY this file with validated, finite, clamped numeric constants.
START_GOLD  :: 120
WAVE_SPEED  :: f32(1.000)
TOWER_RANGE :: f32(140.000)
