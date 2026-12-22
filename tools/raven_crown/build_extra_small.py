"""Normalize original Raven Crown follow-up artwork into runtime resources."""
import argparse
import csv
import hashlib
import json
import shutil
from pathlib import Path

from PIL import Image, ImageChops, ImageOps

ROOT = Path(__file__).resolve().parents[2]
PACK = ROOT / "assets/raven_crown"
EVIDENCE = ROOT / "docs/evidence/raven-crown-extra-small"


def gate_edit(original, candidate, facing):
    proposed = ImageOps.fit(candidate.convert("RGBA"), (384, 384), Image.Resampling.LANCZOS)
    # Blend only the central gatehouse area. The footprint, exterior road port
    # and outer silhouette remain anchored to the original image.
    left, right = (8, 87) if facing == "west" else (297, 376)
    top, bottom = 120, 244
    mask = Image.new("L", original.size)
    for y in range(top, bottom):
        for x in range(left, right):
            distance = min(x - left, right - x, y - top, bottom - y)
            mask.putpixel((x, y), min(255, 255 * distance // 12))
    result = Image.composite(proposed, original, mask)
    result.putalpha(original.getchannel("A"))
    for box in ((0, 0, 384, 120), (0, 244, 384, 384),
                (0, 0, 8, 384), (376, 0, 384, 384)):
        if ImageChops.difference(original.crop(box).convert("RGB"),
                                result.crop(box).convert("RGB")).getbbox():
            raise ValueError("Gate edit changed pixels outside the gatehouse")
    return result


def normalize(candidate, category, name, path):
    if category == "settlements":
        with Image.open(path) as original:
            return gate_edit(original.convert("RGBA"), candidate, name.split("-")[-1])
    if category == "objects":
        rgba = candidate.convert("RGBA")
        alpha = rgba.getchannel("A")
        if alpha.getextrema() != (0, 255):
            raise ValueError(f"{name}: expected true alpha")
        bbox = alpha.point(lambda opacity: 255 if opacity >= 48 else 0).getbbox()
        subject = rgba.crop(bbox)
        subject.thumbnail((118, 118), Image.Resampling.LANCZOS)
        canvas = Image.new("RGBA", (128, 128))
        canvas.alpha_composite(subject, ((128 - subject.width) // 2, (128 - subject.height) // 2))
        return canvas
    size = (480, 240) if category == "plates" else (128, 128)
    if category == "portraits":
        dimension = 160 if name.startswith("troop-") else 192
        size = (dimension, dimension)
    return ImageOps.fit(candidate.convert("RGB"), size, Image.Resampling.LANCZOS)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("inventory", type=Path)
    parser.add_argument("sources", type=Path)
    parser.add_argument("originals", type=Path)
    args = parser.parse_args()
    inventory = json.loads(args.inventory.read_text(encoding="utf-8-sig"))
    manifest_path = PACK / "manifest.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    entries = {entry["path"]: entry for entry in manifest["assets"]}
    updates = []
    args.originals.mkdir(parents=True, exist_ok=True)
    for item in inventory:
        relative = item["path"]
        category, filename = relative.split("/")
        name = Path(filename).stem
        destination = PACK / relative
        destination.parent.mkdir(parents=True, exist_ok=True)
        generated = args.sources / item["source"]
        shutil.copy2(generated, args.originals / generated.name)
        base = destination
        if category == "settlements":
            base = args.originals / f"base-{filename}"
            if not base.exists():
                shutil.copy2(destination, base)
        with Image.open(generated) as original:
            result = normalize(original, category, name, base)
        result.save(destination, optimize=True)
        method = {
            "objects": "Trim transparent margins and Lanczos fit to a centered 118 px safe area.",
            "settlements": "Lanczos fit to 384 px, feather RGB into existing gatehouse; preserve silhouette and road port.",
        }.get(category, "Opaque centered Lanczos fit.")
        entry = dict(entries.get(relative, {}), path=relative, size=list(result.size),
                     transparent=result.mode == "RGBA", source=f"OpenAI ImageGen {generated.name}",
                     source_sha256=hashlib.sha256(generated.read_bytes()).hexdigest(),
                     method=method, transforms=method, usage=item["usage"],
                     prompt_summary=item["usage"], reference=item["reference"],
                     license="Project-original generated art, no third-party asset license.")
        entry.setdefault("anchor", "center")
        entries[relative] = entry
        updates.append(entry)
    manifest["assets"] = [entries[path] for path in sorted(entries)]
    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n",
                             encoding="utf-8")
    for category in ("portraits", "settlements"):
        path = PACK / category / "manifest.json"
        data = json.loads(path.read_text(encoding="utf-8"))
        if isinstance(data, dict):
            data["assets"] = [entries[entry["path"]] for entry in data["assets"]]
        else:
            existing = {entry["path"] for entry in data}
            data = [entries[entry["path"]] for entry in data]
            data.extend(entry for entry in updates
                        if entry["path"].startswith(f"{category}/") and entry["path"] not in existing)
        path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    EVIDENCE.mkdir(parents=True, exist_ok=True)
    with (EVIDENCE / "provenance.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=(
            "path", "size", "anchor", "gate", "usage", "source", "source_sha256",
            "method", "reference", "prompt_summary", "transforms", "license",
        ), extrasaction="ignore")
        writer.writeheader()
        writer.writerows(updates)


if __name__ == "__main__":
    main()
