"""Draw objects/gold_pile.png: a small heap of coins for the map (#745). Drawn in code, no source image or prompt.

    python tools/raven_crown/build_gold_pile.py assets/raven_crown/objects/gold_pile.png
"""
import math
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SIZE = 1024
RIM = (92, 52, 12, 255)


def gradient(size, light, dark):
    """Light from the upper left, as on the other map objects."""
    ramp = Image.new("L", (2, 2))
    ramp.putdata([0, 110, 130, 255])
    ramp = ramp.resize(size, Image.BICUBIC)
    return Image.composite(Image.new("RGBA", size, dark), Image.new("RGBA", size, light), ramp)


def coin(rx, ry, thick, tone):
    """One coin seen from above at an angle: edge, face, raised rim and a crown-like stamp."""
    pad = 10
    width, height = 2 * (rx + pad), 2 * (ry + pad) + thick
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    face = (pad, pad, pad + 2 * rx, pad + 2 * ry)
    low = (pad, pad + thick, pad + 2 * rx, pad + 2 * ry + thick)

    def shade(color):
        return tuple(min(255, int(part * tone)) for part in color) + (255,)

    draw.ellipse([low[0] - 7, low[1] - 7, low[2] + 7, low[3] + 7], fill=RIM)
    draw.rectangle([face[0] - 7, pad + ry, face[2] + 7, pad + ry + thick], fill=RIM)
    draw.ellipse([face[0] - 7, face[1] - 7, face[2] + 7, face[3] + 7], fill=RIM)
    draw.ellipse(low, fill=shade((176, 112, 24)))
    draw.rectangle([face[0], pad + ry, face[2], pad + ry + thick], fill=shade((176, 112, 24)))
    for notch in range(-9, 10):
        x = pad + rx + int(rx * math.sin(notch / 10 * math.pi / 2))
        y = pad + ry + int(ry * math.cos(notch / 10 * math.pi / 2))
        draw.line([x, y + 4, x, y + thick], fill=shade((122, 72, 14)), width=5)

    def disc(box, light, dark):
        mask = Image.new("L", image.size, 0)
        ImageDraw.Draw(mask).ellipse(box, fill=255)
        image.paste(gradient(image.size, shade(light), shade(dark)), (0, 0), mask)

    disc(face, (255, 236, 140), (214, 142, 34))
    inner = (face[0] + rx * 0.2, face[1] + ry * 0.2, face[2] - rx * 0.2, face[3] - ry * 0.2)
    disc(inner, (206, 134, 32), (250, 204, 84))
    cx, cy = pad + rx, pad + ry
    crown = [(-0.42, 0.3), (-0.5, -0.3), (-0.2, 0.0), (0, -0.46), (0.2, 0.0), (0.5, -0.3), (0.42, 0.3)]
    points = [(cx + x * rx, cy + y * ry) for x, y in crown]
    draw.polygon([(x, y + 5) for x, y in points], fill=shade((140, 84, 16)))
    draw.polygon(points, fill=shade((255, 226, 118)))
    draw.arc([face[0] + 6, face[1] + 5, face[2] - 6, face[3] - 5], 185, 285, fill=(255, 250, 214, 255), width=8)
    return image


def main(target):
    random.seed(745)
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    # From the back and top to the front: a low heap with a few coins fallen beside it.
    heap = []
    for row, (y, count, spread) in enumerate([(700, 5, 250), (640, 4, 190), (570, 3, 130), (500, 2, 70), (435, 1, 0)]):
        for index in range(count):
            offset = 0 if count == 1 else (index / (count - 1) * 2 - 1) * spread
            heap.append((512 + offset + random.randint(-16, 16), y + random.randint(-12, 12) - abs(offset) * 0.12, row))
    for index, (x, y) in enumerate([(300, 790), (425, 815), (560, 825), (700, 800), (180, 770), (835, 775)]):
        heap.append((x, y, 9))
    heap.sort(key=lambda item: (item[2] != 9, item[2] if item[2] != 9 else 0, item[1]))
    front = [item for item in heap if item[2] == 9]
    for x, y, row in [item for item in heap if item[2] != 9] + front:
        size = random.uniform(0.94, 1.08)
        piece = coin(int(150 * size), int(82 * size), 34, random.uniform(0.9, 1.05))
        piece = piece.rotate(random.uniform(-16, 16), Image.BICUBIC, expand=True)
        dark = Image.new("RGBA", piece.size, (52, 28, 6, 150))
        blot = Image.new("RGBA", piece.size, (0, 0, 0, 0))
        blot.paste(dark, (0, 0), piece.getchannel("A"))
        at = (int(x - piece.width / 2), int(y - piece.height / 2))
        shade = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
        shade.paste(blot, (at[0] + 8, at[1] + 20))
        shade = shade.filter(ImageFilter.GaussianBlur(12))
        # Shadows fall on the coins below, not beside the heap.
        shade.putalpha(ImageChops.multiply(shade.getchannel("A"), canvas.getchannel("A")))
        canvas.alpha_composite(shade)
        canvas.alpha_composite(piece, at)
    draw = ImageDraw.Draw(canvas)
    for x, y, r in [(455, 385, 58), (720, 600, 40), (300, 735, 34)]:
        draw.polygon([(x, y - r), (x + r * 0.16, y - r * 0.16), (x + r, y), (x + r * 0.16, y + r * 0.16), (x, y + r),
                      (x - r * 0.16, y + r * 0.16), (x - r, y), (x - r * 0.16, y - r * 0.16)], fill=(255, 253, 232, 255))
    canvas = canvas.crop(canvas.getbbox())
    scale = 118 / max(canvas.size)
    small = canvas.resize((round(canvas.width * scale), round(canvas.height * scale)), Image.LANCZOS)
    result = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    result.alpha_composite(small, ((128 - small.width) // 2, (128 - small.height) // 2))
    result.save(target, optimize=True)


if __name__ == "__main__":
    main(sys.argv[1])
