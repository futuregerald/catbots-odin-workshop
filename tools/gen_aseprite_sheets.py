#!/usr/bin/env python3
"""Deterministic Brass Diorama Aseprite sprite-sheet generator.

Emits pixel-exact 32x32 sprite frames with 1px transparent gutter padding
(stride 34, origin (1, 1)) plus Aseprite-compatible JSON metadata into both
`tower-defense-starter/assets/` and `web/assets/`.
"""

from __future__ import annotations

import json
from pathlib import Path
from PIL import Image, ImageDraw

TILE_W = 32
TILE_H = 32
PAD = 1
STRIDE = TILE_W + PAD * 2

PALETTE: dict[str, tuple[int, int, int, int]] = {
    "OUTLINE": (0x18, 0x12, 0x0F, 255),
    "DARK_BRASS": (0x8A, 0x60, 0x2C, 255),
    "BRASS": (0xD8, 0xA6, 0x57, 255),
    "TRIM": (0xEB, 0xC4, 0x7D, 255),
    "SLATE_DARK": (0x2C, 0x35, 0x40, 255),
    "SLATE": (0x48, 0x55, 0x66, 255),
    "SLATE_LIGHT": (0x6F, 0x80, 0x94, 255),
    "TEAL_DARK": (0x2E, 0x52, 0x54, 255),
    "TEAL": (0x4B, 0x7E, 0x7E, 255),
    "COPPER": (0xBA, 0x5D, 0x3A, 255),
    "COPPER_LIGHT": (0xDE, 0x7E, 0x54, 255),
    "RUBY": (0xE0, 0x52, 0x42, 255),
    "RUBY_DARK": (0x9A, 0x2B, 0x24, 255),
    "EMERALD": (0x59, 0xC7, 0x89, 255),
    "EMERALD_BRIGHT": (0xA6, 0xF4, 0xC5, 255),
    "LAMP": (0xFF, 0xD2, 0x75, 255),
    "WHITE_HOT": (0xFF, 0xF7, 0xE0, 255),
    "FROST": (0x8E, 0xD8, 0xF8, 255),
    "FROST_LIGHT": (0xD6, 0xF3, 0xFF, 255),
    "SMOKE": (0x7D, 0x6A, 0x62, 210),
    "SMOKE_LIGHT": (0xA6, 0x94, 0x8A, 175),
    "SHADOW": (0x18, 0x12, 0x0F, 95),
}


def c(name: str) -> tuple[int, int, int, int]:
    return PALETTE[name]


def new_tile() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (TILE_W, TILE_H), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def px(img: Image.Image, x: int, y: int, color: tuple[int, int, int, int]) -> None:
    if 0 <= x < TILE_W and 0 <= y < TILE_H:
        img.putpixel((x, y), color)


def rect(
    draw: ImageDraw.ImageDraw,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    fill: tuple[int, int, int, int],
    outline: tuple[int, int, int, int] | None = None,
) -> None:
    draw.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def add_pixel_outline(img: Image.Image, outline_color: tuple[int, int, int, int]) -> Image.Image:
    out = img.copy()
    pixels = img.load()
    for y in range(TILE_H):
        for x in range(TILE_W):
            if pixels[x, y][3] >= 180:
                continue
            has_opaque_neighbor = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < TILE_W and 0 <= ny < TILE_H and pixels[nx, ny][3] >= 200:
                    has_opaque_neighbor = True
                    break
            if has_opaque_neighbor:
                out.putpixel((x, y), outline_color)
    return out


