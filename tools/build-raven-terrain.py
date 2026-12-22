"""Build Raven Crown terrain overlays from original art. Requires Pillow."""
import argparse
from itertools import combinations
from math import hypot, sin
from random import Random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets/raven_crown/terrain"
SIZE = 128
DIRECTIONS = {
    "n": (63.5, 0),
    "e": (127, 63.5),
    "s": (63.5, 127),
    "w": (0, 63.5),
}


def write(image, name):
    image.save(OUTPUT / f"{name}.png", optimize=True)


def channel(texture, exits, radius, bank=None):
    image = Image.new("RGBA", (SIZE, SIZE))
    center = 63.5
    directions = tuple(DIRECTIONS[key] for key in exits)
    turn = len(directions) == 2 and all(
        first != second for first, second in zip(*directions)
    )
    if turn:
        corner_x = next(x for x, _ in directions if x != center)
        corner_y = next(y for _, y in directions if y != center)
    bank_points = []
    for y in range(SIZE):
        for x in range(SIZE):
            edge = min(x, y, 127 - x, 127 - y)
            distance = min(
                hypot(
                    x - min(max(x, min(center, ex)), max(center, ex)),
                    y - min(max(y, min(center, ey)), max(center, ey)),
                )
                for ex, ey in directions
            )
            interior = min(1, edge / 12)
            if turn:
                arc = abs(hypot(x - corner_x, y - corner_y) - center)
                distance = distance * (1 - interior) + arc * interior
            distance += interior * (3 * sin(x * .27 + y * .13) + 2 * sin(y * .19 - x * .09))
            if bank and edge > 10 and abs(distance - radius) < 2:
                bank_points.append((x, y))
            alpha = round(255 * min(1, max(0, (radius + 3 - distance) / 4)))
            surface = texture.getpixel((x, y))
            # Common profile extends through rotation and turn joins.
            core = (21, 103, 134) if bank else (184, 139, 79)
            color = tuple(round(a * interior + b * (1 - interior)) for a, b in zip(surface, core))
            if bank and distance > radius - 7:
                weight = min(1, (distance - radius + 7) / 5)
                shade = 1 + interior * (surface[0] - 25) / 160
                rock = tuple(min(255, round(value * shade)) for value in (116, 108, 84))
                color = tuple(round(a * (1 - weight) + b * weight) for a, b in zip(color, rock))
            image.putpixel((x, y), (*color, alpha) if alpha else (0, 0, 0, 0))
    if bank:
        random = Random("".join(exits))
        placed = []
        random.shuffle(bank_points)
        for x, y in bank_points:
            if any(hypot(x - px, y - py) < 13 for px, py in placed):
                continue
            width = random.randint(8, 18)
            height = round(width * bank.height / bank.width)
            rock = bank.resize((width, height), Image.Resampling.LANCZOS)
            image.alpha_composite(rock, (x - width // 2, y - height // 2))
            placed.append((x, y))
    return image


def cluster(source, size, components):
    image = Image.new("RGBA", (size, size))
    for x, y, width, mirror in components:
        component = source.resize((width, width), Image.Resampling.LANCZOS)
        if mirror:
            component = component.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        image.alpha_composite(component, (x, y))
    return image


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("meadow_source", type=Path)
    parser.add_argument("water_source", type=Path)
    parser.add_argument("rock_source", type=Path)
    parser.add_argument("flowers_source", type=Path)
    options = parser.parse_args()
    OUTPUT.mkdir(parents=True, exist_ok=True)
    meadow = Image.open(options.meadow_source).convert("RGB")
    meadow = meadow.resize((448, 448), Image.Resampling.LANCZOS)
    grass_edge = (119, 113, 35)
    for i, (x, y) in enumerate(((23, 78), (281, 12), (140, 279)), start=1):
        grass = meadow.crop((x, y, x + SIZE, y + SIZE))
        for column in range(SIZE):
            for row in range(SIZE):
                weight = min(1, min(column, row, 127 - column, 127 - row) / 6)
                rgb = grass.getpixel((column, row))
                grass.putpixel((column, row), tuple(round(a * weight + b * (1 - weight))
                                                   for a, b in zip(rgb, grass_edge)))
        write(grass, f"meadow-{i}")
    rock = Image.open(options.rock_source).convert("RGBA")
    rock = rock.crop(rock.getchannel("A").getbbox())
    outcrop = rock.copy()
    outcrop.thumbnail((119, 86), Image.Resampling.LANCZOS)
    rock_tile = Image.new("RGBA", (SIZE, SIZE))
    rock_tile.alpha_composite(outcrop, ((SIZE - outcrop.width) // 2, (SIZE - outcrop.height) // 2))
    write(rock_tile, "rock-1")
    flowers = Image.open(options.flowers_source).convert("RGBA")
    flowers = flowers.crop(flowers.getchannel("A").getbbox())
    flowers.thumbnail((101, 68), Image.Resampling.LANCZOS)
    flower_tile = Image.new("RGBA", (SIZE, SIZE))
    flower_tile.alpha_composite(flowers, ((SIZE - flowers.width) // 2, (SIZE - flowers.height) // 2))
    write(flower_tile, "flowers-1")
    water = Image.open(options.water_source).convert("RGB").resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    road = Image.open(ROOT / "assets/terrain/road-v1.png").convert("RGB")
    road = road.crop((40, 32, 88, 160)).resize((64, SIZE), Image.Resampling.LANCZOS)
    road_texture = Image.new("RGB", (SIZE, SIZE))
    road_texture.paste(road, (0, 0))
    road_texture.paste(road.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (64, 0))

    for count in range(1, 5):
        for exits in combinations(DIRECTIONS, count):
            key = "".join(exits)
            write(channel(water, exits, 42, bank=rock), f"river-{key}")
            write(channel(road_texture, exits, 17), f"road-{key}")

    bridge = Image.open(ROOT / "assets/terrain/bridge-v1.png").convert("RGBA")
    bridge = bridge.resize((256, 128), Image.Resampling.LANCZOS)
    write(bridge, "bridge-ew")
    write(bridge.transpose(Image.Transpose.ROTATE_90), "bridge-ns")

    mountain = Image.open(ROOT / "assets/terrain/mountain-v1.png").convert("RGBA")
    mountains = (
        ((19, 3, 210, False), (104, 94, 147, True)),
        ((75, 21, 166, True), (1, 86, 161, False)),
        ((90, 11, 155, False), (15, 46, 180, True), (91, 113, 141, False)),
    )
    for i, components in enumerate(mountains, start=1):
        write(cluster(mountain, 256, components), f"mountain-{i}")

    fir = Image.open(ROOT / "assets/terrain/evergreens-v2.png").convert("RGBA")
    forests = (
        ((28, 4, 134, False), (0, 75, 95, True), (97, 67, 95, False)),
        ((5, 8, 119, False), (81, 47, 111, True)),
        ((27, 17, 112, True), (84, 47, 106, False), (4, 86, 94, False)),
        ((21, 18, 109, True), (78, 30, 108, False), (51, 83, 104, True)),
    )
    for i, components in enumerate(forests, start=1):
        write(cluster(fir, 192, components), f"fir-{i}")


if __name__ == "__main__":
    main()
