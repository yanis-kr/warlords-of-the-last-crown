"""Draw objects/ancient_tome.png: an old open book on a low stone for the map (#892). Drawn in code, no source image or prompt.

    python tools/raven_crown/build_ancient_tome.py assets/raven_crown/objects/ancient_tome.png
"""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 1024
RIM = (44, 26, 16, 255)


def shaded(canvas, points, light, dark, rim=12):
    """A filled shape, lighter at the upper left, with a dark rim as on the other map objects."""
    draw = ImageDraw.Draw(canvas)
    draw.line(points + points[:2], fill=RIM, width=rim * 2, joint="curve")
    mask = Image.new("L", canvas.size, 0)
    ImageDraw.Draw(mask).polygon(points, fill=255)
    left, top, right, bottom = mask.getbbox()
    ramp = Image.new("L", (2, 2))
    ramp.putdata([0, 110, 130, 255])
    ramp = ramp.resize((right - left, bottom - top), Image.BICUBIC)
    fill = Image.composite(Image.new("RGBA", ramp.size, dark), Image.new("RGBA", ramp.size, light), ramp)
    canvas.paste(fill, (left, top), mask.crop((left, top, right, bottom)))


def page_edge(side, y, bow):
    """The curved upper or lower edge of one page, from the spine outward."""
    return [(512 + side * (14 + 356 * t), y - bow * math.sin(math.pi * min(1.0, t * 1.15)) + 46 * t) for t in
            [step / 24 for step in range(25)]]


def main(target):
    random.seed(892)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    # A low mossy stone carries the book.
    shaded(canvas, [(236, 700), (330, 640), (700, 640), (792, 700), (830, 830), (730, 890), (290, 890), (196, 830)],
           (156, 160, 156, 255), (84, 88, 92, 255), 13)
    shaded(canvas, [(252, 706), (336, 654), (694, 654), (776, 706), (690, 746), (340, 746)],
           (190, 194, 186, 255), (130, 134, 132, 255), 3)
    draw = ImageDraw.Draw(canvas)
    draw.line([(420, 890), (440, 830), (410, 780)], fill=(62, 64, 68, 255), width=9)
    draw.line([(660, 760), (690, 810), (672, 850)], fill=(62, 64, 68, 255), width=9)
    for x, y, r in [(250, 830, 34), (300, 862, 28), (742, 850, 32), (790, 806, 24)]:
        draw.ellipse([x - r, y - r * 0.7, x + r, y + r * 0.7], fill=(96, 128, 62, 255))
    # Cover with gold corners.
    cover = [(512, 742), (112, 700), (150, 300), (512, 352), (874, 300), (912, 700)]
    shaded(canvas, cover, (150, 52, 62, 255), (78, 22, 40, 255), 14)
    for corner in ([(112, 700), (206, 710), (122, 600)], [(912, 700), (818, 710), (902, 600)],
                   [(150, 300), (232, 312), (142, 388)], [(874, 300), (792, 312), (882, 388)]):
        shaded(canvas, corner, (255, 224, 116, 255), (198, 130, 34, 255), 5)
    # The stack of pages, then the open pages on top.
    for side in (-1, 1):
        for depth in range(5, -1, -1):
            top, low = page_edge(side, 356 - depth * -7, 74), page_edge(side, 672 + depth * 8, 60)
            tone = 1.0 - depth * 0.055
            light = tuple(int(c * tone) for c in (255, 246, 214)) + (255,)
            dark = tuple(int(c * tone) for c in (222, 196, 142)) + (255,)
            shaded(canvas, top + low[::-1], light, dark, 5 if depth else 4)
    draw = ImageDraw.Draw(canvas)
    for side in (-1, 1):
        for row in range(5):
            y = 430 + row * 46
            line = [(x, height) for x, height in page_edge(side, y, 68)][4:21 - random.randint(0, 4)]
            if side < 0 and row < 3:
                line = line[:5]
            draw.line(line, fill=(112, 78, 52, 255), width=13, joint="curve")
    # A crowned sun on the left page.
    cx, cy = 292, 432
    for step in range(12):
        angle = step * math.pi / 6
        draw.line([(cx + 50 * math.cos(angle), cy + 50 * math.sin(angle)), (cx + 82 * math.cos(angle), cy + 82 * math.sin(angle))],
                  fill=(196, 126, 30, 255), width=14)
    draw.ellipse([cx - 44, cy - 44, cx + 44, cy + 44], fill=(240, 184, 58, 255), outline=(150, 88, 20, 255), width=8)
    draw.line([(512, 372), (512, 716)], fill=(120, 84, 54, 255), width=12)
    # Ribbon.
    shaded(canvas, [(498, 690), (530, 690), (540, 830), (516, 806), (488, 830)], (92, 156, 222, 255), (34, 74, 146, 255), 7)
    # A soft glow of learning above the pages, inside a clear silhouette.
    glow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse([372, 330, 652, 560], fill=(255, 236, 150, 120))
    glow = glow.filter(ImageFilter.GaussianBlur(46))
    glow.putalpha(ImageChops.multiply(glow.getchannel("A"), canvas.getchannel("A")))
    canvas.alpha_composite(glow)
    draw = ImageDraw.Draw(canvas)
    for x, y, r in [(512, 236, 62), (636, 182, 36), (398, 170, 32)]:
        star = [(x, y - r), (x + r * 0.2, y - r * 0.2), (x + r, y), (x + r * 0.2, y + r * 0.2), (x, y + r),
                (x - r * 0.2, y + r * 0.2), (x - r, y), (x - r * 0.2, y - r * 0.2)]
        draw.line(star + star[:2], fill=(150, 92, 20, 255), width=14, joint="curve")
        draw.polygon(star, fill=(255, 236, 140, 255))
    canvas = canvas.crop(canvas.getbbox())
    scale = 118 / max(canvas.size)
    small = canvas.resize((round(canvas.width * scale), round(canvas.height * scale)), Image.LANCZOS)
    result = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    result.alpha_composite(small, ((128 - small.width) // 2, (128 - small.height) // 2))
    result.save(target, optimize=True)


if __name__ == "__main__":
    main(sys.argv[1])
