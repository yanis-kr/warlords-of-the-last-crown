"""Draw the small scenery of open land and the leafy groves of the forests (#750). Drawn in code, no source image or prompt.

    python tools/raven_crown/build_scenery.py assets/raven_crown/terrain

Nothing here may look like something to pick up or visit, and no single tree is drawn: trees mean forest, which costs movement.
"""
import math
import random
import sys
from PIL import Image, ImageDraw, ImageFilter
N = 512
def blank(): return Image.new("RGBA", (N, N), (0, 0, 0, 0))
def mix(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)
def shadow(img, box, strength=95):
    s = blank(); ImageDraw.Draw(s).ellipse(box, fill=(24, 34, 8, strength)); s = s.filter(ImageFilter.GaussianBlur(12))
    s.alpha_composite(img); return s
def leaf(d, x, y, a, l, w, c):
    dx, dy = math.cos(a), math.sin(a); nx, ny = -dy, dx
    d.polygon([(x, y), (x + dx*l*.45 + nx*w, y + dy*l*.45 + ny*w), (x + dx*l, y + dy*l), (x + dx*l*.45 - nx*w, y + dy*l*.45 - ny*w)], fill=c)
def crown(d, r, cx, cy, rx, ry, dark, light, count, size):
    """Leaves in layers, lit from the upper left."""
    d.ellipse([cx-rx*.93, cy-ry*.93, cx+rx*.93, cy+ry*.93], fill=mix(dark, (0, 0, 0), .35))
    spots = []
    for _ in range(count):
        a, q = r.uniform(0, 2*math.pi), math.sqrt(r.random())
        spots.append((math.cos(a)*q, math.sin(a)*q))
    spots.sort(key=lambda p: -(p[0] + p[1]) + r.uniform(-.5, .5))
    for u, v in spots:
        t = max(0, min(1, .5 - (u*.5 + v*.75)*.62 + r.uniform(-.14, .14)))
        leaf(d, cx+u*rx, cy+v*ry, r.uniform(0, 2*math.pi), size*r.uniform(.8, 1.25), size*.34, mix(dark, light, t))
def bush(r, dark=(38, 70, 22), light=(142, 172, 62)):
    i = blank(); d = ImageDraw.Draw(i)
    for cx, cy, rx, ry in [(180, 320, 100, 80), (335, 325, 105, 78), (255, 265, 112, 95)]: crown(d, r, cx, cy, rx, ry, dark, light, 240, 30)
    return shadow(i, [70, 330, 460, 430])
def broadleaf(r, dark=(28, 60, 20), light=(116, 156, 54)):
    i = blank(); d = ImageDraw.Draw(i)
    d.polygon([(226, 470), (240, 300), (276, 300), (292, 470), (260, 482)], fill=(84, 54, 30, 255)); d.polygon([(230, 468), (242, 300), (255, 300), (250, 476)], fill=(134, 92, 52, 255))
    for cx, cy, rx, ry in [(150, 290, 112, 95), (365, 295, 112, 92), (258, 335, 125, 80), (255, 170, 142, 128)]: crown(d, r, cx, cy, rx, ry, dark, light, 300, 34)
    return shadow(i, [140, 430, 400, 505])
def grass(r, tones, height=190, count=80):
    i = blank(); d = ImageDraw.Draw(i)
    for _ in range(count):
        x = r.gauss(256, 78); y = r.uniform(345, 395); lean = (x-256)*.35 + r.uniform(-35, 35); h = height*r.uniform(.55, 1)*(1 - abs(x-256)/420)
        c = mix(tones[0], tones[1], r.random()); m = (x+lean*.35, y-h*.6)
        d.polygon([(x-6, y), (m[0]-5, m[1]), (x+lean, y-h), (m[0]+5, m[1]), (x+6, y)], fill=c)
    return shadow(i, [110, 350, 410, 420], 70)
def fern(r):
    i = blank(); d = ImageDraw.Draw(i)
    for a in sorted([-2.95, -2.5, -2.1, -1.57, -1.05, -.65, -.2], key=lambda a: -abs(a+1.57)):
        L = r.uniform(170, 205)
        for k in range(15, -1, -1):
            t = k/15; x = 256+math.cos(a)*L*t; y = 385+math.sin(a)*L*t*.95+t*t*55; c = mix((44, 82, 28), (150, 182, 74), t*.6+r.uniform(0, .3)); s = 46*(1-t*.8)
            leaf(d, x, y, a+1.05, s, s*.2, c); leaf(d, x, y, a-1.05, s, s*.2, c)
    return shadow(i, [120, 340, 400, 430], 80)
