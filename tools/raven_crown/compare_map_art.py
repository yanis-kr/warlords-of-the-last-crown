"""Build a before-and-after map art sheet at 32 CSS pixels per tile."""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets"
PACK = ASSETS / "raven_crown"
ROWS = (
    ("Human castle", "map-markers/castle-3x3-east.png", "settlements/human-castle-east.png", 96),
    ("Village", "map-markers/village-3x3.png", "settlements/village-south.png", 96),
    ("Mountain", "terrain/mountain-v1.png", "terrain/mountain-1.png", 64),
    ("Mounted Warlord", "map-markers/human-hero-v1.png", "mounted/warlord-east.png", 32),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    sheet = Image.new("RGBA", (390, 68 + 150 * len(ROWS)), "#211a13")
    meadow = Image.open(PACK / "terrain/meadow-1.png").convert("RGBA").resize((32, 32))
    draw = ImageDraw.Draw(sheet)
    draw.text((24, 16), "Adventure map art at 32 px per tile", fill="#eadab7")
    draw.text((24, 42), "PR #579 baseline", fill="#eadab7")
    draw.text((214, 42), "Raven Crown candidates", fill="#eadab7")
    for row, (name, before, after, extent) in enumerate(ROWS):
        top = 68 + row * 150
        draw.text((24, top), name, fill="#eadab7")
        for left, path in ((24, ASSETS / before), (214, PACK / after)):
            y = top + 20
            for tx in range(4):
                for ty in range(4):
                    sheet.alpha_composite(meadow, (left + tx * 32, y + ty * 32))
            with Image.open(path) as source:
                image = source.convert("RGBA")
                image.thumbnail((extent, extent), Image.Resampling.LANCZOS)
            sheet.alpha_composite(image, (left + (128 - image.width) // 2, y + (128 - image.height) // 2))
    sheet.convert("RGB").save(args.output, optimize=True)


if __name__ == "__main__":
    main()
