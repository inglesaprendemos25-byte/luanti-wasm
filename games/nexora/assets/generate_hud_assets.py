#!/usr/bin/env python3
"""Generate compact pixel-art NEXORA HUD textures using only Python stdlib."""
from pathlib import Path
import struct
import sys
import zlib

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)


def rgba(hex_color, alpha=255):
    value = hex_color.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def write_png(name, width, height, pixels):
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            raw.extend(pixels[y][x])
    def chunk(kind, data):
        return (struct.pack(">I", len(data)) + kind + data
                + struct.pack(">I", zlib.crc32(kind + data) & 0xffffffff))
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
           + chunk(b"IEND", b""))
    (OUT / name).write_bytes(png)


def icon_from_mask(name, mask, fill, outline="#17212b", empty=False, half=False, accent=None):
    height, width = len(mask), len(mask[0])
    transparent = (0, 0, 0, 0)
    fill_rgba = rgba(fill)
    accent_rgba = rgba(accent) if accent else fill_rgba
    edge_rgba = rgba(outline)
    muted_rgba = rgba("#465665")
    pixels = [[transparent for _ in range(width)] for _ in range(height)]
    for y, row in enumerate(mask):
        for x, cell in enumerate(row):
            if cell not in ("1", "2"):
                continue
            edge = False
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if nx < 0 or nx >= width or ny < 0 or ny >= height or mask[ny][nx] not in ("1", "2"):
                    edge = True
                    break
            if edge:
                pixels[y][x] = edge_rgba
            elif empty or (half and x >= width // 2):
                pixels[y][x] = muted_rgba
            elif cell == "2":
                pixels[y][x] = accent_rgba
            else:
                pixels[y][x] = fill_rgba
    write_png(name, width, height, pixels)


HEART = [
    "0000000000000000",
    "0011100011100000",
    "0111110111110000",
    "1111111111111000",
    "1111111111111000",
    "1111111111111000",
    "0111111111110000",
    "0011111111100000",
    "0001111111000000",
    "0000111110000000",
    "0000011100000000",
    "0000001000000000",
    "0000000000000000",
    "0000000000000000",
    "0000000000000000",
    "0000000000000000",
]
FOOD = [
    "0000000000000000",
    "0000001111000000",
    "0000111111110000",
    "0001111111111000",
    "0011111111111100",
    "0011111111111100",
    "0001111111111000",
    "0000111111100000",
    "0000011111000000",
    "0000002220000000",
    "0000002220000000",
    "0000002220000000",
    "0000022222000000",
    "0000222222200000",
    "0002220002220000",
    "0000000000000000",
]
DROP = [
    "0000000100000000",
    "0000001110000000",
    "0000011111000000",
    "0000111111100000",
    "0001111111110000",
    "0011111111111000",
    "0111111111111100",
    "0111111111111100",
    "0111111111111100",
    "0111111111111100",
    "0011111111111000",
    "0001111111110000",
    "0000111111100000",
    "0000011111000000",
    "0000001110000000",
    "0000000000000000",
]
SHIELD = [
    "0000011111100000",
    "0001111111111000",
    "0011111111111100",
    "0111111111111110",
    "0111111111111110",
    "0111111111111110",
    "0011111111111100",
    "0001111111111000",
    "0000111111100000",
    "0000011111000000",
    "0000001110000000",
    "0000000100000000",
    "0000000000000000",
    "0000000000000000",
    "0000000000000000",
    "0000000000000000",
]
AIR_BUBBLE = [
    "0000000000000000",
    "0000001111000000",
    "0000111111100000",
    "0001111111110000",
    "0011111111111000",
    "0011111111111000",
    "0111111111111100",
    "0111111111111100",
    "0111111111111100",
    "0011111111111000",
    "0011111111111000",
    "0001111111110000",
    "0000111111100000",
    "0000011111000000",
    "0000001100000000",
    "0000000000000000",
]

ARMOR = [
    "0000000000000000",
    "0000010000100000",
    "0000111001110000",
    "0001111111111000",
    "0011111111111100",
    "0111111111111110",
    "0111122112211110",
    "0111122112211110",
    "0111122112211110",
    "0111122112211110",
    "0111111111111110",
    "0011111111111100",
    "0011111111111100",
    "0001111111111000",
    "0000111111110000",
    "0000000000000000",
]
BOLT = [
    "0000001110000000",
    "0000011110000000",
    "0000111100000000",
    "0001111000000000",
    "0011111000000000",
    "0111111111100000",
    "0000011111110000",
    "0000001111100000",
    "0000011110000000",
    "0000111100000000",
    "0001111000000000",
    "0001110000000000",
    "0000100000000000",
    "0000000000000000",
    "0000000000000000",
    "0000000000000000",
]
THERMOMETER = [
    "0000011110000000",
    "0000010010000000",
    "0000010010000000",
    "0000010010000000",
    "0000010010000000",
    "0000010010000000",
    "0000010010000000",
    "0000010010000000",
    "0000010010000000",
    "0000011110000000",
    "0000011110000000",
    "0000111111000000",
    "0001111111100000",
    "0001111111100000",
    "0000111111000000",
    "0000011110000000",
]

icon_from_mask("nexora_hud_heart_full.png", HEART, "#ef5368")
icon_from_mask("nexora_hud_heart_half.png", HEART, "#ef5368", half=True)
icon_from_mask("nexora_hud_heart_empty.png", HEART, "#53606c", empty=True)
icon_from_mask("nexora_hud_food_full.png", FOOD, "#e9a34e", accent="#f4e5bd")
icon_from_mask("nexora_hud_food_half.png", FOOD, "#e9a34e", half=True, accent="#f4e5bd")
icon_from_mask("nexora_hud_food_empty.png", FOOD, "#53606c", empty=True)
icon_from_mask("nexora_hud_drop_full.png", DROP, "#48b9ee")
icon_from_mask("nexora_hud_drop_half.png", DROP, "#48b9ee", half=True)
icon_from_mask("nexora_hud_drop_empty.png", DROP, "#53606c", empty=True)
icon_from_mask("nexora_hud_air_full.png", AIR_BUBBLE, "#69cde9", accent="#e5faff")
icon_from_mask("nexora_hud_air_empty.png", AIR_BUBBLE, "#53606c", empty=True)
icon_from_mask("nexora_hud_armor_full.png", ARMOR, "#9bc9e2", accent="#d4e7f2")
icon_from_mask("nexora_hud_armor_half.png", ARMOR, "#9bc9e2", half=True, accent="#d4e7f2")
icon_from_mask("nexora_hud_armor_empty.png", ARMOR, "#53606c", empty=True)
icon_from_mask("nexora_hud_shield_full.png", SHIELD, "#b9d2df")
icon_from_mask("nexora_hud_shield_empty.png", SHIELD, "#53606c", empty=True)
icon_from_mask("nexora_hud_bolt.png", BOLT, "#f2cd61")
icon_from_mask("nexora_hud_thermometer.png", THERMOMETER, "#f0a35e")


def rounded_panel(name, width, height):
    transparent = (0, 0, 0, 0)
    bg = rgba("#0b1722", 232)
    border = rgba("#71899a", 236)
    inner = rgba("#142635", 230)
    highlight = rgba("#a9c4d4", 130)
    radius = 10
    pixels = [[transparent for _ in range(width)] for _ in range(height)]
    for y in range(height):
        for x in range(width):
            cx = min(max(x, radius), width - radius - 1)
            cy = min(max(y, radius), height - radius - 1)
            if (x - cx) ** 2 + (y - cy) ** 2 <= radius ** 2:
                pixels[y][x] = border if (
                    x < 2 or y < 2 or x >= width - 2 or y >= height - 2
                ) else bg
            elif 2 <= x < width - 2 and 2 <= y < height - 2:
                pixels[y][x] = inner
            if 4 <= x < width - 4 and y == 3:
                pixels[y][x] = highlight
    write_png(name, width, height, pixels)


rounded_panel("nexora_hud_panel_mission.png", 276, 82)
rounded_panel("nexora_hud_panel_world.png", 260, 68)
rounded_panel("nexora_hud_panel_effects.png", 240, 104)
rounded_panel("nexora_hud_panel_meter.png", 280, 76)


def segment(name, width, height, color):
    transparent = (0, 0, 0, 0)
    fill = rgba(color)
    edge = rgba("#14222b")
    pixels = [[transparent for _ in range(width)] for _ in range(height)]
    for y in range(height):
        for x in range(width):
            if 1 <= x < width - 1 and 1 <= y < height - 1:
                pixels[y][x] = fill
            elif 0 <= x < width and 0 <= y < height:
                pixels[y][x] = edge
    write_png(name, width, height, pixels)


segment("nexora_hud_energy_full.png", 10, 8, "#63d99b")
segment("nexora_hud_energy_empty.png", 10, 8, "#354653")
segment("nexora_hud_xp_full.png", 10, 4, "#65d58e")
segment("nexora_hud_xp_empty.png", 10, 4, "#283b33")

# Invisible icon used while the active-effects panel has no effect in that slot.
write_png("nexora_hud_effect_empty.png", 16, 16,
          [[(0, 0, 0, 0) for _ in range(16)] for _ in range(16)])


def temperature_gradient():
    width, height = 132, 8
    stops = [
        (0.0, (48, 137, 224)),
        (0.28, (73, 190, 220)),
        (0.50, (108, 194, 131)),
        (0.72, (235, 185, 84)),
        (1.0, (221, 78, 69)),
    ]
    pixels = [[(0, 0, 0, 0) for _ in range(width)] for _ in range(height)]
    for x in range(width):
        position = x / (width - 1)
        left = stops[0]
        right = stops[-1]
        for index in range(len(stops) - 1):
            if stops[index][0] <= position <= stops[index + 1][0]:
                left, right = stops[index], stops[index + 1]
                break
        factor = (position - left[0]) / (right[0] - left[0])
        color = tuple(round(left[1][i] + (right[1][i] - left[1][i]) * factor) for i in range(3)) + (255,)
        for y in range(height):
            pixels[y][x] = color if 1 <= y < height - 1 else rgba("#1a2630")
    write_png("nexora_hud_temperature_gradient.png", width, height, pixels)


def temperature_marker():
    width, height = 5, 14
    transparent = (0, 0, 0, 0)
    pixels = [[transparent for _ in range(width)] for _ in range(height)]
    for y in range(height):
        for x in range(width):
            if x in (1, 2, 3):
                pixels[y][x] = rgba("#f4f7ef")
            elif y in (0, height - 1):
                pixels[y][x] = rgba("#14212b")
    write_png("nexora_hud_temperature_marker.png", width, height, pixels)


def compass_rose():
    width = height = 64
    transparent = (0, 0, 0, 0)
    pixels = [[transparent for _ in range(width)] for _ in range(height)]

    def put(x, y, color):
        if 0 <= x < width and 0 <= y < height:
            pixels[y][x] = rgba(color)

    # Static cardinal rose: letters stay upright while the needle turns.
    for y in range(height):
        for x in range(width):
            distance = ((x - 31.5) ** 2 + (y - 31.5) ** 2) ** 0.5
            if 28 <= distance <= 29.5:
                put(x, y, "#9db4c1")
    for step in range(0, 7):
        put(32, 2 + step, "#d9e7ed")
        put(61 - step, 32, "#d9e7ed")
        put(32, 61 - step, "#d9e7ed")
        put(2 + step, 32, "#d9e7ed")

    font = {
        "N": ["101", "111", "111", "111", "101"],
        "S": ["111", "100", "111", "001", "111"],
        "E": ["111", "100", "110", "100", "111"],
        "O": ["111", "101", "101", "101", "111"],
    }

    def draw_letter(letter, x0, y0):
        for row, line in enumerate(font[letter]):
            for column, pixel in enumerate(line):
                if pixel == "1":
                    put(x0 + column, y0 + row, "#f3f7f8")

    draw_letter("N", 30, 7)
    draw_letter("E", 55, 30)
    draw_letter("S", 30, 53)
    draw_letter("O", 6, 30)
    write_png("nexora_hud_compass_rose.png", width, height, pixels)


def compass_needle():
    width = height = 64
    transparent = (0, 0, 0, 0)
    pixels = [[transparent for _ in range(width)] for _ in range(height)]

    def put(x, y, color):
        if 0 <= x < width and 0 <= y < height:
            pixels[y][x] = rgba(color)

    # Red tip points north; blue tail points south. The compass HUD rotates it.
    for y in range(11, 32):
        half_width = max(0, (y - 11) // 3)
        for x in range(32 - half_width, 33 + half_width):
            put(x, y, "#e85b63")
    for y in range(32, 53):
        half_width = max(0, (52 - y) // 3)
        for x in range(32 - half_width, 33 + half_width):
            put(x, y, "#6ba7c4")
    for y in range(28, 36):
        for x in range(28, 36):
            put(x, y, "#e5edf1")
    write_png("nexora_hud_compass_needle.png", width, height, pixels)


temperature_gradient()
temperature_marker()
compass_rose()
compass_needle()

expected = [
    "nexora_hud_heart_full.png", "nexora_hud_heart_half.png", "nexora_hud_heart_empty.png",
    "nexora_hud_food_full.png", "nexora_hud_food_half.png", "nexora_hud_food_empty.png",
    "nexora_hud_drop_full.png", "nexora_hud_drop_half.png", "nexora_hud_drop_empty.png",
    "nexora_hud_air_full.png", "nexora_hud_air_empty.png",
    "nexora_hud_armor_full.png", "nexora_hud_armor_half.png", "nexora_hud_armor_empty.png",
    "nexora_hud_shield_full.png", "nexora_hud_shield_empty.png",
    "nexora_hud_bolt.png", "nexora_hud_thermometer.png",
    "nexora_hud_panel_mission.png", "nexora_hud_panel_world.png",
    "nexora_hud_panel_effects.png", "nexora_hud_panel_meter.png",
    "nexora_hud_energy_full.png", "nexora_hud_energy_empty.png",
    "nexora_hud_effect_empty.png",
    "nexora_hud_xp_full.png", "nexora_hud_xp_empty.png",
    "nexora_hud_temperature_gradient.png", "nexora_hud_temperature_marker.png",
    "nexora_hud_compass_rose.png", "nexora_hud_compass_needle.png",
]
for filename in expected:
    data = (OUT / filename).read_bytes()
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise SystemExit(f"Invalid HUD texture: {filename}")
print(f"NEXORA HUD: generated and verified {len(expected)} PNG textures.")
