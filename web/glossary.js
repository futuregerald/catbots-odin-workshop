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
      'Whole numbers only: `0`, `6`, `14`, `-10`, `25000`, `1_000_000`. Underscores are allowed for readability. Never write a decimal point like `8.0` for an `int`.',
    example: `fuel: int = 14
coins: int = 8
total := fuel + coins // 22 (int)`,
    gotcha:
      'You cannot directly multiply or add an `int` with an `f32` decimal! Wrap the integer in `f32(fuel)` first.',
    missions: ['M2', 'M3', 'M4', 'M5', 'M6', 'M9', 'M10', 'M11', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['int', 'i32', 'i64'],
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
    missions: ['M2', 'M5', 'M8', 'M9', 'M10', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['f32', '-> f32'],
  },
  {
    id: 'f64',
    term: 'f64',
    title: '64-Bit High-Precision Decimal',
    category: 'Types',
    meaning:
      'A double-precision floating-point decimal with ~15 digits of accuracy. Odin picks `f64` when you declare a decimal variable with `:=` and no explicit type, and it is ideal for timers, telemetry, and scientific math.',
    validInputs:
      'Decimal literals like `3.1415926535`, `0.0001`, `-120.5`, or casts like `f64(charge)`.',
    example: `pi := 3.14159265358979 // inferred as f64
wide := f64(f32(4.5))  // explicit conversion from f32 to f64`,
    gotcha:
      'Odin will not silently mix `f32` and `f64` in the same expression. Cast explicitly with `f32(x)` or `f64(x)`.',
    missions: ['M2', 'M8', 'M10'],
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
    missions: ['M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['u32', 'u8', 'uint'],
  },
  {
    id: 'bool',
    term: 'bool',
    title: 'True / False Switch (`bool`)',
    category: 'Types',
    meaning:
      'A simple yes/no switch that can hold only two values: `true` or `false`. Used for `if` conditions, key presses, alive flags, and success checks (`ok: bool`).',
    validInputs:
      'Only `true`, `false`, or comparisons like `charge >= 100.0`, `!coin.collected`, and `a && b`.',
    example: `facing_left: bool = true
if !coin.collected && coin.x <= 80.0 {
\tcoin.collected = true
}`,
    gotcha:
      'Unlike C or JavaScript, Odin does NOT let you write `if count` on a number. Always write an explicit boolean test like `if count > 0`.',
    missions: ['M5', 'M7', 'M8', 'M9', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#basic-types',
    aliases: ['bool', 'true', 'false'],
  },
  {
    id: 'string',
    term: 'string',
    title: 'UTF-8 Text (`string`)',
    category: 'Types',
    meaning:
      'Odin text string stored as a pointer to UTF-8 bytes plus its exact length. Because it carries its own length, checking `len(s)` is instant and slicing text is safe.',
    validInputs:
      'Double-quoted text `"Meow! Catbot is awake!"` or raw backtick multi-line text `` `raw text` ``.',
    example: `greeting := "Meow! Catbot is awake!"
fmt.println(greeting, len(greeting))`,
    gotcha:
      'Odin strings are NOT null-terminated (`\\0`) by default. When calling C/Raylib functions that expect a C string, pass a `cstring` instead.',
    missions: ['M1', 'M4', 'M6', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#string-type',
    aliases: ['string'],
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
    missions: ['M4', 'M5', 'M6', 'M9', 'M10', 'M12'],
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
    missions: ['M5', 'M8', 'M12'],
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
    missions: ['M5'],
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
      'Put a caret `^` BEFORE the type: `c: ^Cat`, `y, vy: ^f32`, `w: ^Finale_World`. For non-struct pointers like `vy: ^f32`, put `^` AFTER the name (`vy^ = -420.0`) to read or write the number at that address.',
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
    missions: ['M4', 'M8', 'M10', 'M12'],
    docsUrl: 'https://odin-lang.org/docs/overview/#pointers',
    aliases: ['^T', '^Cat', 'c: ^Cat', '^f32', 'vy^', 'ptr^', 'c.hp'],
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
    missions: ['M3', 'M5', 'M11'],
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
    missions: ['M5'],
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
    missions: ['M6', 'M7', 'M11'],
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
    missions: ['M6'],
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
    missions: ['M6', 'M11'],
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
    missions: ['M5', 'M6', 'M11'],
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
    missions: ['M11'],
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
    missions: ['M6', 'M11'],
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
    missions: ['M12'],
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
    missions: ['M12'],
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
    missions: ['M12'],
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
];

// Curated 5-7 key clickable brass term pills per mission in Kenji's Workshop Card
export const MISSION_TERMS = {
  'm1-wake': ['package', 'import', 'const-bind', 'proc', 'string'],
  'm2-cubbies': ['int', 'f32', 'cast-f32', 'proc', 'arrow-return', 'const-bind', 'zero-init'],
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
  if (txt.includes('[Coin_Kind]') || txt.includes('[Enum]')) return 'enum-array';
  if (txt.startsWith('[]')) return 'slice';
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
  if (txt.includes(':')) return 'type-annot';

  return null;
}
