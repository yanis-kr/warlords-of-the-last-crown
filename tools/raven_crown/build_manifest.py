"""Assemble a versioned runtime manifest from the art production inventories."""
import argparse
import csv
import json
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("inventories", type=Path, nargs="+")
    parser.add_argument("--csv", type=Path, required=True, help="Provenance sheet outside the Godot resource tree")
    args = parser.parse_args()
    entries = {}
    for inventory in args.inventories:
        data = json.loads(inventory.read_text(encoding="utf-8-sig"))
        if isinstance(data, dict):
            data = data["assets"]
        for entry in data:
            path = entry["path"]
            if path in entries:
                parser.error(f"Duplicate runtime path: {path}")
            entries[path] = entry
    manifest = {"schema": 1, "assets": [entries[path] for path in sorted(entries)]}
    args.output.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    columns = (
        "path", "size", "anchor", "gate", "usage", "source", "source_sha256",
        "method", "reference", "prompt_summary", "transforms", "license",
    )
    with args.csv.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=columns, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(manifest["assets"])


if __name__ == "__main__":
    main()
