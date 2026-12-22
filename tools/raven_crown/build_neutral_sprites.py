"""Cut the neutral army map sprites out of the original troop portrait atlas (#613).

Each figure is lifted from its plain dark backing and set on a small stone base, so a neutral army reads as a standing
piece on the map and never as a mounted hero of a kingdom.

    python tools/raven_crown/build_neutral_sprites.py
"""
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
ATLAS = ROOT / "assets/troops/troop-portraits.png"
OUT = ROOT / "assets/raven_crown/neutrals"
SIZE = 128
WORK = 512
# Troop key: atlas column, row, and how tightly the backing is matched.
CELLS = {
    "spearmen": (0, 0, 30), "archers": (1, 0, 22), "cavalry": (2, 0, 26),
    "giant_eagles": (3, 0, 40), "heavy_shooters": (0, 1, 30), "dragons": (2, 2, 30),
}


def cut_out(cell, tolerance):
    """Alpha mask of the figure: everything not connected to the border through backing-coloured pixels."""
    small = cell.convert("RGB")
    width, height = small.size
    pixels = small.load()
    corners = [pixels[4, 4], pixels[width - 5, 4], pixels[width // 2, 4]]
    backing = tuple(sorted(c[i] for c in corners)[1] for i in range(3))

    def is_backing(x, y):
        r, g, b = pixels[x, y]
        distance = abs(r - backing[0]) + abs(g - backing[1]) + abs(b - backing[2])
        # The backing is always bluish; warm shadows of a figure are not.
        return distance <= tolerance * 1.6 and b >= r + 4

    outside = Image.new("L", (width, height), 0)
    mark = outside.load()
    queue = deque()
    for x in range(width):
        queue.extend([(x, 0), (x, height - 1)])
    for y in range(height):
        queue.extend([(0, y), (width - 1, y)])
    while queue:
        x, y = queue.popleft()
        if mark[x, y] or not is_backing(x, y):
            continue
        mark[x, y] = 255
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < width and 0 <= ny < height and not mark[nx, ny]:
                queue.append((nx, ny))
    # Pockets of backing enclosed by a bow or a ballista frame.
    seen = outside.copy()
    seen_px = seen.load()
    for sy in range(0, height, 3):
        for sx in range(0, width, 3):
            if seen_px[sx, sy] or not is_backing(sx, sy):
                continue
            pocket, stack = [], [(sx, sy)]
            seen_px[sx, sy] = 1
            while stack:
                x, y = stack.pop()
                pocket.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < width and 0 <= ny < height and not seen_px[nx, ny] and is_backing(nx, ny):
                        seen_px[nx, ny] = 1
                        stack.append((nx, ny))
            if len(pocket) > 500:
                for x, y in pocket:
                    mark[x, y] = 255
    solid = outside.point(lambda v: 255 - v)
    return solid.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))


def base(front):
    """Stone plinth: the back half goes under the figure, the front rim over its cut lower edge."""
    layer = Image.new("RGBA", (WORK, WORK), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    left, right, top = 40, WORK - 40, 392
    if not front:
        shadow = Image.new("RGBA", (WORK, WORK), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).ellipse((18, 398, WORK - 18, 508), fill=(16, 14, 8, 150))
        layer.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(9)))
        draw.ellipse((left, top, right, top + 84), fill=(92, 88, 80, 255), outline=(38, 33, 27, 255), width=6)
        return layer
    # Front wall of the plinth, lit from the upper left like the other Raven Crown objects.
    for x in range(left, right + 1):
        t = (x - (left + right) / 2) / ((right - left) / 2)
        curve = (max(0.0, 1 - t * t)) ** 0.5
        y0, y1 = top + 42 + 42 * curve, top + 42 + 42 * curve + 26
        shade = 0.78 - 0.34 * t
        seam = ((x - left) // 48) % 2
        tone = [int(v * shade * (0.92 if seam else 1.0)) for v in (176, 168, 150)]
        draw.line((x, y0 - 5, x, y1), fill=(*tone, 255))
        draw.line((x, y0 - 6, x, y0 - 1), fill=(*[min(255, int(v * 1.3)) for v in tone], 255))
        draw.line((x, y1 - 5, x, y1 + 1), fill=(38, 33, 27, 255))
        if (x - left) % 48 < 3:
            draw.line((x, y0, x, y1), fill=(58, 52, 43, 255))
    return layer


def build(troop, column, row, tolerance, atlas):
    cw, ch = atlas.width / 4, atlas.height / 3
    cell = atlas.crop((round(column * cw) + 1, round(row * ch) + 1, round((column + 1) * cw) - 1, round((row + 1) * ch) - 1))
    figure = cell.convert("RGBA")
    figure.putalpha(cut_out(cell, tolerance))
    figure = figure.crop(figure.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    scale = min(456 / figure.width, 436 / figure.height)
    figure = figure.resize((round(figure.width * scale), round(figure.height * scale)), Image.LANCZOS)
    placed = Image.new("RGBA", (WORK, WORK), (0, 0, 0, 0))
    placed.alpha_composite(figure, ((WORK - figure.width) // 2, 452 - figure.height))
    # The figure stands inside the plinth: trim what would hang over its curved front.
    keep = Image.new("L", (WORK, WORK), 0)
    trim = ImageDraw.Draw(keep)
    trim.rectangle((0, 0, WORK, 400), fill=255)
    trim.ellipse((40, 388, WORK - 40, 474), fill=255)
    alpha = Image.composite(placed.getchannel("A"), Image.new("L", (WORK, WORK), 0), keep)
    placed.putalpha(alpha)
    # A dark rim keeps the figure readable on grass, snow and roads.
    rim = Image.new("RGBA", (WORK, WORK), (24, 18, 12, 0))
    rim.putalpha(alpha.filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(1.5)))
    result = base(False)
    result.alpha_composite(rim)
    result.alpha_composite(placed)
    result.alpha_composite(base(True))
    result.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / f"{troop.replace('_', '-')}.png", optimize=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.open(ATLAS).convert("RGB")
    for name, (col, line, tol) in CELLS.items():
        build(name, col, line, tol, sheet)
