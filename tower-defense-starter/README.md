# Brass Bastion Tower Defense (`tower-defense-starter`)

A complete, zero-dependency native Odin + `vendor:raylib` Tower Defense starter built for **Act III** of Catbot's Odin Workshop.

## Features
- **Compile-Time Embedded Aseprite Assets (`#load`)**: Loads `assets/clockwork_creep.{png,json}`, `assets/brass_towers.{png,json}`, and `assets/fx_sparks.{png,json}` directly into the binary via `rl.LoadImageFromMemory` + `rl.SetTextureFilter(tex, .POINT)` for razor-sharp pixel art.
- **BFS Flow-Field Pathfinding (`grid.odin`)**: Fixed-capacity queue reverse BFS from `EXIT_COORD` with speculative choke-point rejection that never leaves the grid mutated.
- **Data-Oriented Entities (`game.odin`)**: `[Tower_Kind]Tower_Spec` lookup tables, `.First` / `.Closest` / `.Strongest` targeting AI, `{idx, gen}` generational creep handles preventing ABA missile hijacks, `#soa[MAX_SPARKS]Hit_Spark` particle bursts, and exhaustive `union #no_nil` tower upgrades (`Tier_Base` → `Tier_Mk2` → `Tier_Overclock`).
- **Idiomatic Odin Game Tests (`game_test.odin`)**: Table-driven BFS choke tests, Aseprite `forward` & `pingpong` tag tests, ABA stale-handle fizzle tests, economy/upgrade tests, `mem.Tracking_Allocator` zero-leak verification, and custom `Failing_Allocator` OOM fault injection.

## Controls
- `1` / `2` / `3`: Select Cannon (`40g`), Tesla (`55g`), or Frost (`45g`) tower
- `Left Click`: Place selected tower on an empty tile, or select an existing tower
- `U`: Upgrade selected tower (`Mk1` → `Mk2` → `Overclock`)
- `T`: Cycle selected tower targeting mode (`FIRST` → `CLOSEST` → `STRONGEST`)
- `Space`: Toggle simulation speed (`1.0x` / `2.0x`)
- `R`: Reset the bastion

## Run & Test Commands
```bash
# Run the native desktop game
odin run tower-defense-starter -debug

# Strict style & vet checks
odin check tower-defense-starter -strict-style -vet
odin check tower-defense-starter -debug -strict-style -vet

# Unit tests with Tracking_Allocator (0 leaks)
odin test tower-defense-starter -debug -strict-style -vet

# AddressSanitizer verification
odin test tower-defense-starter -debug -sanitize:address

# Regenerate deterministic Aseprite PNG + JSON sprite sheets
python3 tools/gen_aseprite_sheets.py
```
