"""Copy portrait sources, render square production assets and validate them."""
import argparse
import json
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("images", type=Path, help="Directory containing generated PNG files")
    parser.add_argument("inventory", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    out = args.output / "portraits"
    sources = args.output / "sources"
    inputs = json.loads(args.inventory.read_text(encoding="utf-8-sig"))
    out.mkdir(parents=True, exist_ok=True)
    sources.mkdir(parents=True, exist_ok=True)
    assets = []
    canvas = Image.new("RGB", (390, 844), "#201810")
    labels = ImageDraw.Draw(canvas)
    for row, (name, (identifier, description)) in enumerate(inputs.items()):
        size = 160 if name.startswith("troop-") else 192
        source_name = f"exec-{identifier}.png"
        source_path = sources / source_name
        if not source_path.exists():
            shutil.copy2(args.images / source_name, source_path)
        with Image.open(source_path) as image:
            runtime = ImageOps.fit(image.convert("RGB"), (size, size), Image.Resampling.LANCZOS)
        destination = out / f"{name}.png"
        runtime.save(destination, optimize=True)
        with Image.open(destination) as result:
            assert result.mode == "RGB" and result.size == (size, size), destination
            result.verify()
        y = 16 + row * 74
        for x, dimension in ((12, 60), (88, 44), (144, 30)):
            canvas.paste(runtime.resize((dimension, dimension), Image.Resampling.LANCZOS), (x, y))
        labels.text((187, y + 7), name, fill="#ead9b2")
        assets.append(dict(
            path=f"portraits/{destination.name}",
            size=[size, size],
            transparent=False,
            anchor="center",
            source=f"OpenAI ImageGen {source_name}, style references docs/design/v0.13/02-hero.png and docs/design/v0.13/03-city.png",
            method="Original generated bust, opaque centered square Lanczos fit.",
            license="Project-original generated art, no third-party asset license.",
            usage=description,
        ))
    canvas.save(args.output / "portraits-390x844.png")
    (args.output / "manifest.json").write_text(json.dumps(assets, indent=2) + "\n", encoding="utf-8")
    print(f"PASS {len(assets)} opaque PNGs totaling {sum(p.stat().st_size for p in out.glob('*.png')):,} bytes")


if __name__ == "__main__":
    main()
