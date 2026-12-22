"""Validate terrain overlays and render a connected phone-size sample."""
import argparse
from itertools import combinations
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ASSETS = ROOT / "assets/raven_crown/terrain"
SIDES = {
    "n": (0, 0, 128, 1),
    "e": (127, 0, 128, 128),
    "s": (0, 127, 128, 128),
    "w": (0, 0, 1, 128),
}


def load(name, size):
    path = ASSETS / f"{name}.png"
    with Image.open(path) as image:
        image.verify()
    with Image.open(path) as image:
        assert image.size == size, path
        return image.convert("RGBA")


def validate():
    for material in ("road", "river"):
        profile = load(f"{material}-n", (128, 128)).crop(SIDES["n"]).tobytes()
        for count in range(1, 5):
            for exits in combinations(SIDES, count):
                name = f"{material}-" + "".join(exits)
                image = load(name, (128, 128))
                for side, bounds in SIDES.items():
                    edge = image.crop(bounds)
                    if side in exits:
                        assert edge.tobytes() == profile, (name, side)
                    else:
                        assert edge.getbbox() is None, (name, side)
    for name, count, size in (("meadow", 3, 128), ("fir", 4, 192), ("mountain", 3, 256), ("rock", 1, 128), ("flowers", 1, 128)):
        for index in range(1, count + 1):
            image = load(f"{name}-{index}", (size, size))
            if name != "meadow":
                assert image.getchannel("A").getextrema() == (0, 255)
    for facing, size in (("ew", (256, 128)), ("ns", (128, 256))):
        assert load(f"bridge-{facing}", size).getchannel("A").getextrema() == (0, 255)
    total = sum(path.stat().st_size for path in ASSETS.glob("*.png"))
    assert total < 1_500_000, total
    print(f"PASS: 44 PNGs, all road and river joins match, {total:,} encoded bytes")


def render(path):
    tile = 48
    image = Image.new("RGBA", (390, 844), "#2e271e")

    def place(name, column, row, width=1, height=1):
        with Image.open(ASSETS / f"{name}.png") as texture:
            scaled = texture.convert("RGBA").resize((width * tile, height * tile), Image.Resampling.LANCZOS)
        image.alpha_composite(scaled, (3 + column * tile, 62 + int(row * tile)))

    random = Random(546)
    for row in range(15):
        for column in range(8):
            place(f"meadow-{random.randint(1, 3)}", column, row)
    for i in range(3):
        place(f"mountain-{i+1}", 2 * i, 1, 2, 2)
    for i in range(4):
        place(f"fir-{i+1}", i * 2, 11)
    for (column, row), exits in {
        (0, 5): "ew", (1, 5): "ew", (2, 5): "sw", (2, 6): "ns",
        (2, 7): "ne", (3, 7): "ew", (4, 7): "ew", (5, 7): "ew",
        (6, 7): "nw", (6, 6): "s",
    }.items():
        place(f"river-{exits}", column, row)
    for (column, row), exits in {
        (4, 3): "s", (4, 4): "ns", (4, 5): "nesw", (3, 5): "e",
        (5, 5): "w", (4, 6): "ns", (4, 8): "ns",
        (4, 9): "ne", (5, 9): "ew", (6, 9): "w",
    }.items():
        place(f"road-{exits}", column, row)
    place("bridge-ns", 4, 6.5, 1, 2)
    for column, row in ((1, 4), (3, 8), (7, 5), (1, 9), (5, 12)):
        place("rock-1", column, row)
    for column, row in ((2, 4), (3, 9), (0, 8), (6, 10), (3, 13)):
        place("flowers-1", column, row)
    draw = ImageDraw.Draw(image, "RGBA")
    for column in range(9):
        x = 3 + column * tile
        draw.line((x, 62, x, 782), fill=(36, 42, 17, 110))
    for row in range(16):
        y = 62 + row * tile
        draw.line((3, y, 387, y), fill=(36, 42, 17, 110))
    draw.text((16, 21), "Raven Crown terrain / 48 px showcase", fill="#ecdab2")
    image.convert("RGB").save(path, optimize=True)


if __name__ == "__main__":
    options = argparse.ArgumentParser(description=__doc__)
    options.add_argument("--preview", type=Path)
    args = options.parse_args()
    validate()
    if args.preview:
        render(args.preview)