def draw_creep_key(img: Image.Image, draw: ImageDraw.ImageDraw, cx: int, base_y: int, phase: int) -> None:
    # Vertical brass shaft
    rect(draw, cx, base_y - 4, cx + 1, base_y, c("DARK_BRASS"))
    px(img, cx, base_y - 3, c("TRIM"))
    if phase == 0:
        # Wide twin-ring wind-up bow
        rect(draw, cx - 4, base_y - 9, cx - 1, base_y - 5, c("BRASS"))
        rect(draw, cx + 2, base_y - 9, cx + 5, base_y - 5, c("BRASS"))
        rect(draw, cx - 1, base_y - 8, cx + 2, base_y - 6, c("TRIM"))
        px(img, cx - 3, base_y - 7, (0, 0, 0, 0))
        px(img, cx - 2, base_y - 7, (0, 0, 0, 0))
        px(img, cx + 3, base_y - 7, (0, 0, 0, 0))
        px(img, cx + 4, base_y - 7, (0, 0, 0, 0))
        px(img, cx - 3, base_y - 9, c("LAMP"))
        px(img, cx + 3, base_y - 9, c("LAMP"))
    elif phase == 1:
        # 3/4 rotated bow
        rect(draw, cx - 3, base_y - 9, cx + 4, base_y - 5, c("BRASS"))
        rect(draw, cx - 1, base_y - 9, cx + 2, base_y - 5, c("TRIM"))
        px(img, cx - 2, base_y - 7, (0, 0, 0, 0))
        px(img, cx + 3, base_y - 7, (0, 0, 0, 0))
        px(img, cx, base_y - 9, c("LAMP"))
    elif phase == 2:
        # Edge-on key blade
        rect(draw, cx, base_y - 10, cx + 1, base_y - 5, c("TRIM"))
        px(img, cx, base_y - 10, c("WHITE_HOT"))
    else:
        # Tilted idle wiggle
        rect(draw, cx - 4, base_y - 8, cx - 1, base_y - 5, c("DARK_BRASS"))
        rect(draw, cx + 2, base_y - 10, cx + 5, base_y - 6, c("BRASS"))
        rect(draw, cx - 1, base_y - 8, cx + 2, base_y - 6, c("TRIM"))
        px(img, cx - 3, base_y - 7, (0, 0, 0, 0))
        px(img, cx + 3, base_y - 8, (0, 0, 0, 0))
        px(img, cx + 4, base_y - 10, c("LAMP"))


def draw_creep_body(
    img: Image.Image,
    draw: ImageDraw.ImageDraw,
    ox: int,
    oy: int,
    leg_offsets: tuple[int, int, int],
    key_phase: int,
    eye_bright: bool = False,
    hit_flash: bool = False,
) -> Image.Image:
    # Subtle ground shadow drawn after outline; keep body crisp first
    body_main = c("RUBY") if hit_flash else c("BRASS")
    body_dark = c("RUBY_DARK") if hit_flash else c("DARK_BRASS")
    body_hi = c("WHITE_HOT") if hit_flash else c("TRIM")
    plate = c("COPPER_LIGHT") if hit_flash else c("COPPER")

    # Articulated legs (3 legs along bottom chassis)
    leg_xs = (ox + 8, ox + 14, ox + 20)
    for lx, loff in zip(leg_xs, leg_offsets):
        rect(draw, lx, oy + 22, lx + 1, oy + 24, c("SLATE"))
        rect(draw, lx + loff, oy + 24, lx + loff + 2, oy + 26, c("DARK_BRASS"))
        px(img, lx + loff + 1, oy + 24, c("TRIM"))

    # Under-chassis gunmetal rim
    rect(draw, ox + 6, oy + 20, ox + 24, oy + 22, c("SLATE_DARK"))
    rect(draw, ox + 7, oy + 20, ox + 23, oy + 21, c("SLATE"))

    # Rounded brass beetle carapace
    rect(draw, ox + 6, oy + 14, ox + 25, oy + 20, body_main)
    rect(draw, ox + 8, oy + 12, ox + 23, oy + 14, body_main)
    rect(draw, ox + 10, oy + 11, ox + 20, oy + 12, body_hi)

    # Bottom shading & copper segmented band
    rect(draw, ox + 6, oy + 19, ox + 25, oy + 20, body_dark)
    rect(draw, ox + 11, oy + 12, ox + 13, oy + 19, plate)
    rect(draw, ox + 16, oy + 12, ox + 17, oy + 19, body_dark)

    # Top highlight & rivets
    rect(draw, ox + 10, oy + 12, ox + 19, oy + 12, body_hi)
    px(img, ox + 9, oy + 15, c("LAMP"))
    px(img, ox + 15, oy + 15, c("LAMP"))
    px(img, ox + 9, oy + 18, body_dark)
    px(img, ox + 15, oy + 18, body_dark)

    # Front visor & ruby eye lens
    rect(draw, ox + 21, oy + 14, ox + 25, oy + 19, c("SLATE_DARK"))
    rect(draw, ox + 22, oy + 15, ox + 25, oy + 18, c("RUBY"))
    px(img, ox + 24, oy + 15, c("WHITE_HOT") if eye_bright else c("LAMP"))
    px(img, ox + 22, oy + 18, c("RUBY_DARK"))

    # Rear tail cog
    rect(draw, ox + 4, oy + 16, ox + 5, oy + 19, c("SLATE"))
    px(img, ox + 4, oy + 17, c("TRIM"))

    # Wind-up dorsal key
    draw_creep_key(img, draw, ox + 13, oy + 11, key_phase)

    outlined = add_pixel_outline(img, c("OUTLINE"))
    odraw = ImageDraw.Draw(outlined)
    odraw.rectangle([ox + 7, 28, ox + 24, 29], fill=c("SHADOW"))
    return outlined


