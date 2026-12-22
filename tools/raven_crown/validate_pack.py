"""Check runtime PNGs and their integration metadata. Requires Pillow."""
import argparse
import json
import re
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "assets" / "raven_crown"
GATES = {"north": [1, 0], "east": [2, 1], "south": [1, 2], "west": [0, 1]}
IMPORT_BUDGET = {"settlements": 3_000_000, "terrain": 1_500_000, "portraits": 2_000_000, "interface": 500_000}
SETTLEMENTS = ("human-castle", "orc-fortress", "village", "town")


def validate_asset(asset):
    path = (ROOT / asset["path"]).resolve()
    if not path.is_relative_to(ROOT) or path.suffix != ".png":
        raise ValueError("expected a PNG under the runtime pack directory")
    with Image.open(path) as source:
        if source.format != "PNG":
            raise ValueError("expected PNG")
        source.verify()
    with Image.open(path) as source:
        source.load()
        if tuple(asset["size"]) != source.size:
            raise ValueError(f"expected {asset['size']}, got {source.size}")
        low, high = source.convert("RGBA").getchannel("A").getextrema()
        expected_low = 0 if asset["transparent"] else 255
        if (low, high) != (expected_low, 255):
            raise ValueError("expected opaque subject pixels and declared transparency")
    if not all(asset.get(field) for field in ("source", "method", "license", "usage", "anchor")):
        raise ValueError("missing provenance, anchor or usage")
    return path.stat().st_size


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--settlements", action="store_true", help="Require all 16 settlement variants")
    parser.add_argument("--imports", action="store_true", help="Check imported texture sizes after Godot import")
    args = parser.parse_args()
    entries = json.loads((ROOT / "manifest.json").read_text(encoding="utf-8"))["assets"]
    by_path = {entry["path"]: entry for entry in entries}
    errors = []
    if len(entries) != len(by_path):
        errors.append("Duplicate asset paths in manifest")
    pngs = {path.relative_to(ROOT).as_posix() for path in ROOT.rglob("*.png")}
    for name in sorted(pngs - by_path.keys()):
        errors.append(f"{name}: missing manifest entry")

    total = 0
    for entry in entries:
        try:
            total += validate_asset(entry)
        except (OSError, ValueError) as error:
            errors.append(f"{entry['path']}: {error}")

    if args.settlements:
        for kind in SETTLEMENTS:
            for facing, gate in GATES.items():
                name = f"settlements/{kind}-{facing}.png"
                entry = by_path.get(name, {})
                if (entry.get("gate"), entry.get("size"), entry.get("anchor")) != (gate, [384, 384], [0, 0]):
                    errors.append(f"{name}: expected 384 ? 384 with gate at {gate}")

    if args.imports:
        project = ROOT.parents[1]
        by_category = {}
        for entry in entries:
            name = entry["path"]
            try:
                sidecar = (ROOT / (name + ".import")).read_text(encoding="utf-8")
                cache = re.search(r'^path="res://([^"]+)"$', sidecar, flags=re.MULTILINE)
                if cache is None:
                    raise ValueError("missing imported texture remap")
                category = name.split("/", 1)[0]
                by_category[category] = by_category.get(category, 0) + (project / cache[1]).stat().st_size
            except (OSError, ValueError) as error:
                errors.append(f"{name}: {error}")
        for category, size in sorted(by_category.items()):
            print(f"{category}: {size:,} bytes in Godot texture cache")
            if category in IMPORT_BUDGET and size > IMPORT_BUDGET[category]:
                errors.append(f"{category}: exceeds {IMPORT_BUDGET[category]:,}-byte imported texture budget")
        if sum(by_category.values()) > 10_000_000:
            errors.append("Combined imported textures exceed 10 MB.")
        rgba = sum(4 * entry["size"][0] * entry["size"][1] for entry in entries)
        print(f"RGBA8 texture memory without mipmaps: {rgba / (1024 * 1024):.2f} MiB")

    if errors:
        parser.exit(1, "\n".join(errors) + "\n")
    print(f"Validated {len(entries)} runtime PNGs ({total:,} bytes).")


if __name__ == "__main__":
    main()
