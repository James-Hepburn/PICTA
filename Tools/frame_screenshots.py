#!/usr/bin/env python3
"""Puts a headline over raw game screens. Used by make_screenshots.sh.

    python3 Tools/frame_screenshots.py <exported attachments folder> <iphone|ipad>      needs Pillow (made with 10.4.0)
"""
import json
import pathlib
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZES = {"iphone": (1206, 2622), "ipad": (2064, 2752)}
HEADLINES = {
    "1 board": "Solve the clues.\nReveal the mosaic.",
    "2 solved": "100 free levels.\nNo guessing. No ads.",
    "3 zoom": "Zoom in close.\nThe clues stay in view.",
    "4 collections": "Ten collections\nof Roman history",
    "5 gallery": "Build your own\nmosaic gallery",
    "6 home": "A new mosaic\nevery day",
    "7 achievements": "Fourteen achievements\nto earn",
}
if sys.argv[2] == "ipad":
    HEADLINES["3 zoom"] = "Large mosaics,\nup to 15×15"  # iPad cells are big enough without zoom

root = pathlib.Path(__file__).resolve().parent.parent
folder, device = pathlib.Path(sys.argv[1]), sys.argv[2]
W, H = SIZES[device]
unit = W / (1206 if device == "iphone" else 1500)
out = root / "AppStore/screenshots"
out.mkdir(parents=True, exist_ok=True)


def background():
    image = Image.new("RGB", (W, H))
    draw = ImageDraw.Draw(image)
    side = round(66 * unit)
    top, bottom = (0x8F, 0x3B, 0x28), (0x4A, 0x1B, 0x0D)
    for y in range(0, H, side):
        for x in range(0, W, side):
            r, c = y // side, x // side
            light = ((r * 73 + c * 151 + r * c * 17) % 11 - 5) * 1.6
            t = y / H
            draw.rectangle((x, y, x + side, y + side), fill=tuple(round(a + (b - a) * t + light) for a, b in zip(top, bottom)))
    return image


found = {}
for test in json.loads((folder / "manifest.json").read_text()):
    for item in test["attachments"]:
        name = item["suggestedHumanReadableName"].split("_")[0]
        if name in HEADLINES:
            found[name] = folder / item["exportedFileName"]
assert set(found) == set(HEADLINES), f"missing: {set(HEADLINES) - set(found)}"

for name, text in HEADLINES.items():
    image, shot = background(), Image.open(found[name]).convert("RGB")
    assert shot.size == (W, H), f"{name} is {shot.size}, expected {(W, H)}"
    font = ImageFont.truetype("/System/Library/Fonts/NewYork.ttf", round(88 * unit))
    font.set_variation_by_axes([{b"Weight": 800, b"Optical Size": 60}.get(a["name"], a["default"]) for a in font.get_variation_axes()])
    draw = ImageDraw.Draw(image)
    header = round(H * 0.155)
    for offset, color in ((5 * unit, (0x3D, 0x12, 0x08)), (0, (0xF5, 0xDE, 0xB3))):
        draw.multiline_text((W / 2 + offset, header / 2 + 26 * unit + offset), text, font=font, fill=color, anchor="mm", align="center", spacing=14 * unit)

    height = H - header - round(70 * unit)
    width = round(shot.width * height / shot.height)
    shot = shot.resize((width, height), Image.LANCZOS)
    radius, line = round((96 if device == "iphone" else 44) * unit), round(7 * unit)
    x, y = (W - width) // 2, header + round(20 * unit)
    shadow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(shadow).rounded_rectangle((x, y + 18 * unit, x + width, y + height + 18 * unit), radius, fill=150)
    image.paste((0x1C, 0x08, 0x03), (0, 0), shadow.filter(ImageFilter.GaussianBlur(28 * unit)))
    ImageDraw.Draw(image).rounded_rectangle((x - line, y - line, x + width + line, y + height + line), radius + line, fill=(0xE0, 0xBC, 0x5E))
    mask = Image.new("L", (width * 2, height * 2), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, width * 2 - 1, height * 2 - 1), radius * 2, fill=255)
    image.paste(shot, (x, y), mask.resize((width, height), Image.LANCZOS))
    image.save(out / f"{device}_{name.replace(' ', '_')}.png", optimize=True)
print(f"{len(HEADLINES)} {device} pictures in {out}")