def build_clockwork_creep() -> tuple[list[Image.Image], list[int], list[dict[str, object]]]:
    frames: list[Image.Image] = []
    durations: list[int] = []

    # 0..1: idle (240ms)
    img, draw = new_tile()
    frames.append(draw_creep_body(img, draw, 0, 1, (0, 0, 0), key_phase=0, eye_bright=False))
    durations.append(240)

    img, draw = new_tile()
    frames.append(draw_creep_body(img, draw, 0, 2, (0, 0, 0), key_phase=3, eye_bright=True))
    durations.append(240)

    # 2..5: walk pingpong (110ms)
    walk_specs = [
        (0, 1, (-1, 1, -1), 0),
        (1, 0, (0, 0, 1), 1),
        (1, 1, (1, -1, 1), 2),
        (0, 0, (0, 1, 0), 1),
    ]
    for ox, oy, legs, kphase in walk_specs:
        img, draw = new_tile()
        frames.append(draw_creep_body(img, draw, ox, oy, legs, key_phase=kphase, eye_bright=(kphase == 2)))
        durations.append(110)

    # 6..7: hit (80ms)
    img, draw = new_tile()
    f6 = draw_creep_body(img, draw, -2, 0, (-1, 0, 1), key_phase=2, eye_bright=True, hit_flash=True)
    d6 = ImageDraw.Draw(f6)
    # Popped spring coil + impact sparks
    for sx, sy in ((21, 9), (22, 8), (23, 9), (24, 8), (25, 7)):
        px(f6, sx, sy, c("SLATE_LIGHT"))
    d6.point([(27, 11), (28, 14), (26, 7), (4, 11)], fill=c("LAMP"))
    d6.point([(28, 12), (25, 10)], fill=c("WHITE_HOT"))
    frames.append(f6)
    durations.append(80)

    img, draw = new_tile()
    f7 = draw_creep_body(img, draw, -1, 1, (0, -1, 0), key_phase=3, eye_bright=True, hit_flash=False)
    # Flash trim + bouncing spring
    for sx, sy in ((20, 10), (21, 9), (22, 10), (23, 9)):
        px(f7, sx, sy, c("LAMP"))
    px(f7, 26, 13, c("RUBY"))
    px(f7, 27, 15, c("LAMP"))
    frames.append(f7)
    durations.append(80)

    # 8..9: die (120ms)
    # Frame 8: split shell + flying key + gears
    img, draw = new_tile()
    # Left shell half
    rect(draw, 4, 17, 12, 23, c("BRASS"))
    rect(draw, 6, 15, 11, 17, c("TRIM"))
    rect(draw, 5, 22, 12, 23, c("DARK_BRASS"))
    # Right shell half + cracked visor
    rect(draw, 19, 18, 27, 24, c("COPPER"))
    rect(draw, 20, 16, 25, 18, c("BRASS"))
    rect(draw, 23, 19, 26, 22, c("RUBY_DARK"))
    px(img, 25, 20, c("RUBY"))
    # Flying wind-up key
    rect(draw, 12, 5, 17, 8, c("TRIM"))
    px(img, 13, 6, (0, 0, 0, 0))
    px(img, 16, 6, (0, 0, 0, 0))
    rect(draw, 14, 8, 15, 11, c("DARK_BRASS"))
    # Popping central core spark
    rect(draw, 14, 16, 17, 19, c("LAMP"))
    rect(draw, 15, 17, 16, 18, c("WHITE_HOT"))
    f8 = add_pixel_outline(img, c("OUTLINE"))
    d8 = ImageDraw.Draw(f8)
    d8.rectangle([13, 12, 17, 14], fill=c("SMOKE"))
    d8.point([(10, 11), (21, 12), (16, 25), (12, 26)], fill=c("LAMP"))
    frames.append(f8)
    durations.append(120)

    # Frame 9: scattered gears + rising copper smoke puffs
    img, draw = new_tile()
    # Small brass gears on floor
    rect(draw, 6, 23, 10, 26, c("DARK_BRASS"))
    rect(draw, 7, 24, 9, 25, c("BRASS"))
    px(img, 8, 24, c("SLATE_DARK"))
    rect(draw, 18, 24, 23, 27, c("COPPER"))
    rect(draw, 19, 25, 22, 26, c("BRASS"))
    # Broken key resting right
    rect(draw, 24, 21, 28, 24, c("TRIM"))
    px(img, 26, 22, (0, 0, 0, 0))
    f9 = add_pixel_outline(img, c("OUTLINE"))
    d9 = ImageDraw.Draw(f9)
    # Smoke puffs rising
    d9.ellipse([10, 11, 18, 18], fill=c("SMOKE"))
    d9.ellipse([15, 7, 22, 14], fill=c("SMOKE_LIGHT"))
    d9.ellipse([8, 15, 14, 20], fill=c("SMOKE_LIGHT"))
    d9.point([(14, 14), (17, 11), (12, 20)], fill=c("COPPER_LIGHT"))
    frames.append(f9)
    durations.append(120)

    tags = [
        {"name": "idle", "from": 0, "to": 1, "direction": "forward"},
        {"name": "walk", "from": 2, "to": 5, "direction": "pingpong"},
        {"name": "hit", "from": 6, "to": 7, "direction": "forward"},
        {"name": "die", "from": 8, "to": 9, "direction": "forward"},
    ]
    return frames, durations, tags


