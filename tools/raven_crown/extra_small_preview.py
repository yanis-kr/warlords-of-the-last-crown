"""Produce standalone Extra Small gameplay-scale art contact sheets."""
import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
PACK = ROOT / "assets/raven_crown"
OUTPUT = ROOT / "docs/evidence/raven-crown-extra-small"
RESAMPLE = Image.Resampling.LANCZOS


def paste(canvas, name, x, y, width, height):
    with Image.open(PACK / name) as source:
        canvas.alpha_composite(source.convert("RGBA").resize((width, height), RESAMPLE), (x, y))


def settlements():
    names = sorted((PACK / "settlements").glob("*.png"))
    canvas = Image.new("RGBA", (430, 32 + 226 * len(names)), "#241c15")
    draw = ImageDraw.Draw(canvas)
    draw.text((10, 10), "375pt Extra Small | overview / focus / close", fill="#ead8ae")
    for row, name in enumerate(names):
        y = 32 + 226 * row
        draw.text((10, y), name.stem, fill="#ead8ae")
        for x, tile in ((10, 16), (69, 46), (217, 68)):
            for grid_y in range(3):
                for grid_x in range(3):
                    paste(canvas, "terrain/meadow-1.png", x + tile * grid_x,
                          y + 14 + tile * grid_y, tile, tile)
            paste(canvas, f"settlements/{name.name}", x, y + 14, tile * 3, tile * 3)
    canvas.convert("RGB").save(OUTPUT / "settlements-phone.png", optimize=True)


def gallery():
    entries = json.loads((PACK / "manifest.json").read_text(encoding="utf-8"))["assets"]
    paths = [entry["path"] for entry in entries if entry["path"].startswith(
        ("objects/", "artifacts/", "portraits/troop-", "portraits/hero-human-", "plates/"))]
    canvas = Image.new("RGBA", (390, 40 + 62 * len(paths)), "#241c15")
    draw = ImageDraw.Draw(canvas)
    draw.text((10, 10), "Extra Small | gameplay-scale art", fill="#ead8ae")
    for index, name in enumerate(paths):
        y = 40 + 62 * index
        if name.startswith("plates/"):
            paste(canvas, name, 8, y, 120, 51)
        else:
            is_marker = name.startswith("objects/")
            sizes = (16, 37, 44) if is_marker else (32, 44, 56)
            for x, size in zip((8, 48, 101), sizes):
                if is_marker:
                    paste(canvas, "terrain/meadow-1.png", x, y, size, size)
                paste(canvas, name, x, y, size, size)
        draw.text((168, y + 12), Path(name).stem.replace("_", " "), fill="#ead8ae")
    canvas.convert("RGB").save(OUTPUT / "gallery-phone.png", optimize=True)


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    settlements()
    gallery()
