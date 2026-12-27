#!/usr/bin/env python3
"""Makes the App Store header and search images in AppStore/art: one wide mosaic built from the game's own levels.

    python3 Tools/make_store_art.py      needs Pillow (made with 10.4.0)

There is no text in the picture, because the App Store puts the app's name and icon over it.
"""
import pathlib
import re
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent.parent
# name: (width, height, tiles across)
SIZES = {"header_5244x2950": (5244, 2950, 48), "header_3840x1646": (3840, 1646, 53), "search_3840x2560": (3840, 2560, 48)}
W, H, SEA = 54, 36, 21  # the scene in tiles, and the row where the sea starts

palette = {k: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
           for k, h in re.findall(r'\("(\w)", "[^"]+", "([0-9A-F]{6})"\)', (ROOT / "PICTA/GameData.swift").read_text())}
levels, current = {}, None
for line in (ROOT / "PICTA/Levels.txt").read_text().splitlines():
    line = line.strip()
    if line.startswith("@"):
        current = levels.setdefault(line[1:].split("|")[0].strip(), [])
    elif line and not line.startswith(("//", "#")):
        current.append(line)


def mix(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4))


def scene():
    stops = [(0, "2B2A5C"), (8, "6A3F86"), (14, "C4587A"), (18, "EE8A3C"), (SEA, "F8D24A")]
    grid = []
    for y in range(H):
        if y < SEA:
            (a, ca), (b, cb) = next((p, q) for p, q in zip(stops, stops[1:]) if p[0] <= y < q[0])
            base = mix(rgb(ca), rgb(cb), (y - a) / (b - a))
        else:
            base = mix(rgb("3F86C9"), rgb("1E3A78"), (y - SEA) / (H - SEA))
        row = []
        for x in range(W):
            noise = (x * 73 + y * 151 + x * y * 17) % 11 / 11  # hand-cut stones are never quite one color
            color = mix(base, (255, 255, 255) if noise > 0.5 else (0, 0, 0), abs(noise - 0.5) * 0.16)
            if y > SEA and (x + y * 5) % 13 < 4 and y % 2:
                color = mix(color, (255, 236, 190), 0.30)  # glints on the water
            row.append(color)
        grid.append(row)

    def put(level, left, bottom, skip="", rows=None):
        art = levels[level][:rows]
        for r, line in enumerate(art):
            for c, key in enumerate(line):
                x, y = left + c, bottom - len(art) + 1 + r
                if key != "." and key not in skip and 0 <= x < W and 0 <= y < H:
                    grid[y][x] = palette[key]

    for x in range(0, 23):  # the coast under the volcano
        grid[SEA][x] = palette["G"]
        if x < 21:
            grid[SEA - 1][x] = palette["g"]
    put("pompeii_10", 4, SEA - 1)
    put("sea_05", 38, SEA + 1, skip="b", rows=11)
    for x in range(39, 50):
        grid[SEA + 2][x] = palette["n"]
    put("sea_08", 22, SEA + 6, skip="b", rows=12)
    return grid


grid = scene()
out = ROOT / "AppStore/art"
out.mkdir(parents=True, exist_ok=True)
for name, (width, height, across) in SIZES.items():
    side = -(-width // across)
    image = Image.new("RGB", (W * side, H * side), (0x24, 0x19, 0x15))
    draw = ImageDraw.Draw(image)
    gap, edge = max(2, side // 28), max(3, side // 11)
    for y, row in enumerate(grid):
        for x, color in enumerate(row):
            a, b, c, d = x * side + gap, y * side + gap, (x + 1) * side - gap, (y + 1) * side - gap
            draw.rounded_rectangle((a, b, c, d), radius=side // 8, fill=mix(color, (0, 0, 0), 0.24))
            draw.rounded_rectangle((a, b, c, d - edge), radius=side // 8, fill=mix(color, (255, 255, 255), 0.28))
            draw.rounded_rectangle((a, b + edge, c, d - edge), radius=side // 8, fill=color)
    left = (image.width - width) // 2
    top = max(0, min(image.height - height, round(16.8 * side - height / 2)))
    image.crop((left, top, left + width, top + height)).save(out / f"{name}.png", optimize=True)
    print(name, (width, height))
