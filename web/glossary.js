// Catbot's Odin Workshop — Beginner-Zero Odin Field Manual & Term Glossary
// Every entry assumes zero prior Odin or systems programming experience.

export const GLOSSARY_CATEGORIES = [
  'All',
  'Basics',
  'Types',
  'Procedures',
  'Loops',
  'Memory',
  'Data',
  'Raylib',
  'Concurrency',
  'REST API',
];

export const GLOSSARY_TERMS = [
  {
    id: 'package',
    term: 'package',
    title: 'Package Declaration (Folder Name)',
    category: 'Basics',
    meaning:
      'Every .odin file starts with a package line that names the folder of code it belongs to. All .odin files in the same folder share the same package name and can see each other automatically without extra include headers.',
    validInputs:
      'Use `package main` for runnable programs (anything with a `main :: proc()`). Use a lowercase library name like `package workshop_server` or `package game` for reusable folders.',
    example: `package main

import "core:fmt"

main :: proc() {
\tfmt.println("Hello from package main!")
}`,
    gotcha:
      'Every file inside the same folder must declare the exact same package name, or Odin refuses to compile the folder.',
    missions: ['M1', 'M2', 'M3', 'M4', 'M5', 'M6', 'M7', 'M8', 'M9', 'M10', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#packages',
    aliases: ['package', 'package main'],
  },
  {
    id: 'import',
    term: 'import',
    title: 'Import Library Collection',
    category: 'Basics',
    meaning:
      'Loads another package so you can call its procedures and types. Odin ships with two built-in collections: `core:` (standard library like printing, math, JSON, files) and `vendor:` (bundled C bindings like Raylib).',
    validInputs:
      'Quoted path such as `import "core:fmt"`, `import "core:mem/virtual"`, or with a short alias like `import rl "vendor:raylib"` so you can type `rl.InitWindow(...)`.',
    example: `import "core:fmt"
import rl "vendor:raylib"

// Now call fmt.println(...) and rl.InitWindow(...)`,
    gotcha:
      'Odin treats unused imports as compile errors so your code stays clean. Remove any import you are not calling yet.',
    missions: ['M1', 'M4', 'M5', 'M6', 'M7', 'M8', 'M9', 'M10', 'M11'],
    docsUrl: 'https://odin-lang.org/docs/overview/#import-statement',
    aliases: ['import', 'import "core:fmt"', 'core:fmt', 'vendor:raylib', 'core:os'],
  },
  {
    id: 'const-bind',
    term: '::',
    title: 'Compile-Time Constant Binding (`::`)',
    category: 'Basics',
    meaning:
      'Double-colon `::` binds a name to something fixed forever at compile time: a constant number, a procedure (`proc`), a struct blueprint, or an enum. It can never be reassigned while the program runs.',
    validInputs:
      'Constants (`BASE_BOOST :: f32(25.0)`), procedures (`main :: proc() {}`), or type definitions (`Cat :: struct { ... }`).',
    example: `BASE_BOOST :: f32(25.0)
MAX_HP     :: 3

heal :: proc(c: ^Cat) {
\tc.hp = MAX_HP
}`,
    gotcha:
      'Do not use `::` for a value that changes while the game runs (like `fuel` or `score`) — use `:=` or `: int =` for changeable variables.',
    missions: ['M1', 'M2', 'M3', 'M4', 'M8', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#constant-declarations',
    aliases: ['::', ':: vs :=', 'BASE_BOOST :: f32(25.0)'],
  },
  {
    id: 'var-infer',
    term: ':=',
    title: 'Short Variable Declaration (`:=`)',
    category: 'Basics',
    meaning:
      'Colon-equals `:=` creates a brand-new changeable variable and automatically figures out its type from the value on the right side. After it exists, update it with a plain `=` sign.',
    validInputs:
      'Any starting value: `coins := 6` (int), `speed := 4.5` (f64 unless cast like `f32(4.5)`), `name := "Catbot"` (string), `awake := true` (bool).',
    example: `coins := 6        // creates a new int variable
coins = coins + 2 // plain = updates the existing variable`,
    gotcha:
      'Using `:=` twice on the same variable name in the same block is a compile error. Use `:=` only to create, and `=` to update.',
    missions: ['M2', 'M3', 'M4', 'M5', 'M6', 'M8', 'M9', 'M10', 'M11'],
    docsUrl: 'https://odin-lang.org/docs/overview/#variable-declarations',
    aliases: [':='],
  },
  {
    id: 'type-annot',
    term: ':',
    title: 'Explicit Type Annotation (`name: Type`)',
    category: 'Basics',
    meaning:
      'A single colon `:` attaches a specific type to a variable, parameter, or struct field. Write `name: Type` to start at zero, or `name: Type = value` to pick an exact type AND starting value.',
    validInputs:
      'Examples: `empty_cubby: int` (starts at `0`), `scale: f32 = 4.5` (explicit 32-bit float), `speed: int` (procedure input parameter).',
    example: `empty_cubby: int     // starts at 0 automatically
scale: f32 = 4.5     // explicitly f32 instead of default f64`,
    gotcha:
      'In Odin the variable name always comes FIRST and the type comes SECOND (`scale: f32`), the reverse of C/Java (`float scale`).',
    missions: ['M2', 'M3', 'M4', 'M5', 'M8', 'M9'],
    docsUrl: 'https://odin-lang.org/docs/overview/#variable-declarations',
    aliases: [':', ': f32 =', ': int'],
  },
  {
    id: 'zero-init',
    term: 'zero-init',
    title: 'Guaranteed Zero Initialization',
    category: 'Basics',
    meaning:
      'Whenever you declare a variable without an `=` value (like `empty_cubby: int`), Odin automatically fills its memory with clean zeros: `0` for numbers, `0.0` for floats, `false` for bools, `""` for strings, and `nil` for pointers.',
    validInputs:
      'Works on every type: `n: int`, `pos: rl.Vector2`, `arena: virtual.Arena`, `world: Finale_World`.',
    example: `empty_cubby: int  // guaranteed to be 0, never random garbage!
alive: bool       // guaranteed to be false`,
    gotcha:
      'Unlike C or C++, you never get random leftover RAM garbage from uninitialized variables in Odin (unless you opt in with `---`).',
    missions: ['M2', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#zero-values',
    aliases: ['zero-init', 'empty_cubby: int'],
  },
  {
    id: 'int',
    term: 'int',
    title: 'Whole Number (Signed Integer)',
    category: 'Types',
    meaning:
      'Stores whole counting numbers with no decimal point — positive, zero, or negative. On 64-bit computers (Mac/PC), `int` is 64 bits wide and is the default type for counts, scores, loop indices, and array lengths.',
    validInputs:
      'Whole numbers only: `0`, `6`, `14`, `-10`, `25000`, `1_000_000`, or built-in type limits like `max(int)`. Underscores are allowed for readability. Never write a decimal point like `8.0` for an `int`.',
    example: `fuel: int = 14
coins: int = 8
total := fuel + coins // 22 (int)`,
    gotcha:
      'You cannot directly multiply or add an `int` with an `f32` decimal! Wrap the integer in `f32(fuel)` first.',
    missions: ['M2', 'M3', 'M4', 'M5', 'M6', 'M9', 'M10', 'M11', 'M12', 'M14', 'M16', 'M23', 'M25'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['int', 'i32', 'i64', 'max(int)'],
  },
  {
    id: 'f32',
    term: 'f32',
    title: '32-Bit Decimal Number (Float)',
    category: 'Types',
    meaning:
      'A 32-bit floating-point number that holds fractional decimals like `4.5`, `-420.0`, or `0.05`. Games, GPUs, and Raylib use `f32` everywhere for positions, speeds, gravity, colors, and zoom because it is compact and hardware-fast.',
    validInputs:
      'Any decimal or whole number literal assigned to `f32`: `0.0`, `4.5`, `25.0`, `-420.0`, `980.0`, `1.0 / 60.0`. Holds roughly 7 significant digits up to `+-3.4e38`.',
    example: `scale: f32 = 4.5
jump_vel :: f32(-420.0)
charge := f32(14 + 8) * scale // 99.0 as f32`,
    gotcha:
      'If you write `scale := 4.5` without `: f32`, Odin defaults untyped decimal variables to `f64`! Write `scale: f32 = 4.5` or `f32(4.5)` when matching `f32` math or Raylib.',
    missions: ['M2', 'M5', 'M8', 'M9', 'M10', 'M12', 'M15', 'M16'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['f32', '-> f32', 'clamp'],
  },
  {
    id: 'f64',
    term: 'f64',
    title: '64-Bit High-Precision Decimal',
    category: 'Types',
    meaning:
      'A double-precision floating-point decimal with ~15 digits of accuracy. Odin picks `f64` when you declare a decimal variable with `:=` and no explicit type, and it is ideal for timers, rate-limit token buckets, telemetry, and scientific math.',
    validInputs:
      'Decimal literals like `3.1415926535`, `0.0001`, `-120.5`, built-ins like `clamp(val, lo, hi)`, or casts like `f64(charge)`.',
    example: `pi := 3.14159265358979 // inferred as f64
wide := f64(f32(4.5))  // explicit conversion from f32 to f64`,
    gotcha:
      'Odin will not silently mix `f32` and `f64` in the same expression. Cast explicitly with `f32(x)` or `f64(x)`.',
    missions: ['M2', 'M8', 'M10', 'M26'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['f64'],
  },
  {
    id: 'u32',
    term: 'u32',
    title: '32-Bit Unsigned Whole Number',
    category: 'Types',
    meaning:
      'An unsigned 32-bit integer that stores ONLY zero and positive whole numbers (never negative). Commonly used for entity IDs, generation counters, GPU texture IDs, and byte counts.',
    validInputs:
      'Whole numbers from `0` up to `4_294_967_295` (about 4.29 billion). Negative numbers like `-1` are invalid.',
    example: `Entity_Handle :: struct {
\tidx: u32,
\tgen: u32,
}`,
    gotcha:
      'Subtracting past `0` on an unsigned number wraps around to a huge number (`4_294_967_295`). Check `idx >= count` before subtracting.',
    missions: ['M12', 'M15'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['u32', 'u8', 'uint'],
  },
  {
    id: 'bool',
    term: 'bool',
    title: 'True / False Switch (`bool`)',
    category: 'Types',
    meaning:
      'A simple yes/no switch that can hold only two values: `true` or `false`. Used for `if` conditions, inline ternaries (`a if cond else b` or `cond ? a : b`), key presses, alive flags, and success checks (`ok: bool`).',
    validInputs:
      'Only `true`, `false`, comparisons like `charge >= 100.0`, `!coin.collected`, `a && b`, or inline expressions like `a if c else b`.',
    example: `facing_left: bool = true
flip: f32 = -1 if facing_left else 1
if !coin.collected && coin.x <= 80.0 {
\tcoin.collected = true
}`,
    gotcha:
      'Unlike C or JavaScript, Odin does NOT let you write `if count` on a number. Always write an explicit boolean test like `if count > 0`.',
    missions: ['M5', 'M7', 'M8', 'M9', 'M12', 'M23'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['bool', 'true', 'false', 'a if c else b', 'a if cond else b', 'cond ? a : b'],
  },
  {
    id: 'string',
    term: 'string',
    title: 'UTF-8 Text (`string`)',
    category: 'Types',
    meaning:
      'Odin text string stored as a pointer to UTF-8 bytes plus its exact length. Because it carries its own length, checking `len(s)` is instant and slicing text (`s[:n]`, `s[n:]`) is safe.',
    validInputs:
      'Double-quoted text `"Meow! Catbot is awake!"` (supports `\\n`, `\\"`) or raw backtick strings `` `{"status":"draining"}` `` (no backslash escaping needed — great for JSON literals!).',
    example: `greeting := "Meow! Catbot is awake!"
raw_json := \`{"status":"ready"}\`
fmt.println(greeting, len(raw_json))`,
    gotcha:
      'Odin strings are NOT null-terminated (`\\0`) by default. When calling C/Raylib functions that expect a C string, pass a `cstring` instead.',
    missions: ['M1', 'M4', 'M6', 'M12', 'M23', 'M24', 'M25', 'M26', 'M27'],
    docsUrl: 'https://odin-lang.org/docs/overview/#string-type',
    aliases: ['string', 'raw backtick string', 'backtick string'],
  },
  {
    id: 'cstring',
    term: 'cstring',
    title: 'C-Compatible Text (`cstring`)',
    category: 'Types',
    meaning:
      'A null-terminated C string (`\\0` at the end) required by C libraries like Raylib (`rl.InitWindow`, `rl.DrawText`). String literals like `"Catbot"` convert to `cstring` automatically, while dynamic text uses `fmt.ctprintf`.',
    validInputs:
      'A literal like `"Catbot"` where a `cstring` is expected, or formatted via `fmt.ctprintf("SCORE: %d", score)`.',
    example: `label: cstring = fmt.ctprintf("SCORE: %d", score)
rl.DrawText(label, 20, 20, 24, rl.WHITE)`,
    gotcha:
      'You cannot pass a regular runtime `string` variable directly to `rl.DrawText` — format it with `fmt.ctprintf` or convert with `strings.clone_to_cstring`.',
    missions: ['M5', 'M7'],
    docsUrl: 'https://odin-lang.org/docs/overview/#string-type',
    aliases: ['cstring'],
  },
  {
    id: 'cast-f32',
    term: 'f32(...) cast',
    title: 'Explicit Type Conversion (`T(value)`)',
    category: 'Types',
    meaning:
      'Converts a value from one numeric type into another on purpose — for example turning an `int` whole number into an `f32` decimal so you can multiply it by `scale: f32`. Odin refuses silent conversions so precision bugs never hide.',
    validInputs:
      'Write the target type name like a function around the value: `f32(fuel + coins)`, `f32(frame * 32)`, `int(3.9)`, `u8(tile_count & 0xFF)`.',
    example: `fuel := 14        // int
coins := 8        // int
scale: f32 = 4.5  // f32
// Wrap the int sum in f32(...) before multiplying by scale:
charge := f32(25.0) + f32(fuel + coins) * scale`,
    gotcha:
      'Writing `(fuel + coins) * scale` fails to compile with a mismatched-type error! Always wrap the `int` side in `f32(...)`.',
    missions: ['M2', 'M9', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#type-conversions',
    aliases: ['f32(...)', 'f32()', 'f32(...) cast', 'f32(fuel + coins)', 'f32(25.0)', 'u8(...)'],
  },
  {
    id: 'transmute',
    term: 'transmute',
    title: 'Zero-Copy Bit Reinterpretation (`transmute(T)val`)',
    category: 'Types',
    meaning:
      'Reinterprets the exact same memory bytes as a different type of the exact same size with zero copying and zero heap allocation. In Odin, `string` and `[]byte` share the same `{pointer, length}` layout, so `transmute([]byte)sig_hex` hands a read-only byte slice directly to `hex.decode` or `hmac.sum`.',
    validInputs:
      '`transmute([]byte)sig_hex` (views a `string` as `[]byte`) or `transmute(u32)float_val` (views 32-bit float bits as `u32`). Source and destination types must have identical byte sizes.',
    example: `sig_hex := "a1b2c3d4"
// Zero-copy view of string bytes as []byte (same {ptr, len} layout):
raw_sig, dec_err := hex.decode(transmute([]byte)sig_hex, context.temp_allocator)`,
    gotcha:
      'Never mutate bytes through `transmute([]byte)` on a string literal (literals live in read-only memory). For numeric value conversion (`int` to `f32`), use `f32(x)`, NOT `transmute`.',
    missions: ['M26'],
    docsUrl: 'https://odin-lang.org/docs/overview/#transmute',
    aliases: ['transmute', 'transmute([]byte)', 'transmute([]byte)sig_hex'],
  },
  {
    id: 'proc',
    term: 'proc',
    title: 'Procedure (Function) Definition',
    category: 'Procedures',
    meaning:
      'A reusable named block of instructions (called a "function" in JavaScript/Python/Go). In Odin, procedures are declared as `name :: proc(inputs) -> outputs { ... }`. Every runnable program begins inside `main :: proc()`.',
    validInputs:
      'Zero inputs `main :: proc() {}`, typed inputs `speed_tier :: proc(speed: int) -> int`, or multiple named outputs `compute_charge :: proc() -> (fuel: int, coins: int, charge: f32)`.',
    example: `add_bonus :: proc(base: int, bonus: int) -> int {
\treturn base + bonus
}

main :: proc() {
\ttotal := add_bonus(10, 5)
\tfmt.println(total)
}`,
    gotcha:
      'Odin uses `name :: proc()` — NEVER `func name()` (Go) or `function name()` (JS). Procedure parameters are read-only by default unless passed as a pointer `^T`.',
    missions: ['M1', 'M2', 'M3', 'M4', 'M5', 'M6', 'M7', 'M8', 'M9', 'M10', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#procedures',
    aliases: ['proc', 'main :: proc()', 'proc()'],
  },
  {
    id: 'arrow-return',
    term: '->',
    title: 'Procedure Return Type Arrow (`->`)',
    category: 'Procedures',
    meaning:
      'Sits between a procedure\'s input parentheses and `{` to declare what value(s) the procedure hands back to its caller. Odin supports returning multiple values at once inside parentheses — like `(fuel: int, coins: int, charge: f32)` or `(slot: u32, ok: bool)`.',
    validInputs:
      'Single return `-> int`, multiple unnamed `-> (u32, bool)`, or multiple named `-> (fuel: int, coins: int, charge: f32)`. Named outputs automatically exist as local variables initialized to zero!',
    example: `compute_charge :: proc() -> (fuel: int, coins: int, charge: f32) {
\tfuel = 14    // already declared by the -> (...) signature!
\tcoins = 8
\tcharge = 124.0
\treturn fuel, coins, charge
}`,
    gotcha:
      'Because named return values (`fuel`, `coins`, `charge`) are already declared in the `-> (...)` header, assign to them with `=` (NOT `:=`) inside the procedure body!',
    missions: ['M2', 'M3', 'M5', 'M6', 'M10', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#named-results',
    aliases: ['->', '-> f32', '-> int', '-> (fuel: int, coins: int, charge: f32)'],
  },
  {
    id: 'return',
    term: 'return',
    title: 'Return Statement',
    category: 'Procedures',
    meaning:
      'Immediately exits the current procedure and sends the listed values back to whoever called it. The order and types after `return` must match the procedure\'s `->` signature.',
    validInputs:
      '`return` (exit a void proc), `return 1` (single value), or `return fuel, coins, charge` (multiple values separated by commas).',
    example: `speed_tier :: proc(speed: int) -> int {
\tif speed < 40 {
\t\treturn 0
\t}
\treturn 1
}`,
    gotcha:
      'Make sure every value in `return a, b, c` matches the exact order declared after `-> (...)`.',
    missions: ['M2', 'M3', 'M5', 'M6', 'M10', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#return-statement',
    aliases: ['return', 'return fuel, coins, charge'],
  },
  {
    id: 'for',
    term: 'for',
    title: 'Loop Keyword (`for`)',
    category: 'Loops',
    meaning:
      'Odin has only ONE loop keyword — `for` — instead of separate `while`, `do-while`, and `foreach` keywords. It handles counting loops, condition loops (`for !rl.WindowShouldClose()`), slice iteration (`for item in items`), and infinite loops (`for {}`).',
    validInputs:
      'Counting: `for i in 0 ..< n`. Condition (while-style): `for !done`. Slice loop: `for coin in coins`. Infinite: `for { ... break }`.',
    example: `// 1) Counting 0, 1, 2, 3, 4:
for i in 0 ..< 5 {
\tfmt.println(i)
}
// 2) While-style game loop:
for !rl.WindowShouldClose() {
\t// draw frame
}`,
    gotcha:
      'Odin does not have a `while` keyword — always write `for condition { ... }` instead. Watch out for `for {}` without a `break`, which loops forever!',
    missions: ['M3', 'M5', 'M6', 'M7', 'M10', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#for-statement',
    aliases: ['for', 'for {}'],
  },
  {
    id: 'range-half-open',
    term: '0..<n',
    title: 'Range Operators (`..<` vs `..=`)',
    category: 'Loops',
    meaning:
      'Builds a numeric range for `for` loops and `switch` cases. `a ..< b` is HALF-OPEN (starts at `a` and stops right BEFORE `b`), while `a ..= b` is INCLUSIVE (includes BOTH `a` and `b`).',
    validInputs:
      '`0 ..< 5` visits `0, 1, 2, 3, 4` (perfect for `0 ..< len(slice)`). `40 ..= 140` matches every number from `40` up through `140`.',
    example: `// Visit every valid index of a 5-item slice (0..4):
for i in 0 ..< len(speeds) {
\tprocess(speeds[i])
}
// Switch ranges:
switch speed {
case 0 ..< 40:   return 0 // 0 to 39
case 40 ..= 140: return 1 // 40 to 140
}`,
    gotcha:
      'Subtracting `1` from `len(speeds)` in `0 ..< len(speeds) - 1` skips the last element! Because `..<` already excludes the upper bound, write `0 ..< len(speeds)`.',
    missions: ['M3', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#range-based-for-loop',
    aliases: ['0..<n', '0 ..< n', '..<', '..=', '0 ..< 40', '40 ..= 140', '0 ..< len(speeds)'],
  },
  {
    id: 'switch',
    term: 'switch',
    title: 'Branch Matcher (`switch` / `case`)',
    category: 'Loops',
    meaning:
      'Picks one branch by matching a value against `case` labels, numeric ranges, or union variants. Unlike C, each `case` stops automatically at the end — it NEVER accidentally falls through into the next case.',
    validInputs:
      'Match values (`case 0:`), comma lists (`case 1, 2:`), ranges (`case 0 ..< 40:`), union types (`switch _ in s`), or default (`case:`).',
    example: `switch speed {
case 0 ..< 40:
\treturn 0
case 40 ..= 140:
\treturn 1
case:
\treturn 2
}`,
    gotcha:
      'An empty `case:` (with nothing after `case`) is Odin\'s default branch — there is no `default:` keyword.',
    missions: ['M3', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#switch-statement',
    aliases: ['switch', 'case', '#partial switch'],
  },
  {
    id: 'reverse-for',
    term: '#reverse for',
    title: 'Backwards Loop Directive (`#reverse for`)',
    category: 'Loops',
    meaning:
      'Runs a `for` loop from the last index down to index `0`. This is the cleanest, bug-free way to remove items from a dynamic array with `unordered_remove` while iterating over it.',
    validInputs:
      'Put `#reverse` directly before `for`: `#reverse for p, i in plats { ... }` or `#reverse for i in 0 ..< n { ... }`.',
    example: `#reverse for p, i in plats {
\tif hit_test(pt, p) {
\t\tunordered_remove(plats, i)
\t}
}`,
    gotcha:
      'In a forward loop, `unordered_remove(plats, i)` swaps the last element into slot `i`, and then `i += 1` skips checking that swapped element! `#reverse for` only swaps already-checked tail slots.',
    missions: ['M10'],
    docsUrl: 'https://odin-lang.org/docs/overview/#reverse-iteration',
    aliases: ['#reverse for', 'unordered_remove', '#reverse'],
  },
  {
    id: 'struct',
    term: 'struct',
    title: 'Custom Data Blueprint (`struct`)',
    category: 'Data',
    meaning:
      'Bundles related fields together into one neat custom type — like a `Cat` with `name`, `hp`, and `max_hp`, or a `Coin` with `kind`, `x`, and `collected`. Structs are plain contiguous memory with zero hidden overhead.',
    validInputs:
      'Define with `Name :: struct { field: Type, ... }`. Create a value with `Cat{name = "Catbot", hp = 1, max_hp = 3}`. Any omitted field starts zero-initialized.',
    example: `Cat :: struct {
\tname:   string,
\thp:     int,
\tmax_hp: int,
}

cat := Cat{name = "Catbot", hp = 1, max_hp = 3}`,
    gotcha:
      'Passing a `struct` directly to a procedure copies its values (like a photocopy). Pass `^Cat` (a pointer) whenever the procedure needs to modify the original struct.',
    missions: ['M4', 'M5', 'M6', 'M9', 'M10', 'M12', 'M18', 'M19', 'M24', 'M25'],
    docsUrl: 'https://odin-lang.org/docs/overview/#structs',
    aliases: ['struct'],
  },
  {
    id: 'enum',
    term: 'enum',
    title: 'Named Choice List (`enum`)',
    category: 'Data',
    meaning:
      'Defines a fixed list of named choices backed by small integers — like `Coin_Kind` having `.Copper`, `.Brass`, and `.Gold`, or `KeyboardKey` having `.SPACE`. Much safer and clearer than magic numbers like `0`, `1`, `2`.',
    validInputs:
      'Define with `Coin_Kind :: enum { Copper, Brass, Gold }`. Use a dot prefix `.Gold` whenever Odin already knows the enum type.',
    example: `Coin_Kind :: enum {
\tCopper,
\tBrass,
\tGold,
}

kind: Coin_Kind = .Gold`,
    gotcha:
      'Odin checks `switch` statements over enums for completeness — if you add a new variant later, the compiler reminds you everywhere you forgot to handle it.',
    missions: ['M5', 'M8', 'M12', 'M13'],
    docsUrl: 'https://odin-lang.org/docs/overview/#enumerations',
    aliases: ['enum', '.SPACE'],
  },
  {
    id: 'enum-array',
    term: '[Enum]T',
    title: 'Enumerated Lookup Array (`[Enum]T`)',
    category: 'Data',
    meaning:
      'A fixed-size lookup table indexed directly by every variant of an `enum`. Odin guarantees every enum choice has a slot, so `COIN_VALUE[coin.kind]` can never go out of bounds.',
    validInputs:
      '`TABLE := [My_Enum]Value_Type{ .First = 1, .Second = 5 }`. Look up with `TABLE[item.kind]`.',
    example: `COIN_VALUE := [Coin_Kind]int{
\t.Copper = 1,
\t.Brass  = 5,
\t.Gold   = 10,
}

score += COIN_VALUE[coin.kind]`,
    gotcha:
      'No manual integer cast is needed to index an enumerated array — pass the enum value directly inside `[...]`.',
    missions: ['M5', 'M14'],
    docsUrl: 'https://odin-lang.org/docs/overview/#enumerated-arrays',
    aliases: ['[Enum]T', '[Coin_Kind]int', 'COIN_VALUE[coin.kind]'],
  },
  {
    id: 'pointer',
    term: '^T',
    title: 'Pointer Type (`^T` — Live Brass Wire)',
    category: 'Memory',
    meaning:
      'A pointer `^Cat` does not hold a copy of a `Cat` — it holds the memory address where the REAL `Cat` lives on the bench. Changing `c.hp` through a `^Cat` pointer updates the original Catbot directly.',
    validInputs:
      'Put a caret `^` BEFORE the type: `c: ^Cat`, `y, vy: ^f32`, `w: ^Finale_World`. For untyped callback payloads like thread-pool `task.data`, Odin uses `rawptr` and casts it back with `(^My_Ctx)(task.data)`. For non-struct pointers like `vy: ^f32`, put `^` AFTER the name (`vy^ = -420.0`) to read or write the number at that address.',
    example: `// Struct pointer: Odin auto-dereferences c.hp for you!
heal :: proc(c: ^Cat) {
\tc.hp = c.max_hp
}
// Plain number pointer: use vy^ to write through the wire:
apply_jump :: proc(vy: ^f32) {
\tvy^ = -420.0
}`,
    gotcha:
      'Odin uses `^T` for pointer types (NOT C/Go `*T`), and `ptr^` to dereference! Never dereference a `nil` pointer — always check `if ptr != nil` if it might be empty.',
    missions: ['M4', 'M8', 'M10', 'M12', 'M13', 'M15', 'M16', 'M18', 'M20', 'M21'],
    docsUrl: 'https://odin-lang.org/docs/overview/#pointers',
    aliases: ['^T', '^Cat', 'c: ^Cat', '^f32', 'vy^', 'ptr^', 'c.hp', 'rawptr'],
  },
  {
    id: 'address-of',
    term: '&x',
    title: 'Address-Of Operator (`&x`)',
    category: 'Memory',
    meaning:
      'Takes the live memory address of a variable `x` so you can hand a pointer (`^T`) to a procedure. Think of `&cat` as clipping a brass wire onto the real Catbot instead of making a paper photocopy.',
    validInputs:
      'Put `&` before any addressable variable: `heal(&cat)`, `step_jump(&y, &vy, dt, true)`, `append(&crates, 12)`, `virtual.arena_init_growing(&arena)`.',
    example: `cat := Cat{name = "Catbot", hp = 1, max_hp = 3}
heal(&cat) // passes ^Cat pointing directly at cat`,
    gotcha:
      'You cannot take the address of a constant or temporary expression like `&123`. Store it in a variable first.',
    missions: ['M4', 'M6', 'M8', 'M10', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#pointers',
    aliases: ['&x', '&cat', 'heal(&cat)', '&arena'],
  },
  {
    id: 'slice',
    term: '[]T',
    title: 'Slice View (`[]T`)',
    category: 'Data',
    meaning:
      'A lightweight view over a row of items in memory, storing only two things: a pointer to the first item and the length (`len(items)`). Passing a slice does NOT copy all the items — it just hands over that tiny `{pointer, length}` window.',
    validInputs:
      'Parameter type `coins: []Coin`, `speeds: []int`. Create a slice from an array with `arr[:]` or allocate one with `make([]int, count, alloc)`.',
    example: `collect_coins :: proc(cat_x: f32, coins: []Coin) -> int {
\t// len(coins) gives the item count; coins[i] reads slot i
\treturn len(coins)
}`,
    gotcha:
      'Accessing `coins[i]` where `i < 0` or `i >= len(coins)` triggers a bounds-check trap in debug builds. Always loop with `0 ..< len(coins)`.',
    missions: ['M3', 'M5', 'M11', 'M23'],
    docsUrl: 'https://odin-lang.org/docs/overview/#slices',
    aliases: ['[]T', '[]Coin', '[]int', '[]byte'],
  },
  {
    id: 'for-ptr',
    term: 'for &item',
    title: 'In-Place Pointer Loop (`for &item in slice`)',
    category: 'Loops',
    meaning:
      'Loops through a slice or array giving you a live pointer (`^T`) to each real element instead of a read-only copy. Putting `&` before the loop variable lets you modify `coin.collected = true` right inside the original tray!',
    validInputs:
      '`for &coin in coins { coin.collected = true }` — Odin even lets you write `coin.collected` without manual dereferencing!',
    example: `for &coin in coins {
\tif !coin.collected && coin.x <= cat_x + 40 {
\t\tcoin.collected = true // mutates the real Coin in the slice!
\t}
}`,
    gotcha:
      'A plain `for coin in coins` gives you a read-only copy of each item. If you copy it into a local variable and change it, the real slice never changes!',
    missions: ['M5', 'M15'],
    docsUrl: 'https://odin-lang.org/docs/overview/#for-statement',
    aliases: ['for &item', 'for &coin in coins', 'for coin in coins'],
  },
  {
    id: 'dynamic-array',
    term: '[dynamic]T',
    title: 'Growable Array (`[dynamic]T`)',
    category: 'Data',
    meaning:
      'A resizable list that grows automatically when you call `append(&list, value)`. Because it allocates memory on the heap (or an allocator you choose), pair `make([dynamic]T, ...)` with `defer delete(list)` so zero bytes leak.',
    validInputs:
      '`crates := make([dynamic]int, 0, 8, alloc)` (type, initial len 0, starting capacity 8, allocator). Grow with `append(&crates, 12)`. Free with `delete(crates)`.',
    example: `crates := make([dynamic]int, 0, 8, alloc)
defer delete(crates)

append(&crates, 12)
append(&crates, 7)`,
    gotcha:
      'Forgetting `defer delete(crates)` leaves heap memory stranded after the procedure finishes — Odin\'s `Tracking_Allocator` catches that exact byte leak!',
    missions: ['M6', 'M10'],
    docsUrl: 'https://odin-lang.org/docs/overview/#dynamic-arrays',
    aliases: ['[dynamic]T', '[dynamic]int', '^[dynamic]Rect', 'make([dynamic]int, 0, 8, alloc)'],
  },
  {
    id: 'map',
    term: 'map[K]V',
    title: 'Hash Map Lookup Table (`map[K]V`)',
    category: 'Data',
    meaning:
      'Stores key-to-value pairs for instant lookup by name or ID — like mapping `"brass"` to weight `12`. Like dynamic arrays, maps allocate memory and must be paired with `defer delete(my_map)`.',
    validInputs:
      '`weights := make(map[string]int, 8, alloc)`, set with `weights["brass"] = 12`, read safely with a fallback via `weights["tin"] or_else 5`.',
    example: `weights := make(map[string]int, 8, alloc)
defer delete(weights)

weights["brass"] = 12
tin_weight := weights["tin"] or_else 5`,
    gotcha:
      'Reading a missing key with `weights["tin"]` returns `0` (zero value). Use `weights["tin"] or_else 5` when you want a custom default if the key is absent.',
    missions: ['M6'],
    docsUrl: 'https://odin-lang.org/docs/overview/#maps',
    aliases: ['map', 'map[K]V', 'map[string]int'],
  },
  {
    id: 'defer',
    term: 'defer',
    title: 'Lexical Cleanup Statement (`defer`)',
    category: 'Memory',
    meaning:
      'Schedules a cleanup statement (like `delete(crates)`, `rl.CloseWindow()`, or `virtual.arena_destroy(&arena)`) to run automatically when the enclosing `{ ... }` block finishes — even if an early `return` or `or_return` happens!',
    validInputs:
      'Put `defer` on the line right after acquiring a resource: `defer delete(crates)`, `defer rl.CloseWindow()`, `defer free_all(context.temp_allocator)`.',
    example: `crates := make([dynamic]int, 0, 8, alloc)
defer delete(crates) // runs automatically when this scope exits!

rl.InitWindow(960, 540, "Workshop")
defer rl.CloseWindow()`,
    gotcha:
      'Odin\'s `defer` is LEXICAL (runs at the end of the nearest `{ }` block), NOT function-scoped like Go! And multiple `defer` lines run in reverse (last-in, first-out) order.',
    missions: ['M6', 'M7', 'M11', 'M13', 'M17', 'M18', 'M19', 'M20', 'M21', 'M24'],
    docsUrl: 'https://odin-lang.org/docs/overview/#defer-statement',
    aliases: ['defer', 'defer delete(...)', 'defer delete(crates)', 'defer delete(weights)', 'defer rl.CloseWindow()'],
  },
  {
    id: 'or-return',
    term: 'or_return',
    title: 'Error Propagation (`or_return` & `or_else`)',
    category: 'Procedures',
    meaning:
      '`or_return` checks the error returned by a call: if it succeeded, it unwraps the value and keeps going; if it failed, it immediately returns that error to the caller (while still running all `defer` cleanups!). `or_else` supplies a fallback default instead of returning.',
    validInputs:
      '`bytes := json.marshal(report, {}, context.temp_allocator) or_return` (works when your procedure returns an error as its final return value). `val := m["key"] or_else 0`.',
    example: `archive :: proc(path: string) -> (ok: bool, err: Crate_Error) {
\tbytes := json.marshal(report, {}, context.temp_allocator) or_return
\tos.write_entire_file(path, bytes) or_return
\treturn true, nil
}`,
    gotcha:
      'Your enclosing procedure\'s last return value must be able to hold the error type (like `Crate_Error :: union #shared_nil { os.Error, json.Marshal_Error }`).',
    missions: ['M6', 'M17', 'M25'],
    docsUrl: 'https://odin-lang.org/docs/overview/#or_return-operator',
    aliases: ['or_return', 'or_else', 'union #shared_nil'],
  },
  {
    id: 'context',
    term: 'context',
    title: 'Implicit Per-Thread `context`',
    category: 'Memory',
    meaning:
      'Odin quietly passes a hidden `context` struct into every normal procedure call. It carries the active `context.allocator`, `context.temp_allocator`, and `context.logger` so you can swap memory strategies (like a leak tracker or arena) without rewriting every function signature.',
    validInputs:
      'Read `context.allocator` or `context.temp_allocator`, or temporarily override it inside a scope: `context.allocator = arena_alloc`.',
    example: `// Every Odin proc can see context.allocator and context.temp_allocator:
tiles := make([]int, 24, context.allocator)
scratch := make([]byte, 128, context.temp_allocator)`,
    gotcha:
      'Because `context` is passed by value down the call stack, changing `context.allocator` inside a procedure affects its callees without mutating the caller\'s context.',
    missions: ['M6', 'M11', 'M17'],
    docsUrl: 'https://odin-lang.org/docs/overview/#implicit-context-system',
    aliases: ['context', 'context.allocator'],
  },
  {
    id: 'temp-allocator',
    term: 'temp_allocator',
    title: 'Scratch Memory (`context.temp_allocator`)',
    category: 'Memory',
    meaning:
      'A built-in fast scratchpad allocator meant for short-lived throwaway data (like per-frame HUD text from `fmt.ctprintf`, temporary JSON bytes, or file paths). Instead of freeing each scratch allocation individually, clear the whole scratchpad at once with `free_all(context.temp_allocator)`.',
    validInputs:
      'Pass `context.temp_allocator` to `make(...)`, `json.marshal(...)`, or `os.read_entire_file(...)`, and flush once per frame/request with `defer free_all(context.temp_allocator)`.',
    example: `defer free_all(context.temp_allocator)
scratch := make([]byte, 128, context.temp_allocator)
label := fmt.ctprintf("SCORE: %d", score)`,
    gotcha:
      'Never store a pointer or slice allocated on `context.temp_allocator` past a `free_all(context.temp_allocator)` call — its memory will be reused on the next frame!',
    missions: ['M5', 'M6', 'M11', 'M26'],
    docsUrl: 'https://odin-lang.org/docs/overview/#implicit-context-system',
    aliases: ['temp_allocator', 'context.temp_allocator', 'free_all', 'defer free_all(context.temp_allocator)'],
  },
  {
    id: 'virtual-arena',
    term: 'virtual.Arena',
    title: 'Growing Arena Allocator (`virtual.Arena`)',
    category: 'Memory',
    meaning:
      'An arena grabs chunks of virtual memory and hands out allocations by simply bumping a pointer forward. Instead of tracking hundreds of individual `delete`/`free` calls, you release EVERYTHING allocated in that arena in one single `defer virtual.arena_destroy(&arena)` call.',
    validInputs:
      'Import `"core:mem/virtual"`, declare `arena: virtual.Arena`, call `virtual.arena_init_growing(&arena)`, defer `virtual.arena_destroy(&arena)`, and pass `virtual.arena_allocator(&arena)` to `make(...)`.',
    example: `arena: virtual.Arena
if err := virtual.arena_init_growing(&arena); err != nil {
\treturn 0
}
defer virtual.arena_destroy(&arena)

arena_alloc := virtual.arena_allocator(&arena)
tiles := make([]int, tile_count, arena_alloc)`,
    gotcha:
      'Always check the error from `virtual.arena_init_growing(&arena)` and pair it immediately with `defer virtual.arena_destroy(&arena)`.',
    missions: ['M11', 'M20', 'M24'],
    docsUrl: 'https://pkg.odin-lang.org/core/mem/virtual/',
    aliases: ['virtual.Arena', 'core:mem/virtual', 'defer virtual.arena_destroy(&arena)'],
  },
  {
    id: 'tracking-allocator',
    term: 'Tracking_Allocator',
    title: 'Built-In Leak Detector (`mem.Tracking_Allocator`)',
    category: 'Memory',
    meaning:
      'A standard-library wrapper around any allocator that records every allocation and free. When your program or test finishes, inspecting `track.allocation_map` and `track.bad_free_array` reveals the exact byte count and source line of any leak or double-free.',
    validInputs:
      'Initialize with `mem.tracking_allocator_init(&track, context.allocator)`, wrap with `context.allocator = mem.tracking_allocator(&track)`, and inspect on exit.',
    example: `track: mem.Tracking_Allocator
mem.tracking_allocator_init(&track, context.allocator)
defer mem.tracking_allocator_destroy(&track)
context.allocator = mem.tracking_allocator(&track)`,
    gotcha:
      'Catbot\'s M6 and M11 Vacuum Tubes wire TWO `Tracking_Allocator`s (one on `context.allocator` and one on `context.temp_allocator`) to report exact leaked bytes live!',
    missions: ['M6', 'M11', 'M17', 'M19', 'M24', 'M27'],
    docsUrl: 'https://pkg.odin-lang.org/core/mem/#Tracking_Allocator',
    aliases: ['Tracking_Allocator', 'mem.Tracking_Allocator'],
  },
  {
    id: 'union-no-nil',
    term: 'union #no_nil',
    title: 'Tagged Union Without `nil` (`union #no_nil`)',
    category: 'Data',
    meaning:
      'A type that holds exactly ONE of several listed variants at a time (for example, a game is in `Screen_Title`, `Screen_Playing`, OR `Screen_Victory`). Adding `#no_nil` guarantees it is ALWAYS one of those valid variants — never empty/`nil` — and forces `switch` to cover every variant.',
    validInputs:
      '`Game_Screen :: union #no_nil { Screen_Title, Screen_Playing, Screen_Victory }`. Inspect with `switch v in screen { case Screen_Title: ... }`.',
    example: `Game_Screen :: union #no_nil {
\tScreen_Title,
\tScreen_Playing,
\tScreen_Victory,
}

switch _ in s {
case Screen_Title:   return "TITLE"
case Screen_Playing: return "PLAYING"
case Screen_Victory: return "VICTORY"
}`,
    gotcha:
      'Without `#no_nil`, an Odin union starts as `nil` and requires handling the `nil` case. Add `#no_nil` for state machines that always have a valid first state.',
    missions: ['M12', 'M16', 'M25'],
    docsUrl: 'https://odin-lang.org/docs/overview/#unions',
    aliases: ['union #no_nil', 'Game_Screen :: union #no_nil', 'union'],
  },
  {
    id: 'distinct',
    term: 'distinct',
    title: 'Distinct Strong Type (`distinct`)',
    category: 'Types',
    meaning:
      'Creates a brand-new incompatible type with the same memory layout as an existing type. Even though both `Player_Id` and `Drone_Id` are `u32` underneath, `distinct` makes Odin reject accidentally passing a `Drone_Id` where a `Player_Id` is expected.',
    validInputs:
      '`Player_Id :: distinct u32`, `Drone_Id :: distinct u32`. Construct with `Player_Id(7)`.',
    example: `Player_Id :: distinct u32
Drone_Id  :: distinct u32

p := Player_Id(7)
// d: Drone_Id = p // Compile error! Cannot mix Player_Id and Drone_Id`,
    gotcha:
      'A plain alias (`My_Id :: u32`) does NOT stop mixing IDs. Always add `distinct` when you want compile-time safety against swapping IDs or units.',
    missions: ['M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#distinct-types',
    aliases: ['distinct'],
  },
  {
    id: 'bit-set',
    term: 'bit_set',
    title: 'Compact Flag Set (`bit_set`)',
    category: 'Data',
    meaning:
      'Packs a set of on/off enum flags into a single tiny integer bitmask (like 1 byte `u8`) with clean set syntax instead of cryptic C bit-shifting (`1 << 2`, `flags & ~MASK`).',
    validInputs:
      '`Status_Mask :: bit_set[Status_Flag; u8]`. Set flags with `{.Grounded, .Shielded}`. Test with `.Shielded in flags` or `.Turbo not_in flags`.',
    example: `Status_Flag :: enum u8 { Grounded, Shielded, Turbo }
Status_Mask :: bit_set[Status_Flag; u8]

flags: Status_Mask = {.Grounded, .Shielded}
if .Shielded in flags && .Turbo not_in flags {
\t// shielded and not boosting!
}`,
    gotcha:
      'Check membership with `in` and `not_in`, and combine sets with `+` (add flag) or `-` (remove flag) — zero bitwise shift bugs.',
    missions: ['M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#bit-sets',
    aliases: ['bit_set', 'not_in'],
  },
  {
    id: 'when-debug',
    term: 'when ODIN_DEBUG',
    title: 'Compile-Time Branch (`when ODIN_DEBUG`)',
    category: 'Basics',
    meaning:
      '`when` is like `if`, except Odin evaluates it at COMPILE TIME and completely removes the untaken branch from the final binary. `ODIN_DEBUG` is built-in `true` when compiled with `-debug` and `false` in release builds.',
    validInputs:
      '`when ODIN_DEBUG { ... } else { ... }`, or OS checks like `when ODIN_OS == .Darwin { ... }`.',
    example: `when ODIN_DEBUG {
\tdraw_debug_hitboxes(world)
}`,
    gotcha:
      '`when` requires a compile-time constant condition (like `ODIN_DEBUG` or `ODIN_OS`), never a runtime variable.',
    missions: ['M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#when-statement',
    aliases: ['when ODIN_DEBUG', 'when'],
  },
  {
    id: 'at-test',
    term: '@(test)',
    title: 'Built-In Test Attribute (`@(test)`)',
    category: 'Basics',
    meaning:
      'Marks a procedure as an automated unit test that runs whenever you execute `odin test <folder>`. Odin automatically runs every `@(test)` procedure with a `^testing.T` harness AND a built-in leak-tracking allocator!',
    validInputs:
      'Place `@(test)` right above `my_test :: proc(t: ^testing.T)` and import `"core:testing"`.',
    example: `import "core:testing"

@(test)
test_charge :: proc(t: ^testing.T) {
\t_, _, charge := compute_charge()
\ttesting.expect(t, charge >= 100.0, "charge should reach 100")
}`,
    gotcha:
      'Test procedures are stripped out of normal `odin build` executables automatically, so they add zero size to your game.',
    missions: ['M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#attributes',
    aliases: ['@(test)'],
  },
  {
    id: 'soa',
    term: '#soa',
    title: 'Structure of Arrays (`#soa`)',
    category: 'Data',
    meaning:
      'Flips an array of structs (`[64]Spark`) into parallel arrays of each field (`x[64]`, `y[64]`, `life[64]`) automatically in memory for CPU cache speed, while letting you keep writing ordinary `sparks[i].x` indexing!',
    validInputs:
      '`sparks: #soa[MAX_SPARKS]Spark` (fixed size) or `#soa[dynamic]Spark` (growable). Access `sparks[i]` just like a normal array.',
    example: `Spark :: struct { x, y, life: f32, active: bool }
sparks: #soa[64]Spark

sparks[0] = Spark{x = 12, y = 120, life = 0.5, active = true}`,
    gotcha:
      'You cannot take a single `&sparks[i]` pointer to an entire `Spark` struct inside `#soa` because its fields live in separate parallel arrays! Take `&sparks[i].x` or assign the whole `Spark{...}` value.',
    missions: ['M12', 'M15'],
    docsUrl: 'https://odin-lang.org/docs/overview/#soa-data-types',
    aliases: ['#soa', '#soa[MAX_SPARKS]Spark'],
  },
  {
    id: 'small-array',
    term: '[dynamic; N]T',
    title: 'Fixed-Capacity Dynamic Array (`[dynamic; N]T`)',
    category: 'Data',
    meaning:
      'A growable list with a hard maximum capacity `N` stored right inside your struct or stack — NO heap allocation and NO `delete(...)` needed! Ideal for small per-frame queues like particle bursts or hit lists.',
    validInputs:
      '`burst_queue: [dynamic; 16]Spark`. Append with `append(&burst_queue, spark)` up to capacity `16`, and reset with `clear(&burst_queue)`.',
    example: `burst_queue: [dynamic; 16]Spark
append(&burst_queue, Spark{x = 10, y = 20, life = 0.4, active = true})
// Zero heap allocation, zero delete needed!`,
    gotcha:
      'Because its buffer is fixed at `N` slots, check `len(q) < cap(q)` before appending if more than `N` items could arrive.',
    missions: ['M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#fixed-capacity-dynamic-arrays',
    aliases: ['[dynamic; N]T', '[dynamic; 16]Spark'],
  },
  {
    id: 'gen-handle',
    term: '{idx, gen}',
    title: 'Generational Slot Handle (`{idx, gen}`)',
    category: 'Data',
    meaning:
      'A safe entity reference made of two numbers: a slot index (`idx`) and a version counter (`gen`). Whenever a game entity despawns and its slot is reused by a new entity, the slot\'s `gen` increments — so any old handle holding the previous `gen` is cleanly rejected instead of hijacking the new entity!',
    validInputs:
      '`Entity_Handle :: struct { idx: u32, gen: u32 }`. Verify `h.idx < count && slot.alive && slot.gen == h.gen` before touching the entity.',
    example: `resolve_drone :: proc(w: ^Finale_World, h: Entity_Handle) -> (slot: u32, ok: bool) {
\tif h.idx >= w.drone_count {
\t\treturn 0, false
\t}
\tif !w.drones[h.idx].alive || w.drones[h.idx].gen != h.gen {
\t\treturn 0, false
\t}
\treturn h.idx, true
}`,
    gotcha:
      'Checking only `alive` causes the classic "ABA stale-handle hijack" bug: a new drone living in recycled slot 0 looks alive to an old handle unless you also verify `w.drones[h.idx].gen != h.gen`!',
    missions: ['M12', 'M15'],
    docsUrl: 'https://odin-lang.org/docs/overview/#structs',
    aliases: ['{idx, gen}', 'Entity_Handle', 'w.drones[h.idx].gen != h.gen'],
  },
  {
    id: 'raylib-procs',
    term: 'Raylib procs',
    title: 'Bundled Raylib Game Loop (`vendor:raylib`)',
    category: 'Raylib',
    meaning:
      'Odin ships with Raylib built right into `vendor:raylib` — zero CMake or package manager setup. Every Raylib game opens a window (`InitWindow`), pairs it with `defer rl.CloseWindow()`, and loops `for !rl.WindowShouldClose()` drawing each frame between `BeginDrawing()` and `EndDrawing()`.',
    validInputs:
      '`rl.InitWindow(960, 540, "Title")`, `defer rl.CloseWindow()`, `rl.BeginDrawing()`, `rl.ClearBackground(rl.Color{23, 18, 26, 255})`, `rl.EndDrawing()`, `rl.IsKeyPressed(.SPACE)`.',
    example: `import rl "vendor:raylib"

main :: proc() {
\trl.InitWindow(960, 540, "Catbot's Brass Workshop")
\tdefer rl.CloseWindow()

\tfor !rl.WindowShouldClose() {
\t\trl.BeginDrawing()
\t\trl.ClearBackground(rl.Color{23, 18, 26, 255})
\t\trl.EndDrawing()
\t}
}`,
    gotcha:
      'Always put `defer rl.CloseWindow()` right after `rl.InitWindow(...)`, and always clamp `dt := min(raw_dt, 0.05)` so dragging the window never explodes physics!',
    missions: ['M7', 'M8', 'M9', 'M10'],
    docsUrl: 'https://pkg.odin-lang.org/vendor/raylib/',
    aliases: [
      'Raylib procs',
      'rl.InitWindow',
      'rl.CloseWindow',
      'rl.BeginDrawing()',
      'BeginDrawing()',
      'EndDrawing()',
      'ClearBackground(...)',
      'for !rl.WindowShouldClose()',
      'rl.IsKeyPressed(.SPACE)',
    ],
  },
  {
    id: 'draw-texture-pro',
    term: 'DrawTexturePro',
    title: 'Sprite Sheet Slicing (`rl.DrawTexturePro`)',
    category: 'Raylib',
    meaning:
      'Cuts one frame (`srcrec`) out of a sprite sheet texture and draws it onto the screen at `dstrec`, anchored around `origin` with rotation and color tint. Making `srcrec.width` negative mirrors the sprite horizontally without needing a second flipped image!',
    validInputs:
      '`src := rl.Rectangle{x, y, 32 * flip, 32}` (flip is `-1` or `1`), `dst := rl.Rectangle{pos.x, pos.y, 48, 48}` (keep positive!), `origin := rl.Vector2{24, 48}` (feet pivot), `rl.WHITE` (original colors).',
    example: `flip: f32 = facing_left ? -1 : 1
src := rl.Rectangle{f32(frame * 32), f32(row * 32), 32 * flip, 32}
dst := rl.Rectangle{pos.x, pos.y, 48, 48}
origin := rl.Vector2{24, 48}
rl.DrawTexturePro(sheet, src, dst, origin, 0, rl.WHITE)`,
    gotcha:
      'Flip ONLY `srcrec.width` — keep `dstrec.width` positive so the sprite stays inside its screen box instead of drawing backwards off its anchor!',
    missions: ['M9'],
    docsUrl: 'https://pkg.odin-lang.org/vendor/raylib/#DrawTexturePro',
    aliases: ['DrawTexturePro', 'srcrec', 'srcrec.width', 'dstrec', 'origin', 'rl.WHITE'],
  },
  {
    id: 'camera2d',
    term: 'Camera2D',
    title: '2D World Camera (`rl.Camera2D`)',
    category: 'Raylib',
    meaning:
      'Maps your game world onto the screen with pan (`target`), screen anchor (`offset`), tilt (`rotation`), and magnification (`zoom`). Pair it with `rl.GetScreenToWorld2D(mouse_screen, cam)` so mouse clicks always land on the exact world brick under the cursor.',
    validInputs:
      '`rl.Camera2D{ offset = {480, 270}, target = {480, 270}, zoom = 1.0 }`. Always set `zoom` > `0` (`1.0` = 100%, `2.0` = 2x zoom).',
    example: `cam := rl.Camera2D{
\toffset = {480, 270},
\ttarget = {480, 270},
\tzoom   = 1.0,
}
world_pt := rl.GetScreenToWorld2D(mouse_screen, cam)`,
    gotcha:
      'Because Odin zero-initializes structs, leaving `zoom` unset gives `zoom = 0.0` (an invisible camera!). Always set `zoom = 1.0`.',
    missions: ['M10'],
    docsUrl: 'https://pkg.odin-lang.org/vendor/raylib/#Camera2D',
    aliases: ['Camera2D', 'GetScreenToWorld2D', 'zoom = 1.0'],
  },
  {
    id: 'fmt-ctprintf',
    term: 'fmt.ctprintf',
    title: 'Temp C-String Formatter (`fmt.ctprintf`)',
    category: 'Raylib',
    meaning:
      'Formats text with placeholders like `%d` (whole number) or `%s` (text) into a Raylib-ready `cstring` allocated on `context.temp_allocator`. You get instant dynamic HUD labels with zero manual `free` calls per frame.',
    validInputs:
      '`fmt.ctprintf("SCORE: %d", score)` returns a `cstring` ready for `rl.DrawText`. Remember to call `free_all(context.temp_allocator)` once per frame in real games.',
    example: `label := fmt.ctprintf("SCORE: %d", score)
rl.DrawText(label, 24, 24, 20, rl.WHITE)`,
    gotcha:
      'The `c` stands for `cstring` and the `t` stands for `temp_allocator`. For regular Odin strings use `fmt.tprintf` (temp) or `fmt.aprintf` (heap, must delete).',
    missions: ['M5', 'M7'],
    docsUrl: 'https://pkg.odin-lang.org/core/fmt/#ctprintf',
    aliases: ['fmt.ctprintf'],
  },
  // ==================== ACT III · TOWER DEFENSE & TESTING ====================
  {
    id: 'flow_field',
    term: 'build_flow_field',
    title: 'Reverse BFS Flow-Field Grid',
    category: 'Raylib',
    meaning:
      'Instead of running a separate A* pathfinder for every single enemy, a flow field runs ONE reverse breadth-first search starting at the exit tile. Every walkable tile stores its exact step distance to the exit, so 100 creeps just step onto whichever neighbor has a smaller number.',
    validInputs:
      'Fixed 2D grid `[ROWS][COLS]Tile` plus a stack-allocated ring queue `queue: [ROWS * COLS]Coord` (zero heap allocations).',
    example: `build_flow_field :: proc(grid: ^[ROWS][COLS]Tile, exit: Coord) -> [ROWS][COLS]int {
\tdist: [ROWS][COLS]int
\t// Initialize unreachable tiles to -1, set dist[exit.y][exit.x] = 0, then BFS 4 cardinal neighbors
\treturn dist
}`,
    gotcha:
      'Always test speculative tower placement with `grid[p.y][p.x] = .Wall; defer grid[p.y][p.x] = .Empty` and reject placement if `dist[spawn.y][spawn.x] < 0`!',
    missions: ['M13'],
    docsUrl: 'https://odin-lang.org/docs/overview/#fixed-arrays',
    aliases: ['flow_field', 'build_flow_field', 'can_place_tower', 'BFS'],
  },
  {
    id: 'aseprite_tags',
    term: 'frameTags',
    title: 'Aseprite JSON Sprite Sheet Tags (`frameTags`)',
    category: 'Raylib',
    meaning:
      'Aseprite exports a sprite sheet PNG alongside a `.json` file listing every frame rectangle (`x, y, w, h`), per-frame `duration` in milliseconds, and named animations under `meta.frameTags` (`idle`, `walk`, `fire`) with `forward` or `pingpong` playback directions.',
    validInputs:
      'Embed assets directly into your binary with `#load("assets/clockwork_creep.json")` and parse into typed structs using `core:encoding/json`.',
    example: `Aseprite_Frame_Tag :: struct {
\tname:      string \`json:"name"\`,
\tfrom, to:  int    \`json:"from"\`,
\tdirection: string \`json:"direction"\`,
}`,
    gotcha:
      'A `pingpong` tag of frames `2..5` plays `2, 3, 4, 5, 4, 3` (avoiding repeating the turnaround endpoints twice!).',
    missions: ['M14'],
    docsUrl: 'https://pkg.odin-lang.org/core/encoding/json/',
    aliases: ['aseprite_tags', 'frameTags', 'Aseprite_Sheet', 'advance_aseprite_tag'],
  },
  {
    id: 'texture_filter_point',
    term: 'SetTextureFilter(.POINT)',
    title: 'Crisp Pixel-Art Filtering (`SetTextureFilter(.POINT)`)',
    category: 'Raylib',
    meaning:
      'Tells the GPU to use nearest-neighbor sampling (`.POINT`) instead of blurry bilinear interpolation when scaling pixel-art textures. Every 32x32 pixel stays razor-sharp at 2x, 3x, or 4x zoom.',
    validInputs:
      'Call `rl.SetTextureFilter(tex, .POINT)` once right after `rl.LoadTextureFromImage(img)`.',
    example: `img := rl.LoadImageFromMemory(".png", raw_data(png), c.int(len(png)))
defer rl.UnloadImage(img)
tex := rl.LoadTextureFromImage(img)
rl.SetTextureFilter(tex, .POINT)`,
    gotcha:
      'Also leave a 1px transparent gutter around sprite tiles in your atlas so floating-point camera coordinates never bleed pixels from neighboring frames.',
    missions: ['M14', 'M16'],
    docsUrl: 'https://pkg.odin-lang.org/vendor/raylib/#SetTextureFilter',
    aliases: ['texture_filter_point', 'SetTextureFilter', '.POINT', 'rl.SetTextureFilter(tex, .POINT)'],
  },
  {
    id: 'fault_injection',
    term: 'Failing_Allocator',
    title: 'Allocator OOM Fault Injection (`Failing_Allocator`)',
    category: 'Memory',
    meaning:
      'Because Odin passes `context.allocator` everywhere implicitly, you can swap in a tiny custom `Failing_Allocator` inside a `@(test)` that returns `.Out_Of_Memory` after N allocations. This deterministically proves your error cleanup paths never crash or leak!',
    validInputs:
      'Swap `prev := context.allocator; context.allocator = mem.Allocator{failing_alloc_proc, &fa}; defer context.allocator = prev`.',
    example: `fa := Failing_Allocator{fail_after = 1, backing = context.allocator}
prev := context.allocator
context.allocator = mem.Allocator{failing_alloc_proc, &fa}
defer context.allocator = prev`,
    gotcha:
      'Pair every `make(...)` with `or_return` AND `defer delete(...)` so an OOM on the second allocation automatically frees the first.',
    missions: ['M17'],
    docsUrl: 'https://pkg.odin-lang.org/core/mem/',
    aliases: ['fault_injection', 'Failing_Allocator', '.Out_Of_Memory'],
  },
  {
    id: 'sanitize_address',
    term: '-sanitize:address',
    title: 'AddressSanitizer (`-sanitize:address`)',
    category: 'Memory',
    meaning:
      'Compiler flag that instruments memory reads, writes, stack frames, and heap allocations to immediately catch use-after-free, buffer overflows, and out-of-bounds memory corruption during tests.',
    validInputs:
      'Run `odin test <pkg> -debug -sanitize:address` alongside Odin’s built-in `Tracking_Allocator` leak checker.',
    example: `// Terminal command:
// odin test tower-defense-starter -debug -sanitize:address
// odin test rest-api-starter -debug -sanitize:address`,
    gotcha:
      'ASan catches memory safety bugs at runtime, while `Tracking_Allocator` catches unfreed allocations — run both before shipping!',
    missions: ['M17', 'M22', 'M27'],
    docsUrl: 'https://odin-lang.org/docs/overview/',
    aliases: ['sanitize_address', '-sanitize:address', 'ASan'],
  },
  // ==================== ACT IV · CONCURRENCY ====================
  {
    id: 'sync_guard',
    term: 'sync.guard',
    title: 'Scoped Mutex Guard (`sync.guard`)',
    category: 'Concurrency',
    meaning:
      'Locks a `sync.Mutex` and uses Odin’s `@(deferred_in=mutex_unlock)` attribute to automatically unlock it the instant the surrounding `{}` scope exits — even on early `return` or `break`!',
    validInputs:
      'Use `if sync.guard(&s.mu) { ... }` or `{ sync.guard(&s.mu); ... }` around every shared read/write.',
    example: `if sync.guard(&s.mu) {
\ts.count += 1
} // Automatically unlocked here!`,
    gotcha:
      'Do NOT lock the same `sync.Mutex` twice on the same thread (mutexes are not recursive) — that deadlocks immediately.',
    missions: ['M18', 'M22', 'M26'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/#guard',
    aliases: ['sync_guard', 'sync.guard', 'sync.Mutex', 'sync.guard(&s.mu)', 'sync.guard(&b.mu)'],
  },
  {
    id: 'sync_chan',
    term: 'core:sync/chan',
    title: 'Typed Channels (`core:sync/chan`)',
    category: 'Concurrency',
    meaning:
      'Thread-safe typed conduit for passing values between producer and consumer threads without manual mutexes. Split a channel into directional `chan.as_send(ch)` and `chan.as_recv(ch)` handles for compile-time safety.',
    validInputs:
      'Buffered: `chan.create(chan.Chan(Job), 16, alloc)`. Unbuffered: `chan.create(chan.Chan(Job), alloc)`. Drain with `for item in chan.recv(rx)`.',
    example: `ch, _ := chan.create(chan.Chan(int), 8, context.allocator)
defer chan.destroy(ch) // Pass ch BY VALUE!
tx := chan.as_send(ch)
chan.send(tx, 42)
chan.close(ch)         // Pass ch BY VALUE!`,
    gotcha:
      'Always pass `ch` by value to `chan.close(ch)` and `chan.destroy(ch)` — NEVER `&ch`! `Chan` already embeds `using impl: ^Raw_Chan`.',
    missions: ['M19', 'M20', 'M22'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/chan/',
    aliases: ['sync_chan', 'core:sync/chan', 'chan.create', 'chan.close', 'chan.destroy', 'chan.as_send', 'chan.as_recv', 'chan.try_send'],
  },
  {
    id: 'thread_pool',
    term: 'thread.Pool',
    title: 'Worker Thread Pool (`core:thread` Pool)',
    category: 'Concurrency',
    meaning:
      'Spawns a fixed team of reusable OS worker threads once, then fans out hundreds of tasks across them via `thread.pool_add_task` without paying thread-creation overhead per job.',
    validInputs:
      'Lifecycle: `pool_init(&pool, alloc, n)` -> `defer pool_destroy(&pool)` -> `pool_start(&pool)` -> `pool_add_task(...)` -> `pool_finish(&pool)`.',
    example: `if worker_count <= 0 { return 0, false }
pool: thread.Pool
thread.pool_init(&pool, context.allocator, worker_count)
defer thread.pool_destroy(&pool)
thread.pool_start(&pool)
thread.pool_finish(&pool)`,
    gotcha:
      '`thread.pool_init` internally clamps `max(thread_count, 1)`, so explicitly validate `worker_count <= 0` first! Also give each worker its own `virtual.Arena` with `defer virtual.arena_destroy` for lock-free scratch memory.',
    missions: ['M20'],
    docsUrl: 'https://pkg.odin-lang.org/core/thread/#Pool',
    aliases: ['thread_pool', 'thread.Pool', 'thread.pool_init', 'thread.pool_add_task', 'thread.pool_finish'],
  },
  {
    id: 'wait_group',
    term: 'sync.Wait_Group',
    title: 'Wait Group & Timeout (`sync.Wait_Group`)',
    category: 'Concurrency',
    meaning:
      'Tracks how many concurrent jobs are still running. Add work before launching (`wait_group_add(&wg, n)`), signal completion inside each worker (`defer sync.wait_group_done(&wg)`), and wait cleanly for zero remaining.',
    validInputs:
      '`sync.wait_group_wait(&wg)` blocks until zero; `sync.wait_group_wait_with_timeout(&wg, 150 * time.Millisecond)` returns `false` if workers stall or deadlock.',
    example: `wg: sync.Wait_Group
sync.wait_group_add(&wg, 2)
// Inside each thread: defer sync.wait_group_done(&wg)
finished := sync.wait_group_wait_with_timeout(&wg, 150 * time.Millisecond)`,
    gotcha:
      'Always call `wait_group_add` BEFORE starting the worker thread so the waiter never races past 0 early.',
    missions: ['M20', 'M22'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/#Wait_Group',
    aliases: ['wait_group', 'sync.Wait_Group', 'wait_group_wait_with_timeout'],
  },
  {
    id: 'atomic_cas',
    term: 'atomic_compare_exchange_strong',
    title: 'Lock-Free Compare-And-Swap (`atomic_compare_exchange_strong`)',
    category: 'Concurrency',
    meaning:
      'Atomically checks whether a memory address still holds `expected`, and ONLY if so swaps in `desired` as one indivisible CPU instruction. Wrapping CAS in a retry loop builds lock-free operations like `atomic_max` without a mutex.',
    validInputs:
      '`old, swapped := sync.atomic_compare_exchange_strong(target, cur, candidate)` plus `sync.atomic_load`, `sync.atomic_store`, and `sync.atomic_add`.',
    example: `for {
\tcur := sync.atomic_load(target)
\tif candidate <= cur { return false }
\t_, swapped := sync.atomic_compare_exchange_strong(target, cur, candidate)
\tif swapped { return true }
}`,
    gotcha:
      '`sync.atomic_add(&x, 1)` returns the PREVIOUS value before incrementing (fetch-add), not the new value!',
    missions: ['M21', 'M27'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/#atomic_compare_exchange_strong',
    aliases: ['atomic_cas', 'atomic_compare_exchange_strong', 'sync.atomic_load', 'sync.atomic_store', 'sync.atomic_add'],
  },
  {
    id: 'lock_ordering',
    term: 'sync.mutex_lock',
    title: 'Canonical Lock Ordering (AB/BA Deadlock Prevention)',
    category: 'Concurrency',
    meaning:
      'If Thread 1 locks Vault A then B while Thread 2 locks Vault B then A, both threads freeze forever waiting on each other. Sorting locks by a canonical ID (`first, second := a, b; if a.id > b.id { first, second = b, a }`) mathematically makes circular deadlocks impossible.',
    validInputs:
      'Always check `if from == to { return }` first, then lock the lower `id` mutex before the higher `id` mutex.',
    example: `if from == to { return }
first, second := from, to
if first.id > second.id { first, second = second, first }
sync.mutex_lock(&first.mu);  defer sync.mutex_unlock(&first.mu)
sync.mutex_lock(&second.mu); defer sync.mutex_unlock(&second.mu)`,
    gotcha:
      'Forgetting `if from == to` lets a self-transfer try to lock the exact same mutex twice and deadlock on a single thread!',
    missions: ['M22'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/',
    aliases: ['lock_ordering', 'AB/BA', 'deadlock'],
  },
  {
    id: 'backpressure',
    term: 'chan.try_send',
    title: 'Bounded-Queue Backpressure (`chan.try_send` -> 503)',
    category: 'Concurrency',
    meaning:
      'Production servers cap their in-flight work queue instead of accepting unbounded memory growth. When the bounded channel is full, `chan.try_send` returns `false` immediately so the server can shed excess traffic with `503 Service Unavailable`.',
    validInputs:
      'Use non-blocking `ok := chan.try_send(tx, job)` at ingress handlers; return HTTP `503` when `!ok`.',
    example: `if !chan.try_send(tx, job) {
\trejected_503 += 1
\treturn 503
}`,
    gotcha:
      'Calling blocking `chan.send` on a full queue stalls the accept thread and cascades latency across healthy clients.',
    missions: ['M22'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/chan/#try_send',
    aliases: ['backpressure', '503', 'try_send'],
  },
  // ==================== ACT V · PRODUCTION REST API ====================
  {
    id: 'http_smuggling',
    term: 'Content-Length',
    title: 'HTTP/1.1 Request Smuggling Defense',
    category: 'REST API',
    meaning:
      'Attackers send ambiguous framing headers — such as both `Transfer-Encoding` and `Content-Length`, or two conflicting `Content-Length` headers — so a reverse proxy and backend disagree on where one request ends and the next begins. Strict servers reject both with `400 Bad Request`.',
    validInputs:
      'Enforce header cap (`16 KiB` -> `431`), body cap (`64 KiB` -> `413`), zero `Transfer-Encoding` (`400`), and at most one valid numeric `Content-Length` (`400`).',
    example: `if strings.equal_fold(name, "transfer-encoding") { return 400, 0 }
if strings.equal_fold(name, "content-length") {
\tif seen_cl { return 400, 0 }
\tseen_cl = true
}`,
    gotcha:
      'Always compare HTTP header names case-insensitively (`strings.equal_fold`), because `Transfer-Encoding` and `transfer-encoding` are identical in RFC 9112.',
    missions: ['M23'],
    docsUrl: 'https://pkg.odin-lang.org/core/net/',
    aliases: ['http_smuggling', 'Transfer-Encoding', 'Content-Length', '431', '413'],
  },
  {
    id: 'hmac_sha256',
    term: 'hmac.sum',
    title: 'HMAC-SHA256 Signing (`core:crypto/hmac`)',
    category: 'REST API',
    meaning:
      'Creates a 32-byte cryptographic authentication tag proving a request body was signed by someone holding your shared secret key and was not tampered with in transit.',
    validInputs:
      'Exact Odin argument order: `hmac.sum(.SHA256, dst[:], msg_bytes, key_bytes)` — `msg` comes BEFORE `key`!',
    example: `mac: [32]byte
hmac.sum(.SHA256, mac[:], body_bytes, secret_bytes)
sig_hex := string(hex.encode(mac[:], context.temp_allocator))`,
    gotcha:
      'Swapping `msg` and `key` compiles cleanly (both are `[]byte`) yet silently rejects every valid client signature! Always write `(algorithm, dst, msg, key)`.',
    missions: ['M26'],
    docsUrl: 'https://pkg.odin-lang.org/core/crypto/hmac/',
    aliases: ['hmac_sha256', 'hmac.sum', 'core:crypto/hmac'],
  },
  {
    id: 'constant_time',
    term: 'compare_constant_time',
    title: 'Constant-Time MAC Comparison (`crypto.compare_constant_time`)',
    category: 'REST API',
    meaning:
      'Ordinary `==` stops at the first mismatching byte, leaking timing side-channels that let attackers guess an HMAC byte-by-byte. `crypto.compare_constant_time(a, b)` checks every byte in uniform time.',
    validInputs:
      'Returns `int`: `1` if equal, `0` if different — always compare `== 1`!',
    example: `raw_sig, dec_err := hex.decode(transmute([]byte)sig_hex, context.temp_allocator)
valid := dec_err == nil && len(raw_sig) == len(mac) && crypto.compare_constant_time(mac[:], raw_sig) == 1`,
    gotcha:
      '`crypto.compare_constant_time` returns an `int` (`1` or `0`), NOT a `bool` — write `== 1` explicitly.',
    missions: ['M26'],
    docsUrl: 'https://pkg.odin-lang.org/core/crypto/#compare_constant_time',
    aliases: ['constant_time', 'compare_constant_time', 'crypto.compare_constant_time'],
  },
  {
    id: 'token_bucket',
    term: 'Token_Bucket',
    title: 'Mutex Token-Bucket Rate Limiter (`429 Retry-After`)',
    category: 'REST API',
    meaning:
      'Gives each client a bucket holding up to `capacity` tokens that refills steadily over time. Each request spends 1 token; when empty, the server immediately responds `429 Too Many Requests` with a `Retry-After` header.',
    validInputs:
      'Protect refills and deductions with `sync.guard(&bucket.mu)` so concurrent requests cannot race past the burst limit.',
    example: `if sync.guard(&b.mu) {
\trefill_tokens(b, now_ns)
\tif b.tokens < 1.0 { return false, 1 }
\tb.tokens -= 1.0
\treturn true, 0
}`,
    gotcha:
      'Always clamp `b.tokens = min(b.capacity, b.tokens + elapsed * refill_rate)` so idle clients cannot stockpile infinite burst credit.',
    missions: ['M26'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/',
    aliases: ['token_bucket', 'Token_Bucket', '429', 'Retry-After'],
  },
  {
    id: 'graceful_drain',
    term: '/readyz -> 503',
    title: 'Graceful SIGTERM Drain (`/healthz` vs `/readyz`)',
    category: 'REST API',
    meaning:
      'When deploying or stopping a production API, flip an atomic `draining` flag on `SIGTERM`: `/readyz` immediately starts returning `503` so load balancers stop sending new traffic while in-flight requests finish cleanly with zero dropped connections or leaked memory.',
    validInputs:
      '`/healthz` checks process liveness (`200`), while `/readyz` returns `503` whenever `sync.atomic_load(&ops.draining)` is true.',
    example: `if path == "/readyz" {
\tif sync.atomic_load(&ops.draining) { return 503, "draining" }
\treturn 200, "ready"
}`,
    gotcha:
      'Leaving `/readyz` at `200` during shutdown causes load balancers to route live traffic into a closing socket (`502 Bad Gateway`).',
    missions: ['M21', 'M27'],
    docsUrl: 'https://pkg.odin-lang.org/core/sync/',
    aliases: ['graceful_drain', '/readyz', '/healthz', 'SIGTERM', 'draining'],
  },
  {
    id: 'ephemeral_port',
    term: 'net.listen_tcp(:0)',
    title: 'Ephemeral `:0` Loopback Integration Testing',
    category: 'REST API',
    meaning:
      'Binding `net.listen_tcp({net.IP4_Loopback, 0})` asks the OS for any guaranteed-free local port, then `net.bound_endpoint(sock)` reads back the exact assigned port. Parallel CI tests never collide on hardcoded ports like `:8080`!',
    validInputs:
      'Start a real listener on `127.0.0.1:0`, dial it from `@(test)`, assert real HTTP responses, close cleanly, and verify `0` leaks.',
    example: `sock, err := net.listen_tcp({net.IP4_Loopback, 0})
ep, _ := net.bound_endpoint(sock)
// Dial 127.0.0.1:ep.port for real end-to-end HTTP testing!`,
    gotcha:
      'Always bind `net.IP4_Loopback` (`127.0.0.1`) rather than `0.0.0.0` in tests so macOS firewall prompts never interrupt local test runs.',
    missions: ['M27'],
    docsUrl: 'https://pkg.odin-lang.org/core/net/',
    aliases: ['ephemeral_port', 'bound_endpoint', 'listen_tcp', ':0'],
  },
];

// Curated 5-7 key clickable brass term pills per mission in Kenji's Workshop Card
export const MISSION_TERMS = {
  'm1-wake': ['package', 'import', 'const-bind', 'proc', 'string'],
  'm2-cubbies': ['int', 'f32', 'cast-f32', 'var-infer', 'proc', 'arrow-return', 'const-bind', 'zero-init'],
  'm3-conveyor': ['for', 'range-half-open', 'switch', 'slice', 'arrow-return', 'int'],
  'm4-wire': ['struct', 'pointer', 'address-of', 'proc', 'var-infer'],
  'm5-slices': ['slice', 'for-ptr', 'struct', 'enum', 'enum-array', 'cstring', 'fmt-ctprintf'],
  'm6-tubes': ['dynamic-array', 'map', 'defer', 'or-return', 'temp-allocator', 'tracking-allocator'],
  'm7-window': ['raylib-procs', 'import', 'defer', 'for', 'cstring'],
  'm8-physics': ['f32', 'const-bind', 'pointer', 'enum', 'bool', 'raylib-procs'],
  'm9-sprites': ['draw-texture-pro', 'cast-f32', 'f32', 'bool', 'struct'],
  'm10-camera': ['camera2d', 'reverse-for', 'dynamic-array', 'pointer', 'struct'],
  'm11-arena': ['virtual-arena', 'context', 'temp-allocator', 'tracking-allocator', 'defer', 'slice'],
  'm12-finale': ['union-no-nil', 'distinct', 'bit-set', 'soa', 'gen-handle', 'small-array', 'when-debug'],
  // Act III
  'm13-pathfinding': ['flow_field', 'defer', 'pointer', 'for', 'enum'],
  'm14-aseprite-towers': ['aseprite_tags', 'texture_filter_point', 'enum-array', 'switch', 'raylib-procs'],
  'm15-projectiles-handles': ['gen-handle', 'soa', 'pointer', 'for-ptr', 'f32'],
  'm16-economy-upgrades': ['camera2d', 'union-no-nil', 'pointer', 'switch', 'f32'],
  'm17-game-testing': ['fault_injection', 'sanitize_address', 'tracking-allocator', 'context', 'or-return', 'defer'],
  // Act IV
  'm18-threads-mutex': ['sync_guard', 'pointer', 'defer', 'struct', 'proc'],
  'm19-channels': ['sync_chan', 'defer', 'for', 'struct', 'tracking-allocator'],
  'm20-worker-pool': ['thread_pool', 'wait_group', 'virtual-arena', 'sync_chan', 'defer'],
  'm21-atomics-shutdown': ['atomic_cas', 'graceful_drain', 'pointer', 'for', 'defer'],
  'm22-deadlock-backpressure': ['lock_ordering', 'backpressure', 'wait_group', 'sync_chan', 'sanitize_address'],
  // Act V
  'm23-http-framing': ['http_smuggling', 'slice', 'string', 'for', 'int'],
  'm24-router-arena': ['virtual-arena', 'defer', 'string', 'struct', 'tracking-allocator'],
  'm25-json-contracts': ['or-return', 'union-no-nil', 'struct', 'string', 'int'],
  'm26-auth-ratelimit': ['hmac_sha256', 'constant_time', 'transmute', 'token_bucket', 'sync_guard', 'temp-allocator'],
  'm27-prod-ops': ['graceful_drain', 'ephemeral_port', 'atomic_cas', 'sanitize_address', 'tracking-allocator'],
};

const TERM_BY_ID = new Map(GLOSSARY_TERMS.map((t) => [t.id, t]));

export function getTermById(id) {
  return TERM_BY_ID.get(id) || null;
}

export function getMissionTerms(missionId) {
  const ids = MISSION_TERMS[missionId] || [];
  return ids.map((id) => TERM_BY_ID.get(id)).filter(Boolean);
}

// Match an inline `<code>` snippet inside Kenji's explanations to its best glossary entry
export function resolveInlineTermId(rawCode) {
  const txt = String(rawCode || '').trim();
  if (!txt) return null;

  // 1. Exact term or alias match (case-sensitive first, then lower)
  for (const entry of GLOSSARY_TERMS) {
    if (entry.term === txt || (entry.aliases && entry.aliases.includes(txt))) {
      return entry.id;
    }
  }
  const lower = txt.toLowerCase();
  for (const entry of GLOSSARY_TERMS) {
    if (entry.term.toLowerCase() === lower) return entry.id;
    if (entry.aliases && entry.aliases.some((a) => a.toLowerCase() === lower)) return entry.id;
  }

  // 2. Targeted pattern matches for real code fragments in explanations
  if (txt.includes('transmute')) return 'transmute';
  if ((txt.startsWith('`') && txt.endsWith('`')) || lower.includes('backtick')) return 'string';
  if (txt.includes('flow_field') || txt.includes('build_flow_field')) return 'flow_field';
  if (txt.includes('frameTags') || txt.includes('Aseprite_Sheet') || txt.includes('aseprite')) return 'aseprite_tags';
  if (txt.includes('SetTextureFilter') || txt === '.POINT') return 'texture_filter_point';
  if (txt.includes('Failing_Allocator') || txt.includes('Out_Of_Memory')) return 'fault_injection';
  if (txt.includes('sanitize:address')) return 'sanitize_address';
  if (txt.includes('sync.guard') || txt.includes('sync.Mutex')) return 'sync_guard';
  if (txt.includes('chan.') || txt.includes('sync/chan')) return 'sync_chan';
  if (txt.includes('thread.Pool') || txt.includes('pool_init') || txt.includes('pool_add_task') || txt.includes('pool_finish') || txt.includes('pool_destroy')) return 'thread_pool';
  if (txt.includes('wait_group') || txt.includes('Wait_Group')) return 'wait_group';
  if (txt.includes('atomic_compare_exchange') || txt.includes('atomic_load') || txt.includes('atomic_add') || txt.includes('atomic_store')) return 'atomic_cas';
  if (txt.includes('Transfer-Encoding') || txt.includes('transfer-encoding') || txt.includes('Content-Length') || txt.includes('content-length')) return 'http_smuggling';
  if (txt.includes('hmac.sum') || txt.includes('crypto/hmac')) return 'hmac_sha256';
  if (txt.includes('compare_constant_time')) return 'constant_time';
  if (txt.includes('Token_Bucket') || txt.includes('Retry-After')) return 'token_bucket';
  if (txt.includes('/readyz') || txt.includes('/healthz') || txt.includes('draining') || txt.includes('SIGTERM')) return 'graceful_drain';
  if (txt.includes('bound_endpoint') || txt.includes('listen_tcp') || txt.includes(':0')) return 'ephemeral_port';
  if (txt.includes('rawptr')) return 'pointer';
  if (txt.includes('max(int)')) return 'int';
  if (/\bclamp\s*\(/.test(txt) || lower === 'clamp') return 'f32';
  if (/\bif\b.*\belse\b/.test(txt)) return 'bool';
  if (/^f32\s*\(/.test(txt)) return 'cast-f32';
  if (/^u8\s*\(/.test(txt) || /^f64\s*\(/.test(txt)) return 'cast-f32';
  if (/^package\b/.test(txt)) return 'package';
  if (/^import\b/.test(txt)) return 'import';
  if (/\bproc\b/.test(txt)) return 'proc';
  if (txt.includes('->')) return 'arrow-return';
  if (/^return\b/.test(txt)) return 'return';
  if (txt.includes('#reverse') || txt.includes('unordered_remove')) return 'reverse-for';
  if (txt.includes('for &')) return 'for-ptr';
  if (txt.includes('..<') || txt.includes('..=')) return 'range-half-open';
  if (/^for\b/.test(txt)) return 'for';
  if (/\bswitch\b/.test(txt)) return 'switch';
  if (txt.includes('virtual.arena') || txt.includes('virtual.Arena')) return 'virtual-arena';
  if (txt.includes('temp_allocator') || txt.includes('free_all')) return 'temp-allocator';
  if (txt.includes('Tracking_Allocator')) return 'tracking-allocator';
  if (txt.includes('context.')) return 'context';
  if (txt.includes('defer')) return 'defer';
  if (txt.includes('or_return') || txt.includes('or_else') || txt.includes('#shared_nil')) return 'or-return';
  if (txt.includes('union') || txt.includes('#no_nil')) return 'union-no-nil';
  if (txt.includes('#soa')) return 'soa';
  if (txt.includes('[dynamic;')) return 'small-array';
  if (txt.includes('[dynamic]')) return 'dynamic-array';
  if (txt.includes('map[')) return 'map';
  if (txt.includes('bit_set')) return 'bit-set';
  if (txt.includes('distinct')) return 'distinct';
  if (txt.includes('ODIN_DEBUG') || /^when\b/.test(txt)) return 'when-debug';
  if (txt.includes('@(test)')) return 'at-test';
  if (txt.includes('.gen')) return 'gen-handle';
  if (txt.includes('DrawTexturePro') || txt.includes('srcrec') || txt.includes('dstrec')) return 'draw-texture-pro';
  if (txt.includes('Camera2D') || txt.includes('GetScreenToWorld2D')) return 'camera2d';
  if (txt.includes('fmt.ctprintf')) return 'fmt-ctprintf';
  if (txt.includes('rl.')) return 'raylib-procs';
  if (txt.includes('[Coin_Kind]') || txt.includes('[Tower_Kind]') || txt.includes('[Enum]')) return 'enum-array';
  if (txt.startsWith('[]') || txt.includes(':]')) return 'slice';
  if (txt.includes('^')) return 'pointer';
  if (txt.startsWith('&') || txt.includes('(&')) return 'address-of';
  if (txt.includes('::')) return 'const-bind';
  if (txt.includes(':=')) return 'var-infer';
  if (/\bf32\b/.test(txt)) return 'f32';
  if (/\bf64\b/.test(txt)) return 'f64';
  if (/\bu32\b/.test(txt)) return 'u32';
  if (/\bint\b/.test(txt)) return 'int';
  if (/\bbool\b/.test(txt)) return 'bool';
  if (/\bcstring\b/.test(txt)) return 'cstring';
  if (/\bstring\b/.test(txt)) return 'string';
  if (/\bstruct\b/.test(txt)) return 'struct';
  if (/\benum\b/.test(txt) || /^\.[A-Z_]+$/.test(txt)) return 'enum';
  if (txt.includes('core:')) return 'import';
  if (txt.includes(':')) return 'type-annot';

  return null;
}
