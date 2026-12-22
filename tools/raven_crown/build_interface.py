"""Normalize the original interface illustrations and build their Godot resources."""
import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image

TABLE = (
    ("toolbar", "4d8e7458-4d08-46c8-8af5-d6b7d895a1f1", (887, 120), "Navy and antique brass top toolbar master"),
    ("toolbar-phone", "4d8e7458-4d08-46c8-8af5-d6b7d895a1f1", (390, 53), "Phone-scale nine-slice toolbar"),
    ("carved-wood", "2006da2b-2c46-4b1d-ab4b-2e5c42fedc5f", (256, 384), "Dark oak and brass panel with knotwork corners"),
    ("parchment", "8318d58c-f9f4-46f9-9de5-ce7bd5fe9ba7", (384, 256), "Aged parchment reading panel"),
    ("raven", "33da6d9c-bd10-483b-b1b5-9238b61107f0", (96, 96), "Separate heraldic raven emblem"),
    ("scroll-header", "5a8f7767-7c6a-4286-a649-cec057885899", (384, 64), "Parchment scroll header or footer"),
    ("navy-button", "075d0516-79e8-4963-bff9-ff27695e08c3", (144, 56), "Navy enamel button"),
    ("slot-rail", "075d0516-79e8-4963-bff9-ff27695e08c3", (48, 20), "Thin brass rail and navy enamel for 44 px slots"),
)
STYLES = (
    ("toolbar-style", "toolbar-phone", (24, 24, 24, 24), True),
    ("carousel-style", "carved-wood", (18, 18, 18, 18), True),
    ("brass-frame-style", "carved-wood", (18, 18, 18, 18), False),
    ("parchment-style", "parchment", (60, 44, 60, 44), True),
    ("navy-button-style", "navy-button", (15, 15, 15, 15), True),
    ("slot-frame-style", "slot-rail", (4, 4, 4, 4), False),
    ("empty-slot-style", "slot-rail", (4, 4, 4, 4), True),
)
CONTENT_MARGINS = {
    "toolbar-style": (8, 4, 8, 4),
    "carousel-style": (5, 5, 5, 5),
    "brass-frame-style": (0, 0, 0, 0),
    "parchment-style": (12, 12, 12, 12),
    "navy-button-style": (8, 4, 8, 4),
    "slot-frame-style": (0, 0, 0, 0),
    "empty-slot-style": (4, 4, 4, 4),
}
REFERENCES = {
    "toolbar": "01-map and 04-theme",
    "toolbar-phone": "01-map and 04-theme",
    "carved-wood": "01-map",
    "parchment": "03-city",
    "raven": "Project art direction (text prompt)",
    "scroll-header": "03-city",
    "navy-button": "02-hero",
    "slot-rail": "02-hero",
}


def build(sources, output):
    output.mkdir(parents=True, exist_ok=True)
    entries = []
    for name, key, size, description in TABLE:
        path = sources / f"exec-{key}.png"
        with Image.open(path) as source:
            im = source.convert("RGBA")
        im = im.crop(im.getchannel("A").point(lambda alpha: 255 if alpha > 24 else 0).getbbox())
        inner = (size[0] - 2, size[1] - 2)
        if name == "raven":
            im.thumbnail(inner, Image.Resampling.LANCZOS)
        else:
            im = im.resize(inner, Image.Resampling.LANCZOS)
        result = Image.new("RGBA", size)
        result.alpha_composite(im, ((size[0] - im.width) // 2, (size[1] - im.height) // 2))
        result.save(output / f"{name}.png", optimize=True)
        entries.append({
            "path": f"interface/{name}.png",
            "size": list(size),
            "transparent": True,
            "source": path.name,
            "source_sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            "method": "Built-in OpenAI ImageGen. Alpha trim at 24, Lanczos resize and transparent padding.",
            "reference": REFERENCES[name],
            "prompt_summary": description + ", empty center and no rendered text.",
            "license": "Original AI-generated artwork recorded per TAD section 10.",
            "anchor": "center",
            "usage": description,
        })

    for style, texture, margins, draw_center in STYLES:
        lines = [
            '[gd_resource type="StyleBoxTexture" load_steps=2 format=3]',
            "",
            f'[ext_resource type="Texture2D" path="res://assets/raven_crown/interface/{texture}.png" id="1"]',
            "",
            "[resource]",
            'texture = ExtResource("1")',
        ]
        sides = ("left", "top", "right", "bottom")
        for direction, margin in zip(sides, CONTENT_MARGINS[style], strict=True):
            lines.append(f"content_margin_{direction} = {float(margin)}")
        for direction, margin in zip(sides, margins, strict=True):
            lines.append(f"texture_margin_{direction} = {float(margin)}")
        if not draw_center:
            lines.append("draw_center = false")
        (output / f"{style}.tres").write_text("\n".join(lines) + "\n", encoding="utf-8")

    (output / "manifest.json").write_text(json.dumps(entries, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path, help="Directory containing the original exec-*.png files")
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    build(args.sources, args.output)
