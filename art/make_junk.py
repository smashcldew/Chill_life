"""產生電線，和 4 個新場景的垃圾圖（24x24）。

用法：python art/make_junk.py <輸出資料夾>
罐子、瓶子、靴子、齒輪是原本的圖，不在這裡。
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

SIZE = 24
LINE = "2b1f36"

RED = "ef8a86 dd5864 b93f56 82273e"
ORANGE = "ffc86a f09a3e cf6c30 8e4228"
YELLOW = "fff0a0 f6cf52 d99c34 946030"
GREEN = "a6e0a8 5fb886 3c8a72 275a58"
BLUE = "a4dcf2 5ca6da 3c74b4 2b4a80"
NAVY = "7c8cc0 52609c 3a4478 282c54"
PURPLE = "c6a0dc 9468ba 684690 442e66"
PINK = "ffc0cc f28aa4 cc5c84 8e3a62"
WHITE = "ffffff ece8e4 c8c6d2 9492ac"
CREAM = "fff6dc f0dcae d0b080 96745a"
STEEL = "e2e8f2 b2bacc 8088a0 545a74"
DARK = "7c8098 565a74 3c3e56 2c2a40"
WOOD = "cc9a66 a06c42 744a32 4c3028"
GOLD = "fff2a4 f4c544 c8842e 84502a"
GLASS = "dcfaf6 a0e2e2 66b6c4 3e7c98"
RUST = "d69470 ac6450 7c4444 503038"


def rgb(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


class Picture:
    def __init__(self):
        self.a = np.zeros((SIZE, SIZE, 4), np.uint8)

    def part(self, ramp, draw, edge=True):
        """一塊東西：左上亮、右下暗。edge 表示和後面的東西之間畫一條深色線。"""
        image = Image.new("L", (SIZE, SIZE))
        draw(ImageDraw.Draw(image))
        mask = np.array(image) > 0
        if edge:
            grown = np.pad(mask, 1)
            near = grown[:-2, 1:-1] | grown[2:, 1:-1] | grown[1:-1, :-2] | grown[1:-1, 2:]
            self.a[near & ~mask & (self.a[..., 3] > 0)] = rgb(LINE)
        ys, xs = np.nonzero(mask)
        colors = [rgb(c) for c in ramp.split()]
        wide, high = max(1, np.ptp(xs)), max(1, np.ptp(ys))
        for x, y in zip(xs, ys):
            value = (x - xs.min()) / wide * .6 + (y - ys.min()) / high * .4
            self.a[y, x] = colors[min(len(colors) - 1, int(value * len(colors)))]
        return self

    def line(self, color, *points, width=1):
        image = Image.fromarray(self.a)
        ImageDraw.Draw(image).line(points, fill=rgb(color), width=width)
        self.a = np.array(image)
        return self

    def box(self, color, *corners):
        image = Image.fromarray(self.a)
        ImageDraw.Draw(image).rectangle(corners, fill=rgb(color))
        self.a = np.array(image)
        return self

    def cut(self, draw):
        image = Image.new("L", (SIZE, SIZE))
        draw(ImageDraw.Draw(image))
        self.a[np.array(image) > 0] = 0
        return self

    def done(self):
        alpha = np.pad(self.a[..., 3] > 0, 1)
        near = alpha[:-2, 1:-1] | alpha[2:, 1:-1] | alpha[1:-1, :-2] | alpha[1:-1, 2:]
        self.a[near & (self.a[..., 3] == 0)] = rgb(LINE)
        return Image.fromarray(self.a)


def rect(*c): return lambda d: d.rectangle(c, fill=1)
def oval(*c): return lambda d: d.ellipse(c, fill=1)
def poly(*p): return lambda d: d.polygon(p, fill=1)
def round_rect(*c, r=3): return lambda d: d.rounded_rectangle(c, r, fill=1)
def ring(*c, w=2): return lambda d: d.ellipse(c, outline=1, width=w)
def path(*p, w=2): return lambda d: d.line(p, fill=1, width=w, joint="curve")
def arc(*c, a=180, b=360, w=2): return lambda d: d.arc(c, a, b, fill=1, width=w)


# ---- 小屋湖畔 ----
def wire(p):
    p.part(ORANGE, ring(1, 2, 16, 17, w=2))
    p.part(ORANGE, ring(4, 5, 19, 19, w=2))
    p.part(ORANGE, path((12, 18), (14, 20), (17, 20), w=2))
    p.part(DARK, rect(7, 2, 10, 7))
    p.part(STEEL, rect(16, 17, 19, 22))
    p.box("e2e8f2", 21, 18, 22, 18).box("e2e8f2", 21, 21, 22, 21).box("b2bacc", 20, 18, 20, 21)


# ---- 珊瑚海灣 ----
def float_ball(p):
    p.part(CREAM, ring(8, 1, 14, 7, w=2))
    p.part(GREEN, oval(2, 4, 21, 22))
    for draw in (((3, 9), (16, 21)), ((8, 5), (20, 16)), ((15, 5), (3, 16)), ((20, 9), (7, 21))):
        p.line("f0dcae", *draw)
    p.box("ffffff", 6, 8, 7, 9).box("dcfaf6", 8, 7, 8, 7)


def snorkel(p):
    p.part(ORANGE, path((20, 1), (20, 17), (17, 20), (13, 20), w=3))
    p.part(DARK, round_rect(1, 6, 17, 17, r=4))
    p.part(GLASS, round_rect(3, 8, 15, 14, r=2), edge=False)
    p.part(DARK, poly((9, 12), (7, 17), (11, 17)), edge=False)
    p.line("ffffff", (5, 11), (7, 9))


def camera(p):
    p.part(STEEL, rect(7, 3, 15, 7)).part(DARK, rect(3, 5, 6, 7))
    p.part(CREAM, round_rect(1, 7, 22, 20, r=2))
    p.part(RUST, rect(1, 12, 22, 17), edge=False)
    p.part(STEEL, oval(6, 8, 17, 19)).part(NAVY, oval(8, 10, 15, 17))
    p.box("dcfaf6", 10, 12, 11, 13).box("dd5864", 19, 9, 20, 10).box("dcfaf6", 9, 4, 13, 5)


def telescope(p):
    p.part(GOLD, poly((1, 17), (4, 21), (9, 17), (6, 13)))
    p.part(WOOD, poly((6, 12), (10, 17), (16, 12), (12, 7)))
    p.part(GOLD, poly((12, 6), (17, 12), (20, 10), (15, 4)))
    p.part(GOLD, poly((15, 2), (21, 10), (22, 8), (17, 1)))
    p.line("dcfaf6", (19, 3), (22, 7)).line("cc9a66", (8, 12), (12, 9))


# ---- 極光海岸 ----
def thermos(p):
    p.part(STEEL, round_rect(7, 1, 16, 6, r=1))
    p.part(GREEN, round_rect(5, 6, 18, 22, r=2))
    p.part(STEEL, rect(5, 18, 18, 19), edge=False)
    p.part(CREAM, rect(5, 10, 18, 13), edge=False)
    p.line("dd5864", (5, 12), (8, 10), (11, 12), (14, 10), (17, 12))
    p.line("a6e0a8", (7, 8), (7, 9)).line("a6e0a8", (7, 15), (7, 16))


def flashlight(p):
    p.part(NAVY, rect(8, 8, 22, 15))
    p.line("282c54", (12, 9), (12, 14)).line("282c54", (19, 9), (19, 14)).line("282c54", (21, 9), (21, 14))
    p.part(DARK, poly((8, 8), (8, 15), (3, 19), (3, 4)))
    p.part(YELLOW, rect(1, 4, 2, 19)).box("ffffff", 1, 6, 1, 11)
    p.box("dd5864", 14, 7, 16, 8)


def bell(p):
    p.part(RED, poly((12, 5), (2, 1), (3, 9))).part(RED, poly((11, 5), (21, 1), (20, 9)))
    p.part(GOLD, oval(4, 6, 19, 21))
    p.part(RED, rect(10, 3, 13, 7))
    p.line("84502a", (6, 15), (17, 15)).box(LINE, 8, 17, 9, 18).box(LINE, 14, 17, 15, 18).line(LINE, (9, 18), (14, 18))
    p.box("ffffff", 8, 9, 9, 10)


def watch(p):
    p.part(GOLD, path((12, 4), (17, 1), (21, 4), (22, 9), w=1))
    p.part(GOLD, rect(10, 2, 13, 5))
    p.part(GOLD, oval(3, 5, 20, 22)).part(WHITE, oval(6, 8, 17, 19))
    p.line(LINE, (12, 14), (12, 10)).line(LINE, (12, 14), (15, 15))
    for x, y in ((11, 9), (16, 13), (11, 18), (7, 13)):
        p.box("cf6c30", x, y, x, y)


# ---- 冰湖 ----
def shovel(p):
    p.part(WOOD, path((15, 8), (4, 19), w=2))
    p.part(RED, path((1, 17), (6, 22), w=2))
    p.part(BLUE, poly((10, 7), (16, 1), (22, 3), (22, 8), (16, 14)))
    p.line("2b4a80", (14, 9), (18, 5)).line("dcfaf6", (12, 7), (16, 3))
    p.part(WHITE, poly((18, 1), (22, 2), (22, 6)), edge=False)


def radio(p):
    p.part(STEEL, path((16, 7), (21, 1), w=1))
    p.part(WOOD, arc(5, 2, 15, 12, w=1))
    p.part(ORANGE, round_rect(1, 7, 22, 21, r=2))
    p.part(DARK, oval(3, 10, 11, 18))
    p.box("8088a0", 5, 12, 5, 12).box("8088a0", 7, 12, 7, 12).box("8088a0", 6, 14, 6, 14).box("8088a0", 8, 14, 8, 14).box("8088a0", 7, 16, 7, 16)
    p.part(CREAM, rect(13, 10, 20, 13)).line("dd5864", (17, 10), (17, 13))
    p.part(STEEL, rect(13, 16, 15, 18)).part(STEEL, rect(18, 16, 20, 18))


def trophy(p):
    p.part(GOLD, ring(1, 3, 9, 11, w=2)).part(GOLD, ring(14, 3, 22, 11, w=2))
    p.part(GOLD, lambda d: (d.rectangle((6, 2, 17, 8), fill=1), d.ellipse((6, 2, 17, 15), fill=1)))
    p.part(GOLD, rect(10, 15, 13, 18), edge=False)
    p.part(WOOD, rect(6, 18, 17, 22)).box("fff2a4", 9, 20, 14, 20)
    p.box("ffffff", 8, 4, 8, 9)
    for x, y in ((12, 5), (11, 7), (12, 7), (13, 7), (12, 8), (11, 9), (13, 9)):
        p.box("84502a", x, y, x, y)


# ---- 沉船深海 ----
def barrel(p):
    p.part(WOOD, lambda d: (d.rectangle((5, 2, 18, 21), fill=1), d.ellipse((2, 1, 21, 22), fill=1)))
    for x in (8, 12, 16):
        p.line("4c3028", (x, 2), (x, 21))
    p.part(STEEL, rect(3, 5, 20, 7)).part(STEEL, rect(3, 16, 20, 18))
    p.cut(rect(0, 5, 2, 7)).box(LINE, 10, 10, 14, 13).box(LINE, 11, 9, 12, 14)
    p.box("5fb886", 5, 3, 7, 4).box("3c8a72", 15, 19, 17, 20).box("5fb886", 4, 12, 5, 13)


def anchor(p):
    p.part(RUST, ring(8, 1, 15, 8, w=2))
    p.part(RUST, arc(2, 5, 21, 22, a=0, b=180, w=3))
    p.part(RUST, poly((1, 11), (1, 17), (6, 15))).part(RUST, poly((22, 11), (22, 17), (17, 15)))
    p.part(RUST, rect(10, 7, 13, 21), edge=False).part(RUST, rect(6, 9, 17, 11), edge=False)
    p.line("e8b898", (10, 8), (10, 18)).box("5fb886", 12, 14, 13, 16).box("5fb886", 4, 17, 5, 18)


def helmet(p):
    p.part(GOLD, round_rect(2, 17, 21, 22, r=2))
    p.part(GOLD, oval(3, 1, 20, 19))
    p.part(WOOD, oval(6, 5, 17, 16)).part(GLASS, oval(8, 7, 15, 14))
    p.line("84502a", (12, 7), (12, 14)).line("84502a", (8, 11), (15, 11)).box("ffffff", 9, 9, 10, 9)
    for x in (4, 9, 14, 19):
        p.box("84502a", x, 20, x, 20)
    p.box("5fb886", 16, 3, 17, 4)


def chest(p):
    p.part(WOOD, lambda d: (d.pieslice((1, 2, 22, 20), 180, 360, fill=1)))
    p.part(GOLD, lambda d: (d.ellipse((4, 7, 10, 13), fill=1), d.ellipse((9, 6, 15, 12), fill=1), d.ellipse((14, 7, 20, 13), fill=1)))
    p.box("a4dcf2", 7, 8, 8, 9).box("dd5864", 16, 8, 17, 9).box("ffffff", 11, 8, 11, 8)
    p.part(WOOD, rect(1, 12, 22, 22))
    p.part(GOLD, rect(1, 12, 3, 22), edge=False).part(GOLD, rect(20, 12, 22, 22), edge=False)
    p.line("4c3028", (4, 17), (19, 17)).part(GOLD, rect(9, 11, 14, 17)).box(LINE, 11, 13, 12, 15)


ALL = {
    "wire": wire,
    "float": float_ball, "snorkel": snorkel, "camera": camera, "telescope": telescope,
    "thermos": thermos, "flashlight": flashlight, "bell": bell, "watch": watch,
    "shovel": shovel, "radio": radio, "trophy": trophy,
    "barrel": barrel, "anchor": anchor, "helmet": helmet, "chest": chest,
}

if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for name, paint in ALL.items():
        picture = Picture()
        paint(picture)
        picture.done().save(os.path.join(sys.argv[1], "junk_%s.png" % name))