def draw_tower_base(img: Image.Image, draw: ImageDraw.ImageDraw, accent: str) -> None:
    # Octagonal heavy brass & slate pedestal
    rect(draw, 6, 24, 25, 28, c("SLATE_DARK"))
    rect(draw, 7, 21, 24, 25, c("SLATE"))
    rect(draw, 9, 20, 22, 22, c(accent))
    rect(draw, 8, 26, 23, 27, c("DARK_BRASS"))
    # Corner rivets
    for rx in (8, 13, 18, 23):
        px(img, rx, 23, c("TRIM"))
        px(img, rx, 26, c("BRASS"))


def build_brass_towers() -> tuple[list[Image.Image], list[int], list[dict[str, object]]]:
    frames: list[Image.Image] = []
    durations: list[int] = []

    # --- CANNON (0..2) ---
    for state in range(3):
        img, draw = new_tile()
        draw_tower_base(img, draw, "DARK_BRASS")
        recoil = -2 if state == 1 else (-1 if state == 2 else 0)
        # Turret dome
        rect(draw, 9, 13, 21, 20, c("BRASS"))
        rect(draw, 11, 11, 19, 13, c("TRIM"))
        rect(draw, 9, 18, 21, 20, c("DARK_BRASS"))
        px(img, 12, 15, c("LAMP"))
        # Mortar barrel aimed upper-right
        bx = 16 + recoil
        rect(draw, bx, 10, bx + 9, 16, c("SLATE"))
        rect(draw, bx + 1, 11, bx + 8, 13, c("SLATE_LIGHT"))
        rect(draw, bx + 2, 10, bx + 4, 16, c("COPPER"))
        rect(draw, bx + 8, 9, bx + 10, 17, c("BRASS"))
        rect(draw, bx + 9, 11, bx + 10, 15, c("OUTLINE"))
        tile = add_pixel_outline(img, c("OUTLINE"))
        tdraw = ImageDraw.Draw(tile)
        if state == 1:
            # Crisp starburst muzzle flash
            tdraw.rectangle([25, 9, 29, 15], fill=c("RUBY"))
            tdraw.rectangle([26, 10, 30, 14], fill=c("LAMP"))
            tdraw.rectangle([26, 11, 28, 13], fill=c("WHITE_HOT"))
            tdraw.point([(30, 8), (31, 12), (30, 16), (28, 7), (28, 17)], fill=c("LAMP"))
        elif state == 2:
            # Recoiling ember + copper smoke puff
            tdraw.ellipse([24, 7, 30, 13], fill=c("SMOKE"))
            tdraw.ellipse([26, 9, 30, 13], fill=c("COPPER_LIGHT"))
            tdraw.point([(27, 11), (28, 10)], fill=c("LAMP"))
        frames.append(tile)
        durations.append(200 if state == 0 else 75)

    # --- TESLA (3..5) ---
    for state in range(3):
        img, draw = new_tile()
        draw_tower_base(img, draw, "TEAL")
        # Spire core column
        rect(draw, 14, 9, 17, 20, c("SLATE"))
        rect(draw, 15, 9, 16, 20, c("SLATE_LIGHT"))
        # Stacked copper coil rings
        for ry, half_w in ((18, 6), (15, 5), (12, 4)):
            rect(draw, 15 - half_w, ry, 16 + half_w, ry + 1, c("COPPER"))
            rect(draw, 16 - half_w, ry, 15 + half_w, ry, c("COPPER_LIGHT"))
            if state > 0:
                px(img, 15 - half_w, ry, c("EMERALD"))
                px(img, 16 + half_w, ry, c("EMERALD"))
        # Top brass orb finial
        orb_col = c("EMERALD_BRIGHT") if state == 2 else (c("EMERALD") if state == 1 else c("BRASS"))
        rect(draw, 13, 5, 18, 9, orb_col)
        rect(draw, 14, 4, 17, 10, orb_col)
        px(img, 14, 5, c("WHITE_HOT") if state > 0 else c("LAMP"))
        px(img, 15, 6, c("WHITE_HOT") if state == 2 else c("TRIM"))

        tile = add_pixel_outline(img, c("OUTLINE"))
        tdraw = ImageDraw.Draw(tile)
        if state == 1:
            # Crackling emerald/gold arcs
            arc_pts = [
                (11, 6), (9, 5), (7, 7), (5, 6),
                (20, 6), (22, 8), (24, 7), (26, 9),
                (10, 12), (8, 13), (22, 13), (24, 12),
            ]
            for ax, ay in arc_pts:
                px(tile, ax, ay, c("EMERALD"))
            for ax, ay in ((9, 5), (22, 8), (7, 7), (24, 7)):
                px(tile, ax, ay, c("EMERALD_BRIGHT"))
            tdraw.point([(6, 4), (25, 5)], fill=c("LAMP"))
        elif state == 2:
            # Full double lightning forks
            for ax, ay in (
                (11, 5), (9, 4), (7, 6), (5, 5), (3, 7),
                (20, 5), (22, 4), (24, 6), (26, 5), (28, 7),
                (15, 2), (16, 1), (13, 3), (18, 3),
                (9, 13), (7, 14), (22, 13), (24, 14),
            ):
                px(tile, ax, ay, c("EMERALD_BRIGHT"))
            for ax, ay in ((8, 5), (23, 5), (6, 6), (25, 6), (15, 3), (16, 2)):
                px(tile, ax, ay, c("WHITE_HOT"))
            tdraw.point([(4, 9), (27, 9), (11, 15), (20, 15)], fill=c("LAMP"))
        frames.append(tile)
        durations.append(200 if state == 0 else 70)

    # --- FROST (6..8) ---
    for state in range(3):
        img, draw = new_tile()
        draw_tower_base(img, draw, "TEAL_DARK")
        # Cryo chamber frame
        rect(draw, 10, 11, 21, 20, c("TEAL"))
        rect(draw, 12, 12, 19, 19, c("FROST_LIGHT") if state > 0 else c("FROST"))
        # Inner ice crystal diamond
        rect(draw, 14, 13, 17, 18, c("WHITE_HOT") if state == 1 else c("FROST_LIGHT"))
        rect(draw, 15, 14, 16, 17, c("FROST"))
        # Brass pressure pipes on sides
        rect(draw, 8, 13, 9, 19, c("BRASS"))
        rect(draw, 22, 13, 23, 19, c("BRASS"))
        px(img, 8, 14, c("TRIM"))
        px(img, 22, 14, c("TRIM"))
        # Flared brass cryo nozzle crown
        rect(draw, 11, 8, 20, 11, c("BRASS"))
        rect(draw, 10, 7, 21, 9, c("TRIM"))
        rect(draw, 12, 8, 19, 9, c("TEAL_DARK"))

        tile = add_pixel_outline(img, c("OUTLINE"))
        tdraw = ImageDraw.Draw(tile)
        if state == 1:
            # Upward cryo-mist cone
            tdraw.polygon([(13, 7), (18, 7), (25, 2), (6, 2)], fill=c("FROST"))
            tdraw.rectangle([12, 3, 19, 6], fill=c("FROST_LIGHT"))
            tdraw.point([(9, 3), (15, 2), (22, 3), (16, 4)], fill=c("WHITE_HOT"))
        elif state == 2:
            # Wide shimmering frost crystals
            tdraw.ellipse([6, 1, 14, 7], fill=c("FROST"))
            tdraw.ellipse([17, 1, 25, 7], fill=c("FROST"))
            tdraw.ellipse([11, 1, 20, 6], fill=c("FROST_LIGHT"))
            for sx, sy in ((5, 4), (9, 2), (15, 1), (22, 2), (26, 4), (7, 9), (24, 9)):
                px(tile, sx, sy, c("WHITE_HOT"))
        frames.append(tile)
        durations.append(200 if state == 0 else 90)

    tags = [
        {"name": "cannon_idle", "from": 0, "to": 0, "direction": "forward"},
        {"name": "cannon_fire", "from": 1, "to": 2, "direction": "forward"},
        {"name": "tesla_idle", "from": 3, "to": 3, "direction": "forward"},
        {"name": "tesla_fire", "from": 4, "to": 5, "direction": "pingpong"},
        {"name": "frost_idle", "from": 6, "to": 6, "direction": "forward"},
        {"name": "frost_fire", "from": 7, "to": 8, "direction": "forward"},
    ]
    return frames, durations, tags


