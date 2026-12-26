"""Build the title crest of the iOS launch picture from the project's original paintings (issue #782).

    python tools/raven_crown/build_menu_art.py <folder with the original paintings> [<folder> ...]

Only cuts, recolors and lights existing paintings; the lettering is lit as raised gold.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/raven_crown/interface"
SHIELD = "97983de1"
SWORD = "35707561"
CROWN = "7fbc417f"
RAVEN = "33da6d9c"
TRACED = 1254 / 930  # outlines below were traced on a 930-pixel copy
CREST = (816, 860)
GOLD = [(0.0, (38, 16, 4)), (0.2, (104, 56, 8)), (0.4, (176, 108, 16)), (0.6, (232, 168, 40)),
        (0.8, (255, 214, 96)), (1.0, (255, 250, 214))]


def painting(key):
    for folder in sys.argv[1:]:
        for path in Path(folder).glob(f"exec-{key}*.png"):
            return Image.open(path).convert("RGBA")
    raise SystemExit(f"painting exec-{key} not found")


def traced(points):
    return [(x * TRACED, y * TRACED) for x, y in points]


def polygon(size, points, fine=4):
    mask = Image.new("L", (size[0] * fine, size[1] * fine), 0)
    ImageDraw.Draw(mask).polygon([(x * fine, y * fine) for x, y in points], fill=255)
    return mask.resize(size, Image.LANCZOS)


def solid(picture, inside, level):
    """What is brighter than the dark backdrop within `inside`, without holes."""
    bright = np.asarray(picture.convert("RGB")).max(2) > level
    mask = Image.fromarray((bright * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5))
    outside = ImageChops.invert(ImageChops.multiply(mask, inside)).point(lambda v: 255 if v > 127 else 0).copy()
    ImageDraw.floodfill(outside, (3, 3), 100)
    return outside.point(lambda v: 0 if v == 100 else 255).filter(ImageFilter.MinFilter(7))


def trimmed(picture):
    return picture.crop(picture.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox())


def fit(picture, width):
    return picture.resize((round(width), round(picture.height * width / picture.width)), Image.LANCZOS)


def tuned(picture, gain, lift=0.0, saturation=1.0):
    a = np.asarray(picture).astype(float)
    gray = a[..., :3].mean(2, keepdims=True)
    a[..., :3] = np.clip((gray + (a[..., :3] - gray) * saturation) * gain + lift, 0, 255)
    return Image.fromarray(a.astype("uint8"))


def shadow(canvas, picture, at, blur, strength, drop=(0, 0), grow=0):
    alpha = Image.new("L", canvas.size, 0)
    alpha.paste(picture.getchannel("A"), (round(at[0] + drop[0]), round(at[1] + drop[1])))
    if grow:
        alpha = alpha.filter(ImageFilter.MaxFilter(grow * 2 + 1))
    alpha = alpha.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: int(min(v * strength, 255)))
    dark = Image.new("RGBA", canvas.size, (14, 7, 3, 0))
    dark.putalpha(alpha)
    canvas.alpha_composite(dark)


def put(canvas, picture, center, blur=9, strength=0.9, drop=(0, 7), outline=2):
    at = (center[0] - picture.width / 2, center[1] - picture.height / 2)
    shadow(canvas, picture, at, blur, strength, drop)
    if outline:
        shadow(canvas, picture, at, 0.8, 1.0, grow=outline)
    layer = Image.new("RGBA", canvas.size)
    layer.paste(picture, (round(at[0]), round(at[1])))
    canvas.alpha_composite(layer)


def depth(mask, reach):
    """How far each pixel lies inside the shape, up to `reach` pixels."""
    inside = np.asarray(mask).astype(float) / 255
    far = float(reach * reach)
    column = np.where(inside > 0.5, far, 0.0)
    for sweep in (1, -1):
        rows = column[::sweep]
        run = np.zeros(rows.shape[1])
        for y in range(rows.shape[0]):
            run = np.where(rows[y] > 0, run + 1, 0)
            rows[y] = np.minimum(rows[y], np.minimum(run, reach) ** 2)
    best = column.copy()
    for dx in range(1, reach + 1):
        for way in (dx, -dx):
            best = np.minimum(best, np.roll(column, way, axis=1) + dx * dx)
    return np.sqrt(best)


def gold(mask, reach, grain, steep=1.0, height=None):
    """The shape as raised, chiseled gold, lit from the upper left like the paintings."""
    h = depth(mask, reach) if height is None else height
    for axis in (0, 1, 0, 1):  # soften the creases a little
        h = (np.roll(h, 1, axis) + 2 * h + np.roll(h, -1, axis)) / 4
    gy, gx = np.gradient(h * steep)
    length = np.sqrt(gx * gx + gy * gy + 1)
    light = np.array([-0.42, -0.72, 0.55])
    light /= np.linalg.norm(light)
    lit = (-gx * light[0] - gy * light[1] + light[2]) / length
    y = np.linspace(0, 1, h.shape[0])[:, None]
    tone = 0.22 + 0.66 * lit + 0.16 * (0.5 - y) + grain[: h.shape[0], : h.shape[1]] * 0.09
    tone += np.clip(lit - 0.86, 0, 1) * 2.2
    tone += 0.22 * np.clip(1 - np.asarray(depth(mask, 6)) / 5.0, 0, 1) * (lit > 0.72)  # a bright upper edge
    tone = np.clip(tone, 0, 1)
    out = np.zeros(h.shape + (4,), "uint8")
    for c in range(3):
        out[..., c] = np.interp(tone, [s for s, _ in GOLD], [v[c] for _, v in GOLD])
    out[..., 3] = np.asarray(mask)
    return Image.fromarray(out)


def painted_grain(size):
    """Soft brush marks and wear, -1 to 1, so that the gold is not perfectly smooth."""
    random = np.random.default_rng(782)
    total = np.zeros((size[1], size[0]))
    for cell, weight in ((90, 1.0), (34, 0.7), (11, 0.35)):
        noise = random.integers(0, 256, (size[1] // cell + 2, size[0] // cell + 2)).astype("uint8")
        total += weight * (np.asarray(Image.fromarray(noise).resize(size, Image.BICUBIC)).astype(float) - 128)
    return np.clip(total / (total.std() * 2.5), -1, 1)


def sword():
    art = painting(SWORD)
    hilt = polygon(art.size, traced([(462, 250), (512, 174), (560, 218), (610, 232), (630, 200), (668, 205), (770, 115),
        (770, 45), (860, 20), (895, 50), (890, 115), (840, 140), (800, 150), (715, 270), (700, 290), (740, 335), (806, 352),
        (790, 400), (738, 430), (744, 392), (715, 358), (660, 336), (620, 395), (600, 380), (528, 412), (524, 346),
        (515, 330), (556, 300), (556, 268), (510, 246)]))
    blade = polygon(art.size, [(728, 445), (705, 461), (620, 563), (540, 651), (465, 730), (390, 806), (331, 876), (283, 930),
        (229, 989), (182, 1042), (142, 1095), (108, 1150), (76, 1212), (135, 1170), (202, 1122), (290, 1046), (405, 934),
        (539, 798), (674, 663), (825, 516), (836, 445)])
    art.putalpha(ImageChops.lighter(solid(art, hilt, 70), blade).filter(ImageFilter.GaussianBlur(1.0)))
    return trimmed(art)


def upright(picture):
    """The shield was painted slightly turned; a shear sets its point under its peak."""
    slope = -46 / 856
    return picture.transform(picture.size, Image.AFFINE, (1, slope, 32, 0, 1, 0), Image.BICUBIC)


def shield():
    art = painting(SHIELD)
    around = polygon(art.size, traced([(470, 23), (735, 147), (722, 300), (690, 430), (630, 560), (560, 690), (480, 805),
        (425, 884), (365, 790), (290, 670), (235, 540), (200, 400), (190, 280), (207, 142)]))
    body = solid(art, around, 60).filter(ImageFilter.GaussianBlur(1.0))
    field = polygon(art.size, traced([(467, 68), (692, 173), (687, 290), (660, 400), (607, 522), (545, 640), (480, 742),
        (425, 815), (360, 728), (302, 628), (255, 510), (231, 395), (226, 280), (234, 164)]))
    enamel = painting(PLATE).crop((130, 200, 1850, 590)).resize((art.width * 2, art.height), Image.LANCZOS)
    enamel = tuned(enamel.crop((0, 0) + art.size).convert("RGBA"), 1.5, 2, 1.05)
    # Lit in the middle, with the rim's shadow around the edge.
    a = np.asarray(enamel).astype(float)
    y, x = np.mgrid[0:art.height, 0:art.width]
    glow = np.exp(-(((x - 600) / 330.0) ** 2 + ((y - 480) / 430.0) ** 2))
    soft = np.asarray(field.filter(ImageFilter.GaussianBlur(26))).astype(float) / 255
    a[..., :3] = np.clip(a[..., :3] * ((0.55 + 1.05 * glow) * np.clip(soft * 1.5 - 0.5, 0.12, 1))[..., None], 0, 255)
    art = Image.composite(Image.fromarray(a.astype("uint8")), art, field.filter(ImageFilter.GaussianBlur(0.8)))
    art.putalpha(body)
    return trimmed(upright(art))


def lettering(text, size, grain, track=0):
    fine = 2
    font = ImageFont.truetype(str(ROOT / "assets/fonts/pirata-one.ttf"), size * fine)
    width = int(sum(font.getlength(c) + track * fine for c in text)) + 80 * fine
    mask = Image.new("L", (width, int(size * 1.5) * fine), 0)
    draw = ImageDraw.Draw(mask)
    x = 40 * fine
    for index, letter in enumerate(text):
        draw.text((x, size * 1.1 * fine), letter, font=font, fill=255, anchor="ls")
        x += font.getlength(text[index:index + 2]) - font.getlength(text[index + 1:index + 2]) + track * fine
    face = gold(mask, 30, grain, 1.0)
    return trimmed(face).resize([round(v / fine) for v in trimmed(face).size], Image.LANCZOS)


def crest(grain):
    canvas = Image.new("RGBA", CREST)
    middle = CREST[0] / 2
    blade = fit(sword(), 560)
    for way in (1, -1):
        one = blade if way == 1 else blade.transpose(Image.FLIP_LEFT_RIGHT)
        put(canvas, one, (middle + way * 28, 338), outline=2)
    guard = fit(shield(), 372)
    put(canvas, guard, (middle, 372), blur=14, outline=3)
    raven = tuned(fit(trimmed(painting(RAVEN)), 204), 1.35, 10, 1.1)
    put(canvas, raven, (middle - 2, 384), blur=8, outline=2)
    top = fit(trimmed(painting(CROWN)), 292)
    put(canvas, tuned(top, 1.04), (middle, 130), blur=12, outline=2)
    for text, size, bottom, track in [("Warlords", 226, 700, 2), ("of the Last Crown", 122, 838, 1)]:
        words = lettering(text, size, grain, track)
        if words.width > CREST[0] - 40:
            words = fit(words, CREST[0] - 40)
        at = (middle, bottom - words.height / 2)
        put(canvas, words, at, blur=14, strength=1.5, drop=(0, 8), outline=0)
        put(canvas, words, at, blur=3, strength=1.6, drop=(0, 3), outline=5)
    canvas.save(OUT / "title-crest.png", optimize=True)


if __name__ == "__main__":
    crest(painted_grain((2200, 720)))
