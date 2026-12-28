"""Cuts the small crown of the interface out of the approved app icon, so both are the same picture (#872).

Usage: python tools/build-crown-icon.py   (needs Pillow; writes assets/ui/hud-crown.png)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SIZE = 192

source = Image.open(ROOT / "platform/ios/app-icon.png").convert("RGB")
pixels = source.load()
gold = Image.new("L", source.size)
marks = gold.load()
for y in range(260, 812):
    for x in range(source.width):
        red, _green, blue = pixels[x, y]
        front = 700 < y < 797 + 8 * (1 - ((x - 510) / 424) ** 2) and 88 < x < 932  # the dark lower edge of the band
        marks[x, y] = 255 if front or (red - blue > 18 and red > 38) else 0
gold = gold.filter(ImageFilter.MedianFilter(5))
ImageDraw.floodfill(gold, (300, 740), 128)  # the crown, without the sparks around it
crown = gold.point(lambda value: 255 if value == 128 else 0)
ImageDraw.floodfill(crown, (0, 0), 128)  # dark spots inside the crown belong to it
crown = crown.point(lambda value: 0 if value == 128 else 255)
crown = crown.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2))
picture = ImageEnhance.Brightness(source).enhance(1.25)
picture.putalpha(crown)
picture = picture.crop(crown.getbbox())
side = max(picture.size) + 40
square = Image.new("RGBA", (side, side))
square.paste(picture, ((side - picture.width) // 2, (side - picture.height) // 2))
square.resize((SIZE, SIZE), Image.LANCZOS).save(ROOT / "assets/ui/hud-crown.png", optimize=True)