def build_fx_sparks() -> tuple[list[Image.Image], list[int], list[dict[str, object]]]:
    frames: list[Image.Image] = []
    durations: list[int] = []

    # 0..2: spark (60ms)
    # Frame 0: crisp bright 8-point gold starburst
    img, draw = new_tile()
    rect(draw, 14, 14, 17, 17, c("WHITE_HOT"))
    rect(draw, 15, 8, 16, 23, c("LAMP"))
    rect(draw, 8, 15, 23, 16, c("LAMP"))
    rect(draw, 15, 11, 16, 20, c("WHITE_HOT"))
    rect(draw, 11, 15, 20, 16, c("WHITE_HOT"))
    for d in range(2, 6):
        px(img, 15 - d, 15 - d, c("BRASS"))
        px(img, 16 + d, 15 - d, c("BRASS"))
        px(img, 15 - d, 16 + d, c("BRASS"))
        px(img, 16 + d, 16 + d, c("BRASS"))
    frames.append(img)
    durations.append(60)

    # Frame 1: expanding flying sparks
    img, draw = new_tile()
    rect(draw, 14, 14, 17, 17, c("LAMP"))
    rect(draw, 15, 15, 16, 16, c("WHITE_HOT"))
    spokes = [
        (15, 5, "LAMP"), (16, 6, "WHITE_HOT"),
        (15, 25, "LAMP"), (16, 26, "BRASS"),
        (5, 15, "LAMP"), (6, 16, "WHITE_HOT"),
        (25, 15, "LAMP"), (26, 16, "BRASS"),
        (8, 8, "TRIM"), (9, 9, "LAMP"),
        (23, 8, "TRIM"), (22, 9, "LAMP"),
        (8, 23, "COPPER_LIGHT"), (9, 22, "LAMP"),
        (23, 23, "COPPER_LIGHT"), (22, 22, "LAMP"),
    ]
    for sx, sy, col in spokes:
        rect(draw, sx, sy, sx + 1, sy + 1, c(col))
    frames.append(img)
    durations.append(60)

    # Frame 2: fading scattered embers
    img, draw = new_tile()
    embers = [
        (15, 3, "BRASS"), (16, 28, "COPPER"),
        (3, 16, "BRASS"), (28, 15, "COPPER"),
        (6, 6, "LAMP"), (25, 6, "BRASS"),
        (6, 25, "COPPER"), (25, 25, "LAMP"),
        (12, 9, "COPPER_LIGHT"), (20, 22, "COPPER_LIGHT"),
        (9, 20, "DARK_BRASS"), (22, 11, "DARK_BRASS"),
    ]
    for sx, sy, col in embers:
        px(img, sx, sy, c(col))
        px(img, sx + 1, sy, c("DARK_BRASS"))
    frames.append(img)
    durations.append(60)

    # 3..5: splash (75ms)
    # Frame 3: compact hot blast core
    img, draw = new_tile()
    draw.ellipse([8, 8, 23, 23], fill=c("RUBY"), outline=c("OUTLINE"))
    draw.ellipse([10, 10, 21, 21], fill=c("COPPER_LIGHT"))
    draw.ellipse([12, 12, 19, 19], fill=c("LAMP"))
    draw.ellipse([14, 14, 17, 17], fill=c("WHITE_HOT"))
    frames.append(img)
    durations.append(75)

    # Frame 4: medium concentric copper/ruby shockwave ring
    img, draw = new_tile()
    draw.ellipse([4, 4, 27, 27], outline=c("OUTLINE"), width=1)
    draw.ellipse([5, 5, 26, 26], outline=c("RUBY"), width=2)
    draw.ellipse([7, 7, 24, 24], outline=c("LAMP"), width=2)
    draw.ellipse([9, 9, 22, 22], outline=c("WHITE_HOT"), width=1)
    for sx, sy in ((3, 15), (28, 16), (15, 3), (16, 28), (7, 7), (24, 24)):
        px(img, sx, sy, c("LAMP"))
    frames.append(img)
    durations.append(75)

    # Frame 5: wide dissipating blast ring + embers
    img, draw = new_tile()
    draw.ellipse([2, 2, 29, 29], outline=c("COPPER"), width=1)
    draw.ellipse([3, 3, 28, 28], outline=c("RUBY"), width=1)
    draw.ellipse([5, 5, 26, 26], outline=c("SMOKE"), width=1)
    for sx, sy in (
        (15, 1), (16, 30), (1, 15), (30, 16),
        (5, 5), (26, 5), (5, 26), (26, 26),
        (11, 3), (20, 28), (3, 21), (28, 10),
    ):
        px(img, sx, sy, c("LAMP"))
    frames.append(img)
    durations.append(75)

    tags = [
        {"name": "spark", "from": 0, "to": 2, "direction": "forward"},
        {"name": "splash", "from": 3, "to": 5, "direction": "forward"},
    ]
    return frames, durations, tags


