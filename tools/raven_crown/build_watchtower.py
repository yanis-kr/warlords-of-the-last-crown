"""Original Watchtower art. Run from the repository root with Pillow, no source artwork."""
from pathlib import Path
from random import Random
from math import sin, cos, pi
from PIL import Image, ImageDraw

S = 6
ROOT = Path("assets/raven_crown/objects")
ink = "#231d1b"


def draw_tower(island):
    rng = Random(755)
    im = Image.new("RGBA", (128*S, 128*S))
    d = ImageDraw.Draw(im)

    def shape(points, color, outline=ink, width=1):
        xy = [(round(x*S), round(y*S)) for x, y in points]
        d.polygon(xy, color)
        if outline:
            d.line(xy + xy[:1], outline, round(width*S), joint="curve")

    def rect(x, y, w, h, color, edge=None, width=1):
        shape([(x,y), (x+w,y), (x+w,y+h), (x,y+h)], color, edge, width)

    def tone(light):
        return tuple(max(0, min(255, round(t*light))) for t in (183, 166, 138))

    def oval(x,y,w,h,color,edge=None):
        d.ellipse(((x-w)*S,(y-h)*S,(x+w)*S,(y+h)*S), color, edge, S)

    def course(y, radius, height, stagger, light):
        # Cylindrical courses, lit from the upper left.
        def at(a, z):
            return (64+radius*sin(a), y+z+radius*.19*cos(a))
        angles = [-pi/2] + [(i+.5*stagger)*pi/8 for i in range(-4+int(not stagger),4)] + [pi/2]
        for a,b in zip(angles,angles[1:]):
            k = light*(.71+.34*cos((a+b)/2+.68)+rng.uniform(-.11,.09))
            shape([at(a,0),at(b,0),at(b,height),at(a,height)],tone(k),ink,.55)
            shape([at(a,.4),at(b,.4),at(b,1),at(a,1.35)],tone(k*1.32),None)

    oval(65,104,48,16,(17,16,10,115))
    if island:
        for i in range(3):
            course(99+i*4,42,4,i%2,.75)
        oval(64,99,42,8,tone(.93),ink)
        for x in (28,36,92,100):
            rect(x-2,97,4,12,"#60452f",ink)
            oval(x,97,2,1,"#e7bc78",ink)
    else:
        for i in range(17):
            x=23+i*5
            y=99+rng.randrange(9)
            t=y-rng.randrange(5,18)
            shape([(x-6,y+4),(x-3,t+4),(x+3,t),(x+9,y),(x+4,y+6)],"#514d47")
            shape([(x-6,y+4),(x-3,t+4),(x+3,t),(x,y)],"#ada597",None)
    for i in range(11):
        course(42+5*i,20+max(0,i-5)*1.15,5,i%2,1)
    for y,r in [(94,27),(98,29),(70,23),(43,22),(39,25),(35,28)]:
        course(y,r,4,1,1.12)
    # Arched iron-banded oak door and stone voussoirs.
    for r,color in [(10,ink),(8,tone(1.2)),(6,ink),(5,"#583621")]:
        oval(61,89,r,r,color)
        rect(61-r,89,2*r,14,color)
    for x in (58,61,64):
        rect(x,86,.65,17,ink)
    for y in (92,99):
        rect(56,y,10,1.5,ink)
        oval(64,y+.6,.7,.7,"#dfaf6e")
    for i in range(3):
        rect(51-i*2,103+i*3,20+i*4,3,tone(1-.16*i),ink,.7)
    for x in (49,62,77):
        rect(x-2,53,5,11,tone(1.21))
        rect(x-2,52,4,11,ink)
        rect(x-1,54,1,6,"#ffb844")
    oval(64,35,28,6,"#3d302b",ink)
    for x in (42,54,66,78):
        rect(x-3,24,8,9,tone(.75),ink)
    rect(63,4,2,31,"#bf8943",ink,.6)
    oval(64,4,2,2,"#ffdf85",ink)
    course(32,28,6,0,.92)
    for i,x in enumerate((36,48,61,74,85)):
        y=25+(3-abs(2-i))*1.6
        rect(x,y,7,8,tone(1.15-.13*i),ink)
        rect(x,y,7,1.5,tone(1.28))
    im.resize((128,128),Image.Resampling.LANCZOS).save(ROOT/("watchtower_"+("island" if island else "mountain")+".png"))


if __name__ == "__main__":
    for water in (False,True):
        draw_tower(water)