def stump(r):
    i = blank(); d = ImageDraw.Draw(i)
    d.polygon([(165, 270), (150, 380), (105, 418), (190, 408), (240, 428), (300, 410), (390, 420), (352, 375), (345, 270)], fill=(74, 48, 28, 255))
    for k in range(12): x = 172+k*14.5; d.line([(x, 285), (x+r.uniform(-8, 8), 400)], fill=mix((58, 36, 20), (140, 100, 62), 1-k/11), width=8)
    d.ellipse([158, 222, 352, 318], fill=(82, 54, 32, 255)); d.ellipse([168, 228, 342, 309], fill=(196, 152, 98, 255))
    for q in (.78, .55, .32): d.ellipse([255-87*q, 268-40*q, 255+87*q, 268+40*q], outline=(140, 98, 58, 255), width=5)
    for _ in range(60): leaf(d, r.uniform(150, 230), r.uniform(330, 400), r.uniform(-2.4, -.8), 26, 7, mix((52, 86, 28), (130, 160, 62), r.random()))
    return shadow(i, [95, 370, 430, 445])
def log(r):
    i = blank(); d = ImageDraw.Draw(i)
    d.polygon([(110, 300), (390, 250), (400, 330), (125, 392)], fill=(80, 52, 30, 255))
    for k in range(9): y = 302+k*9.5; d.line([(118, y), (392, y-55+r.uniform(-4, 4))], fill=mix((152, 110, 70), (58, 36, 20), k/8), width=8)
    d.ellipse([84, 296, 152, 396], fill=(70, 44, 26, 255)); d.ellipse([92, 304, 144, 388], fill=(192, 148, 96, 255)); d.ellipse([106, 326, 132, 366], outline=(136, 94, 56, 255), width=5)
    for _ in range(110): x = r.uniform(180, 350); leaf(d, x, 290-(x-110)*.17+r.uniform(-4, 26), r.uniform(-3, 0), 24, 7, mix((52, 86, 28), (138, 168, 66), r.random()))
    return shadow(i, [90, 330, 420, 415])
def reeds(r):
    i = grass(r, ((70, 92, 34), (176, 176, 84)), 270, 60); d = ImageDraw.Draw(i)
    for x, y in [(190, 190), (250, 130), (300, 175), (340, 220)]: d.line([(x, y), (256+(x-256)*.6, 380)], fill=(108, 112, 48, 255), width=6); d.rounded_rectangle([x-10, y-10, x+10, y+62], 10, fill=(96, 58, 30, 255)); d.line([(x-4, y), (x-4, y+50)], fill=(150, 98, 56, 255), width=5)
    return i

def grove(r, trees):
    """Leafy trees that fill a forest square like the fir clusters; the last one stands in front."""
    image = Image.new("RGBA", (768, 768), (0, 0, 0, 0))
    for x, y, size, golden in trees:
        tree = broadleaf(r, (92, 70, 20), (184, 158, 54)) if golden else broadleaf(r)
        image.paste(tree.resize((size, size), Image.LANCZOS), (x, y), tree.resize((size, size), Image.LANCZOS))
    return image


def main(target):
    r = random.Random(750)
    dry = ((96, 104, 34), (214, 192, 96))
    small = {
        "bush-1": bush(r), "bush-2": bush(r, (46, 74, 30), (124, 156, 70)), "gorse-1": bush(r, (70, 78, 22), (206, 176, 62)),
        "tall-grass-1": grass(r, dry), "lush-grass-1": grass(r, ((40, 80, 26), (138, 172, 66)), 150, 100), "fern-1": fern(r),
        "stump-1": stump(r), "log-1": log(r), "reeds-1": reeds(r),
    }
    for name, image in small.items():
        image.resize((128, 128), Image.LANCZOS).save(f"{target}/{name}.png", optimize=True)
    groves = {
        "leaf-1": [(170, -10, 450, False), (-20, 220, 440, False), (330, 290, 460, False)],
        "leaf-2": [(0, 20, 440, False), (340, 40, 430, True), (170, 290, 470, False)],
        "leaf-3": [(310, -10, 450, False), (0, 150, 480, False), (330, 310, 440, False)],
    }
    for name, trees in groves.items():
        grove(r, trees).resize((192, 192), Image.LANCZOS).save(f"{target}/{name}.png", optimize=True)


if __name__ == "__main__":
    main(sys.argv[1])