def emit_sheet(
    name: str,
    frames: list[Image.Image],
    durations: list[int],
    tags: list[dict[str, object]],
    out_dirs: list[Path],
) -> None:
    count = len(frames)
    sheet_w = count * STRIDE + 2
    sheet_h = TILE_H + PAD * 2

    sheet = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
    json_frames: list[dict[str, object]] = []

    for i, frame_img in enumerate(frames):
        x = PAD + i * STRIDE
        y = PAD
        sheet.paste(frame_img, (x, y))
        json_frames.append(
            {
                "filename": f"{name} {i}.aseprite",
                "frame": {"x": x, "y": y, "w": TILE_W, "h": TILE_H},
                "rotated": False,
                "trimmed": False,
                "spriteSourceSize": {"x": 0, "y": 0, "w": TILE_W, "h": TILE_H},
                "sourceSize": {"w": TILE_W, "h": TILE_H},
                "duration": durations[i],
            }
        )

    payload = {
        "frames": json_frames,
        "meta": {
            "app": "https://www.aseprite.org/",
            "version": "1.3-odin-workshop",
            "image": f"{name}.png",
            "format": "RGBA8888",
            "size": {"w": sheet_w, "h": sheet_h},
            "scale": "1",
            "frameTags": tags,
        },
    }
    json_bytes = (json.dumps(payload, indent=2) + "\n").encode("utf-8")

    for out_dir in out_dirs:
        out_dir.mkdir(parents=True, exist_ok=True)
        png_path = out_dir / f"{name}.png"
        json_path = out_dir / f"{name}.json"
        sheet.save(png_path, format="PNG", compress_level=9)
        json_path.write_bytes(json_bytes)


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    out_dirs = [
        repo_root / "tower-defense-starter" / "assets",
        repo_root / "web" / "assets",
    ]

    sheets = [
        ("clockwork_creep", build_clockwork_creep()),
        ("brass_towers", build_brass_towers()),
        ("fx_sparks", build_fx_sparks()),
    ]
    for name, (frames, durations, tags) in sheets:
        emit_sheet(name, frames, durations, tags, out_dirs)
        print(f"Generated {name}.{{png,json}} ({len(frames)} frames, {len(frames) * STRIDE + 2}x{TILE_H + PAD * 2}px)")


if __name__ == "__main__":
    main()
