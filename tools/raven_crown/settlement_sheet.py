"""Normalize settlement source artwork and render its footprints on a contact sheet."""

import argparse
import hashlib
import json
from itertools import groupby
from pathlib import Path

from PIL import Image, ImageDraw

TILE = 128
SIZE = 3 * TILE
GATES = {"north": (1, 0), "east": (2, 1), "south": (1, 2), "west": (0, 1)}
KINDS = ("human-castle", "orc-fortress", "village", "town")


def normalize(source: Path, facing: str) -> Image.Image:
    with Image.open(source) as raw:
        sprite = raw.convert("RGBA")
    alpha = sprite.getchannel("A")
    bounds = alpha.point(lambda value: 255 if value >= 16 else 0).getbbox()
    if bounds is None or alpha.getextrema()[0] == 255:
        raise ValueError(f"{source} needs visible artwork and a transparent surround")
    sprite = sprite.crop(bounds)
    sprite.thumbnail((SIZE, SIZE), Image.Resampling.LANCZOS)
    width, height = sprite.size
    x = {"west": 0, "east": SIZE - width}.get(facing, (SIZE - width) // 2)
    y = {"north": 0, "south": SIZE - height}.get(facing, (SIZE - height) // 2)
    canvas = Image.new("RGBA", (SIZE, SIZE))
    canvas.alpha_composite(sprite, (x, y))
    return align_apron(canvas, facing)


def align_apron(canvas: Image.Image, facing: str) -> Image.Image:
    # Standardize the edge for sampling only. Restore north-up orientation below.
    transposes = {
        "east": Image.Transpose.ROTATE_90,
        "south": Image.Transpose.ROTATE_180,
        "west": Image.Transpose.ROTATE_270,
    }
    axis = transposes.get(facing)
    sampled = canvas.transpose(axis) if axis is not None else canvas
    alpha = sampled.getchannel("A")
    midpoint = SIZE // 2
    for depth in range(17):
        edge = range(TILE, 2 * TILE)
        runs = (
            list(run)
            for opaque, run in groupby(edge, key=lambda x: alpha.getpixel((x, depth)) >= 128)
            if opaque
        )
        apron = max(runs, key=len, default=[])
        if len(apron) >= 24:
            break
    else:
        raise ValueError(f"No solid approach to the center of the {facing} edge in the outer 17 px")
    center = (apron[0] + apron[-1] + 1) // 2
    apron_pixels = sampled.crop((0, depth, SIZE, SIZE))
    corrected = Image.new("RGBA", (SIZE, SIZE))
    left = apron_pixels.crop((0, 0, center, SIZE - depth))
    right = apron_pixels.crop((center, 0, SIZE, SIZE - depth))
    corrected.paste(left.resize((midpoint, SIZE), Image.Resampling.LANCZOS))
    corrected.paste(right.resize((midpoint, SIZE), Image.Resampling.LANCZOS), (midpoint, 0))
    inverse = {"east": "west", "south": "south", "west": "east"}.get(facing)
    return corrected.transpose(transposes[inverse]) if inverse else corrected


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="JSON object mapping kind-facing to source PNG paths")
    parser.add_argument("output", type=Path)
    parser.add_argument("sheet", type=Path)
    args = parser.parse_args()
    sources = json.loads(args.sources.read_text(encoding="utf-8"))
    args.output.mkdir(parents=True, exist_ok=True)
    extent, label = 192, 24
    sheet = Image.new("RGB", (extent * len(GATES), (extent + label) * len(KINDS)), "#21252a")
    draw = ImageDraw.Draw(sheet)

    manifest = []
    for row, kind in enumerate(KINDS):
        for column, (facing, gate) in enumerate(GATES.items()):
            name = f"{kind}-{facing}"
            x = column * extent
            y = row * (extent + label)
            draw.text((x + 4, y + 4), name, fill="white")
            if name not in sources:
                continue
            source = Path(sources[name])
            sprite = normalize(source, facing)
            manifest.append({
                "path": f"settlements/{name}.png",
                "culture_or_stage": kind,
                "facing": facing,
                "gate": list(gate),
                "anchor": [0, 0],
                "size": [SIZE, SIZE],
                "source": source.name,
                "source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
                "method": "OpenAI built-in image generation",
                "reference": "docs/design/v0.13/01-map.png",
                "prompt_summary": (
                    f"Original {kind} game sprite, fixed north-up square footprint, "
                    f"one gate and dirt connection at the {facing} edge midpoint, "
                    "painted northern medieval miniature, isolated transparent background"
                ),
                "transforms": "Pillow trim at alpha 16, Lanczos downsample, transparent cardinal padding, edge apron crop and center correction",
                "license": "Original AI-generated artwork recorded per TAD section 10",
                "transparent": True,
                "usage": "Draw across the full 3x3 settlement footprint",
            })
            sprite.save(args.output / f"{name}.png", optimize=True)
            card = Image.new("RGBA", (extent, extent), "#5c6539")
            card.alpha_composite(sprite.resize((extent, extent), Image.Resampling.LANCZOS))
            outline = ImageDraw.Draw(card)
            step = extent // 3
            for line in range(4):
                p = min(line * step, extent - 1)
                outline.line((p, 0, p, extent - 1), fill="#b2a878")
                outline.line((0, p, extent - 1, p), fill="#b2a878")
            gx, gy = (coordinate * step for coordinate in gate)
            outline.rectangle((gx, gy, gx + step - 1, gy + step - 1), outline="#f3bf50", width=2)
            sheet.paste(card, (x, y + label))
    args.sheet.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(args.sheet)
    render_comparison(args.output, args.sheet.with_name("castle-before-after.png"))
    (args.output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


def render_comparison(output: Path, path: Path) -> None:
    """Compare the same castle facings at 48 px per logical cell."""
    comparison = Image.new("RGBA", (390, 844), "#222521")
    draw = ImageDraw.Draw(comparison)
    draw.text((20, 18), "Existing map art", fill="white")
    draw.text((215, 18), "Raven Crown castle", fill="white")
    side = 144
    for row, facing in enumerate(GATES):
        y = 58 + row * 193
        draw.text((10, y - 16), facing.capitalize(), fill="white")
        inputs = (
            Path(f"assets/map-markers/castle-3x3-{facing}.png"),
            output / f"human-castle-{facing}.png",
        )
        for column, image_path in enumerate(inputs):
            if not image_path.exists():
                continue
            x = 24 + column * 195
            with Image.open(image_path) as image:
                artwork = image.convert("RGBA").resize((side, side), Image.Resampling.LANCZOS)
            draw.rectangle((x, y, x + side - 1, y + side - 1), fill="#697745")
            comparison.alpha_composite(artwork, (x, y))
    comparison.save(path)


if __name__ == "__main__":
    main()
