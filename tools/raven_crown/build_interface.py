"""Normalize the original interface illustrations and build their Godot resources."""
import argparse
import hashlib
import json
from pathlib import Path
from PIL import Image

TABLE = (
    ("toolbar-phone", "4d8e7458-4d08-46c8-8af5-d6b7d895a1f1", (390, 53), "Phone-scale nine-slice toolbar"),
    ("carved-wood", "2006da2b-2c46-4b1d-ab4b-2e5c42fedc5f", (256, 384), "Dark oak and brass panel with knotwork corners"),
    ("parchment", "8318d58c-f9f4-46f9-9de5-ce7bd5fe9ba7", (384, 256), "Aged parchment reading panel"),
)
STYLES = (
    ("toolbar-style", "toolbar-phone", (24, 24, 24, 24), True),
)
CONTENT_MARGINS = {
    "toolbar-style": (8, 4, 8, 4),
}
REFERENCES = {
    "toolbar-phone": "01-map and 04-theme",
    "carved-wood": "01-map",
    "parchment": "03-city",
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
