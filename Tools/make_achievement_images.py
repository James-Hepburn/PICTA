#!/usr/bin/env python3
"""Makes the 1024x1024 Game Center images in AppStore/achievements from the mosaics of the game.

    python3 Tools/make_achievement_images.py      needs Pillow (made with 10.4.0)

The palette is read from GameData.swift, so the images always match the game.
"""
import pathlib
import re
import subprocess
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent.parent
PICTURES = {  # achievement ID: the level whose mosaic stands for it
    "first_mosaic": "architecture_02", "solve_10": "gods_03", "solve_50": "pompeii_09", "solve_all": "treasures_04",
    "collection_1": "life_06", "collection_5": "architecture_07", "flawless_1": "sea_03", "stars_150": "gods_07",
    "flawless_100": "legion_06", "swift": "greece_05", "grand_design": "pompeii_10", "daily_1": "egypt_03",
    "streak_7": "beasts_07", "daily_30": "life_02",
}

palette = {k: tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
           for k, h in re.findall(r'\("(\w)", "[^"]+", "([0-9A-F]{6})"\)', (ROOT / "PICTA/GameData.swift").read_text())}
levels, current = {}, None
# Two of the pictures come from the paid packs, which are kept on the "packs" branch.
text = subprocess.run(["git", "show", "packs:PICTA/Levels.txt"], cwd=ROOT, check=True, capture_output=True, text=True).stdout
for line in text.splitlines():
    line = line.strip()
    if line.startswith("@"):
        current = levels.setdefault(line[1:].split("|")[0].strip(), [])
    elif line and not line.startswith(("//", "#")):
        current.append(line)

ids = re.findall(r'Achievement \(id: "(\w+)"', (ROOT / "PICTA/Achievements.swift").read_text())
assert set(ids) == set(PICTURES), "PICTURES and Achievements.swift differ"


def mix(color, other, amount):
    return tuple(round(a + (b - a) * amount) for a, b in zip(color, other))


out = ROOT / "AppStore/achievements"
out.mkdir(parents=True, exist_ok=True)
for name, level in PICTURES.items():
    rows = levels[level]
    image = Image.new("RGB", (1024, 1024), (0x24, 0x19, 0x15))
    draw = ImageDraw.Draw(image)
    draw.ellipse((20, 20, 1003, 1003), outline=(0xE0, 0xBC, 0x5E), width=14)  # Game Center crops to a circle
    side = 660 // len(rows)
    start = (1024 - side * len(rows)) // 2
    for r, row in enumerate(rows):
        for c, key in enumerate(row):
            if key == ".":
                continue
            x, y, color = start + c * side + 1, start + r * side + 1, palette[key]
            end, edge = side - 3, max(2, side // 11)
            draw.rectangle((x, y, x + end, y + end), fill=color)
            draw.rectangle((x, y, x + end, y + edge), fill=mix(color, (255, 255, 255), 0.28))
            draw.rectangle((x, y + end - edge, x + end, y + end), fill=mix(color, (0, 0, 0), 0.24))
    image.save(out / f"{name}.png", optimize=True)
print(f"{len(PICTURES)} images in {out}")
