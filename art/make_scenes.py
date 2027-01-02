"""小屋湖畔以外的 4 個場景背景，拆成會動的圖層。用法：python art/make_scenes.py <輸出資料夾> [場景 id ...]

每個場景輸出（reef 為例）：
  background_reef.png        天空和水下，整張不透明
  background_reef_land.png   遠山、遠處的樹、燈塔、帳篷，不會動
  background_reef_trees.png  一棵一棵的樹，隨風擺動
  background_reef_plants.png 水草，隨水流飄
  background_reef_front.png  岸
  background_reef_grass.png  草葉（只有沉船深海有）
  background_reef_glow.png   燈光，慢慢忽明忽暗（極光海岸、沉船深海）
  background_reef_cloud_N.png
  backdrop_reef.json         上面各樣東西的位置，放到 data/
極光本身不是圖，由 assets/shaders/aurora.gdshader 畫。
小屋湖畔用 make_backdrop.py。
"""
import json
import math
import os
import sys

import scene_kit as kit
from scene_kit import *

OUT = sys.argv[1]


class Scene:
    """收集一個場景的各個圖層，最後一起存檔。"""

    def __init__(self, scene_id):
        self.id = scene_id
        self.land = empty()
        self.front = empty()
        self.glow = empty()
        self.trees = []
        self.plants = []
        self.config = {"clouds": [], "trees": [], "plants": []}

    def add_cloud(self, cx, cy, size, speed, colors):
        picture = grab(cloud, cx, cy, size, colors)
        rows, columns = np.nonzero(picture[..., 3])
        x, y = int(columns.min()), int(rows.min())
        name = "background_%s_cloud_%d.png" % (self.id, len(self.config["clouds"]) + 1)
        store(picture[y:int(rows.max()) + 1, x:int(columns.max()) + 1], OUT, name)
        self.config["clouds"].append({"sprite": name, "x": x, "y": y, "speed": speed})

    def add_tree(self, cx, h, half, paint, *args):
        self.trees.append((cx, GROUND, h, half, grab(paint, *args)))

    def add_weeds(self, spots, colors, base=306):
        for x, h in spots:
            self.plants.append((x, base, h, 5, grab(weed, x, base, h, colors)))

    def add_light(self, rect, seconds, low, phase=0.0):
        """rect 裡的燈光每 seconds 秒亮暗一次，最暗時剩 low。"""
        self.config.setdefault("glows", []).append(
            {"rect": rect, "seconds": seconds, "low": low, "phase": phase})

    def save(self):
        prefix = "background_" + self.id
        store(np.dstack([a, np.full((H, W), 255, np.uint8)]), OUT, prefix + ".png")
        store(self.land[:128], OUT, prefix + "_land.png")
        store(self.front[:129], OUT, prefix + "_front.png")
        for name, items in (("trees", self.trees), ("plants", self.plants)):
            if items:
                sheet, boxes = pack(items)
                store(sheet, OUT, "%s_%s.png" % (prefix, name))
                self.config[name] = boxes
        if "glows" in self.config:
            store(self.glow, OUT, prefix + "_glow.png")
        with open(os.path.join(OUT, "backdrop_%s.json" % self.id), "w") as file:
            json.dump(self.config, file, separators=(",", ":"))


def blend(layer, mask, color, alpha):
    """把有透明度的光疊進 layer，取比較亮的。alpha 是 0 到 1 的陣列，分成幾階才像像素畫。"""
    steps = np.floor(np.clip(alpha, 0, 1) * 8 + BAYER[yy % 4, xx % 4]) / 8
    value = (np.clip(steps, 0, 1) * 255).astype(np.uint8)
    mask = mask & (value > layer[..., 3])
    layer[mask, :3] = color
    layer[mask, 3] = value[mask]


# ---- 珊瑚海灣 ----

def palm(cx, top, lean):
    """椰子樹：彎彎的樹幹，往四周垂下的羽狀葉。"""
    bark = hexes("6a4438 8a5c44 b07c54 cc9c6c")
    for y in range(top, GROUND):
        x = cx + round(lean * ((GROUND - y) / (GROUND - top)) ** 2)
        for q in range(-3, 4):
            shade = (1 if q > 0 else 2 if q == 0 else 3) - (y % 5 == 0)
            dot(x + q, y, INK if abs(q) == 3 else bark[max(0, shade)])
    head_x, head_y = cx + lean, top + 1
    green = hexes("1c6a58 2a8a5c 4cb068 86d278")
    image = Image.new("RGBA", (W, H))
    draw = ImageDraw.Draw(image)
    for angle, length, droop in ((192, 21, 22), (168, 29, 17), (142, 29, 12), (108, 20, 8), (72, 20, 8), (38, 29, 12), (12, 29, 17), (-12, 21, 22)):
        points = []
        for i in range(length + 1):
            t = i / length
            points.append((head_x + math.cos(math.radians(angle)) * i,
                           head_y - math.sin(math.radians(angle)) * i + droop * t * t))
        for i, (x, y) in enumerate(points[2:], 2):
            leaf = round(7 * math.sin(math.pi * min(1, (i + 2) / (length + 1))) ** .7)
            if i % 2 == 0:
                draw.line([x, y, x - (1 if angle < 90 else -1) * 2, y + leaf], fill=green[1 if i % 4 else 0] + (255,))
            draw.line([x, y + 1, x, y + max(1, leaf - 3)], fill=green[2 if i % 3 else 1] + (255,))
            draw.point((x, y), fill=green[3] + (255,))
    stamp(outlined(image))
    for dx, dy in ((-3, 3), (2, 4), (-1, 6)):
        for py in range(4):
            for px in range(4):
                if (px, py) not in ((0, 0), (3, 0), (0, 3), (3, 3)):
                    dot(head_x + dx + px, head_y + dy + py, (176, 120, 72) if px + py < 3 else (112, 70, 54))


def coral(x, base, h, color):
    """枝狀珊瑚：從底部分叉，每枝有亮面、暗面和圓頂。"""
    image = Image.new("RGBA", (W, H))
    draw = ImageDraw.Draw(image)
    dark = tuple(int(v * .68) for v in color) + (255,)
    light = tuple(int(v + (255 - v) * .45) for v in color) + (255,)
    color += (255,)

    def limb(x0, y0, x1, y1, width, splits):
        draw.line([x0, y0, x1, y1], fill=dark, width=width + 1)
        draw.line([x0 - 1, y0, x1 - 1, y1], fill=color, width=max(1, width - 1))
        draw.line([x0 - width // 2, y0, x1 - width // 2, y1], fill=light)
        draw.ellipse([x1 - 2, y1 - 2, x1 + 2, y1 + 2], fill=color)
        draw.point([(x1 - 1, y1 - 2), (x1, y1 - 2), (x1 - 1, y1 - 1)], fill=light)
        if splits:
            mx, my, side = (x0 + x1) // 2, (y0 + y1) // 2, 1 if x1 >= x else -1
            limb(mx, my, mx + side * int(h * .2), my - int(h * .24), max(1, width - 1), False)

    for dx, t in ((-.5, .62), (-.24, .86), (.02, 1), (.27, .84), (.52, .6)):
        limb(x, base - 3, x + int(dx * h), base - int(h * t), 3, h > 28)
    draw.rectangle([x - 3, base - 6, x + 3, base + 3], fill=color)
    draw.line([x - 3, base - 6, x - 3, base + 3], fill=light)
    draw.line([x + 3, base - 6, x + 3, base + 3], fill=dark)
    stamp(outlined(image))


def brain_coral(cx, base, r, colors):
    """圓圓的腦珊瑚。"""
    image = Image.new("RGBA", (W, H))
    for y in range(base - r, base + 3):
        for x in range(cx - int(r * 1.4), cx + int(r * 1.4) + 1):
            d = math.hypot((x - cx) / 1.4, y - base) / r
            if d < 1 and 0 <= x < W:
                groove = math.sin((x - cx) * .9 + 2.2 * math.sin(y * .5)) > .35
                v = .5 + (base - y) / r * .4 - (x - cx) / r * .18 - (.32 if groove else 0)
                image.putpixel((x, y), pick(colors, v) + (255,))
    stamp(outlined(image))


def islands():
    for cx, h, half in ((346, 22, 46), (388, 14, 34)):
        for x in range(cx - half, cx + half):
            t = h * math.sqrt(1 - ((x - cx) / half) ** 2) * (1 + .12 * math.sin(x * .5))
            for y in range(int(110 - t), 110):
                v = .35 + (110 - y) / h * .5 - (x - cx) / half * .2 + Random.one.uniform(-.2, .2)
                dot(x, y, pick(hexes("2a7c86 34908e 46a494 68bc9c"), v))


def shells():
    for x, text in ((152, "f08aa0"), (116, "fff4e0"), (290, "f6b060"), (404, "f08aa0")):
        color = hexes(text)[0]
        a[113, x:x + 3] = color
        a[114, x - 1:x + 4] = color
        a[115, x:x + 3] = tuple(int(v * .75) for v in color)


def reef():
    reset(11)
    scene = Scene("reef")
    R = kit.Random.one
    ramp(0, 92, hexes("58c2e6 6accea 80d6ec 9ae0ee b8eaf0 d6f4f0"))
    ramp(92, 112, hexes("3aa8c4 46b6cc 5cc6d4 7cd6da"))
    for _ in range(50):
        x, y = R.randrange(W - 8), R.randrange(93, 111)
        a[y, x:x + R.randint(3, 8)] = hexes("a6e8e6")[0]
    white = hexes("ced6d6 e8eae0 faf4e4 fffef4")
    scene.add_cloud(188, 42, .95, 2.4, white)
    scene.add_cloud(408, 50, .75, 1.9, white)
    scene.add_cloud(60, 64, .5, 1.3, white)
    # 海面的波光一閃一閃
    scene.config["twinkles"] = {"color": "e8fffa", "low": 0.0, "spots": [
        [R.randrange(W - 6), R.randrange(93, 110), R.randint(3, 6), 1] for _ in range(46)]}
    put(scene.land, grab(islands))
    for cx, top, lean in ((158, 60, 8), (424, 46, -10), (456, 62, 8)):
        h = GROUND - top + 20
        scene.add_tree(cx, h, 42, palm, cx, top, lean)
    sand = hexes("b98c58 d2a86c e6c486 f4dc9e fdeec0")
    put(scene.front, grab(shore, sand, hexes("8a6648 b48a5c cda470 e0be88 f0d6a4"), False))
    put(scene.front, grab(shells))
    ramp(128, H, hexes("40ccd0 34bccb 2caac4 2698b8 2086aa 1c749a 18648a"))
    rays([(40, 26), (120, 12), (210, 32), (300, 14), (390, 28)], [18, 24, 18])
    rock(hill(268, 12, 3), hexes("1f7898 2484a0 2b90a8 389eb0"), 3)
    rock(hill(284, 8, 8), hexes("b08c60 c8a474 dcbc88 eed29e fae6ba"), 6)
    for y in range(292, H):
        for x in range(W):
            if (y + int(3 * math.sin(x / 17 + y * .3))) % 7 == 0 and R.random() < .8:
                a[y, x] = hexes("b89464")[0]
    brain_coral(92, 300, 12, hexes("3a7a78 4c9c86 74bc94 a8dca4"))
    brain_coral(330, 304, 15, hexes("a04a6c c86480 e68c98 f8b8b0"))
    for x, base, h, text in ((28, 292, 36, "f0829e"), (124, 290, 24, "f6964a"), (184, 288, 30, "b284e6"),
                             (300, 283, 24, "f0829e"), (376, 290, 42, "f6964a"), (452, 302, 30, "f8ce50")):
        coral(x, base, h, hexes(text)[0])
    scene.add_weeds([(46, 34), (52, 22), (150, 38), (157, 26), (240, 30), (247, 42), (280, 24), (346, 36), (352, 24),
                     (420, 40), (427, 28), (472, 34)], hexes("2a8a6c 44aa78 7ccc86"), 312)
    scene.save()


# ---- 極光海岸（參考使用者給的極光照片：亮著燈的尖頂帳篷、雪地、高大的針葉樹和光禿的樹）----

def teepee(cx, base, h):
    """尖頂帳篷：裡面的燈把布照成暖黃色，頂上露出交叉的木桿。"""
    half = h * .46
    top = base - h
    for side, length in ((-3, 7), (-1, 5), (2, 6), (4, 4)):        # 木桿
        for j in range(round(length * h / 36) + 1):
            dot(round(cx + side * j / 6), top + 1 - j, (74, 46, 40) if side < 0 else (110, 68, 48))
    cloth = hexes("a85a34 d08040 eca850 fccc74 ffe8a4 fff8d8")
    for y in range(top, base):
        t = (y - top + 1) / h
        spread = half * t + .5
        for x in range(round(cx - spread), round(cx + spread) + 1):
            u = (x - cx) / spread
            light = .30 + t * .55 - abs(u + .1) * .34 + Random.one.uniform(-.05, .05)
            # 布的接縫從頂端散開
            if min(abs(u - k) for k in (-.62, -.22, .26, .66)) * spread < .5:
                light -= .17
            color = pick(cloth, light)
            if abs(x - cx) > spread - 1:
                color = (116, 62, 44)
            dot(x, y, color)
    door = max(2, round(h * .09))                                  # 門口的布掀開，最亮
    for y in range(base - round(h * .36), base):
        k = (y - base + h * .36) / (h * .36)
        for x in range(round(cx - 1 - door * k), round(cx - 1 + door * k) + 1):
            dot(x, y, (255, 252, 226))
        dot(round(cx + door * k), y, (190, 112, 56))


def bare_tree(cx, h, warm):
    """光禿的樹：樹幹往上一直分叉，越來越細。"""
    R = Random.one
    colors = hexes("2a1e2a 463036 6a463e") if warm else hexes("10141e 1a2028 2a3236")

    def branch(x, y, angle, length, width):
        for i in range(int(length)):
            x += math.cos(angle)
            y -= math.sin(angle)
            for q in range(width):
                dot(round(x) + q, round(y), colors[2 if q == 0 and width > 1 else 1 if width > 1 else 0 if R.random() < .4 else 1])
            if i > 2 and i % 4 == 0 and length > 7:
                turn = R.choice((-1, 1)) * R.uniform(.35, .7)
                branch(x, y, angle + turn, length * R.uniform(.38, .55), max(1, width - 1))
            angle += R.uniform(-.05, .05)
        if length > 9:
            for turn in (-.35, .3):
                branch(x, y, angle + turn * R.uniform(.7, 1.2), length * .5, max(1, width - 1))

    branch(cx, GROUND, math.pi / 2 + R.uniform(-.08, .08), h * .62, 2)


def basalt(columns):
    """六角柱狀的玄武岩，頂面映著一點極光。"""
    for x, top in columns:
        for y in range(top, 306):
            for i in range(10):
                shade = hexes("8a92a8 6a7088 565a72 484c64 40445a 3a3e52 34384a 2e3042")[min(7, i)]
                if y < top + 2:
                    shade = (112, 214, 176)
                elif (y * 7 + i * 3 + x) % 31 == 0:
                    shade = tuple(v - 12 for v in shade)
                dot(x + i, y, INK if i in (0, 9) or y == top else shade)


def aurora():
    reset(5)
    scene = Scene("aurora")
    R = kit.Random.one
    ramp(0, 112, hexes("070a1c 090e24 0a142c 0b1e36 0d2c40 103c48 164c50"))
    for _ in range(120):
        x, y = R.randrange(1, W - 1), R.randrange(1, 84)
        a[y, x] = R.choice(hexes("8c9cc8 6474a8 4c5a88 c8d2f0"))
    scene.config["twinkles"] = {"color": "f4f6ff", "low": 0.25, "spots": [
        [R.randrange(4, W - 4), R.randrange(4, 74), 1, 1] for _ in range(34)]}
    scene.config["aurora"] = True
    # 遠方的山和樹林是剪影
    put(scene.land, grab(mountain, 106, 15, 9, hexes("0c2230 102a36 14323c 1c3e44")))
    for x in range(-4, W + 6, 5):
        h = R.randint(8, 16) if x < 118 or 205 < x < 250 else R.randint(14, 30)
        put(scene.land, grab(conifer, x + R.randint(-2, 2), GROUND, h, hexes("060c16 08121c 0c1a24 12262c")))
    for x in (136, 196, 262, 318, 394):
        put(scene.land, grab(conifer, x, GROUND, R.randint(32, 42), hexes("060c16 0a141e 0e1e28 162c32")))
    for x, h in ((127, 36), (186, 44), (256, 40), (332, 46), (351, 38)):
        put(scene.land, grab(bare_tree, x, h, True))
    tents = ((147, 113, 38), (176, 112, 22), (284, 113, 42), (310, 112, 24), (356, 113, 30))
    for cx, base, h in tents:
        put(scene.land, grab(teepee, cx, base, h))
    for i, (cx, base, h) in enumerate(tents):
        reach = h * 1.5
        halo = 1 - np.hypot((xx - cx) / reach, (yy - base + h * .3) / (h * .95))
        blend(scene.glow, yy < base, (255, 178, 84), halo * .34)
        floor = 1 - np.hypot((xx - cx) / (h * 1.25), (yy - base - 1) / 7)
        blend(scene.glow, (yy >= base - 1) & (yy < 120), (255, 206, 128), floor * .95)
    # 每頂帳篷的燈各自慢慢忽明忽暗；範圍切在兩頂的中間
    edges = [88] + [(tents[i][0] + tents[i + 1][0]) // 2 for i in range(len(tents) - 1)] + [W]
    for i in range(len(tents)):
        scene.add_light([edges[i], 40, edges[i + 1] - edges[i], 80], 5.0 + i * .7, .68, i * .37)
    dark = hexes("04080e 081018 0c1822 14262c 1e3a3a")
    for cx, h in ((396, 74), (449, 62), (464, 88), (479, 66)):
        scene.add_tree(cx, h, int(h * .3) + 2, conifer, cx, GROUND, h, dark)
    for cx, h in ((408, 60), (441, 74), (456, 62)):
        scene.add_tree(cx, h + 14, 34, bare_tree, cx, h, False)
    put(scene.front, grab(shore, hexes("2c4c60 47707f 6e9aa2 a0c6c4 d2ece2"), hexes("10141f 1c2532 2a3744 3c4e5a 587078"), False))
    ramp(128, H, hexes("22707c 1c6076 18506c 143f5e 10304e 0c2440 0a1a32"))
    rays([(50, 24), (170, 12), (250, 34), (360, 18)], [6, 26, 22])
    rock(hill(268, 14, 5), hexes("0e2440 122c4a 163654 1e4460"), 2)
    basalt([(14, 284), (23, 268), (32, 256), (41, 266), (50, 282), (59, 292),
            (350, 292), (359, 274), (368, 258), (377, 244), (386, 252), (395, 268), (404, 284), (413, 292)])
    rock(hill(298, 6, 9), hexes("0a0e20 10162a 182238 243450 3c5470"), 5)
    scene.add_weeds([(84, 26), (120, 30), (132, 42), (142, 24), (176, 34), (184, 22), (256, 36), (266, 48), (275, 28),
                     (322, 40), (331, 26), (438, 30), (452, 46), (462, 34)], hexes("1e5c58 36927e a4fcd0"), 310)
    # 水裡發光的小浮游生物
    spots = scene.config["twinkles"]["spots"]
    for _ in range(18):
        spots.append([R.randrange(W), R.randrange(184, 290), 1, 1])
    scene.save()


# ---- 冰湖 ----

def snowy_pine(cx, h, colors):
    conifer(cx, GROUND, h, colors, .29)
    for j in range(h):
        half = (j * .29) * (.62 + .38 * ((j % 7) / 6))
        for x in range(int(cx - half), int(cx + half) + 1):
            if j % 7 in (0, 1, 5) and Random.one.random() < (.75 if x < cx else .4):
                dot(x, GROUND - h + j, Random.one.choice(hexes("ffffff e0ecf8 c0d6ec")))


def icicles():
    for x in range(3, W, 9):
        for j in range(Random.one.randint(3, 8)):
            a[119 + j, x:x + max(1, 3 - j // 2)] = hexes("ffffff dcecfa b4d4f0")[min(2, j // 3)]


def crystal(cx, base, h, half):
    """冰晶：左邊亮面、右邊暗面，中間一條稜線。"""
    image = Image.new("RGBA", (W, H))
    draw = ImageDraw.Draw(image)
    tip, ridge = cx + half // 3, cx + half // 4
    draw.polygon([(cx - half, base), (cx - half + 2, base - int(h * .72)), (tip, base - h), (ridge, base)], fill=(190, 226, 246, 255))
    draw.polygon([(ridge, base), (tip, base - h), (cx + half, base - int(h * .6)), (cx + half, base)], fill=(120, 172, 216, 255))
    draw.line([(cx - half + 2, base - int(h * .7)), (tip, base - h)], fill=(250, 254, 255, 255))
    draw.line([(ridge, base), (tip, base - h + 2)], fill=(232, 246, 255, 255))
    for k in (.25, .45, .62):
        y = base - int(h * k)
        draw.line([(cx - half + 3, y), (cx - half + 3 + half // 2, y - half // 2)], fill=(226, 244, 254, 255))
        draw.line([(ridge + 2, y + 6), (cx + half - 2, y)], fill=(92, 146, 198, 255))
    stamp(outlined(image))


def ice():
    reset(23)
    scene = Scene("ice")
    R = kit.Random.one
    ramp(0, 112, hexes("86b0de 98bee6 accdec c0dbf2 d4e8f6 e8f4fa"))
    white = hexes("becee4 d6e2f2 ecf4fc ffffff")
    for cloud_args in ((186, 42, .9, 1.8), (400, 30, .55, 1.3), (40, 58, .5, 1.1)):
        scene.add_cloud(*cloud_args, white)
    far, near = hexes("8ca8cc 9cb6d6 aec4e0 c0d2ea"), hexes("6484b0 7694be 8aa6cc a2bada")
    snow = hexes("b4cae6 ccdcf0 e4eef8 ffffff")
    for args in ((40, 70, 80, 7, far), (120, 64, 76, 8, far), (212, 54, 60, 1, near), (312, 34, 80, 2, near), (412, 48, 72, 3, near)):
        put(scene.land, grab(snow_peak, *args, snow))
    for x in range(-4, W + 6, 8):
        put(scene.land, grab(conifer, x + R.randint(-3, 3), GROUND, R.randint(12, 24), hexes("3c6480 4c7890 6490a4 94b8c4")))
    for cx, h in ((8, 58), (134, 50), (152, 38), (178, 30), (276, 42), (344, 46), (424, 62), (444, 40), (460, 54), (476, 36)):
        scene.add_tree(cx, h, int(h * .32) + 2, snowy_pine, cx, h, hexes("1c4454 285a64 387472 548e84"))
    put(scene.front, grab(shore, hexes("b0c8e4 c8dcf0 deeaf8 f2f8fd ffffff"), hexes("4c6088 6a80aa 869cc2 a4bada ccdef0"), False))
    put(scene.front, grab(icicles))
    ramp(128, H, hexes("84c4e0 74b4d8 62a2cc 5290c0 4680b4 3a6ea4 305e94"))
    rays([(30, 28), (150, 14), (236, 30), (330, 20), (430, 24)], [22, 20, 14])
    rock(hill(272, 14, 4), hexes("3c6ca0 4678aa 5286b6 6698c4"), 4)
    for args in ((42, 298, 50, 10), (64, 300, 34, 8), (26, 300, 22, 6), (150, 300, 24, 7), (238, 302, 28, 7), (288, 300, 18, 6),
                 (372, 302, 70, 13), (402, 304, 46, 10), (350, 303, 30, 8), (462, 302, 26, 7)):
        crystal(*args)
    rock(hill(298, 7, 6), hexes("34507e 3e5c8c 4a6c9c 5e82b0 8cb0d4"), 7)
    scene.config["twinkles"] = {"color": "e6f6ff", "low": 0.0, "spots": [
        [R.randrange(1, W - 1), R.randrange(180, 290), 1, 1] for _ in range(24)]}
    scene.config["snow"] = 46
    scene.save()


# ---- 沉船深海 ----

def lighthouse(cx):
    image = Image.new("RGBA", (W, H))
    draw = ImageDraw.Draw(image)
    for y in range(52, GROUND):
        half = 8 + (y - 52) / 60 * 4
        red = (y - 52) // 12 % 2 == 1
        for x in range(round(cx - half), round(cx + half) + 1):
            v = .8 - (x - cx + half) / (half * 2) * .8 + Random.one.uniform(-.08, .08)
            draw.point((x, y), fill=pick(hexes("7c2c48 a83e54 cc5060 e47474") if red else hexes("94888c bcb0a8 dcd2c0 f2ead6"), v) + (255,))
    draw.rectangle([cx - 11, 49, cx + 11, 51], fill=(92, 76, 88, 255))
    for x in range(cx - 10, cx + 11, 4):
        draw.line([x, 45, x, 49], fill=(92, 76, 88, 255))
    draw.rectangle([cx - 7, 38, cx + 7, 48], fill=(255, 226, 130, 255))
    draw.rectangle([cx - 2, 40, cx + 2, 46], fill=(255, 250, 214, 255))
    for x in (cx - 7, cx + 7):
        draw.line([x, 38, x, 48], fill=(92, 76, 88, 255))
    draw.polygon([(cx - 10, 37), (cx, 27), (cx + 10, 37)], fill=(190, 72, 92, 255))
    draw.polygon([(cx - 10, 37), (cx, 27), (cx - 2, 37)], fill=(226, 108, 116, 255))
    draw.line([cx, 23, cx, 27], fill=(92, 76, 88, 255))
    draw.rectangle([cx - 2, 98, cx + 3, 111], fill=(74, 46, 58, 255))
    draw.rectangle([cx - 1, 72, cx + 2, 76], fill=(255, 214, 110, 255))
    stamp(outlined(image))


def wreck():
    """斜躺在海底的沉船：破洞的木板船身、斷掉的桅杆和破帆。"""
    wood = hexes("2c2434 3e3240 54424c 6c545a 86686a")
    sail = Image.new("RGBA", (W, H))
    draw = ImageDraw.Draw(sail)
    draw.line([384, 290, 370, 226], fill=wood[2] + (255,), width=6)
    draw.line([382, 290, 368, 226], fill=wood[4] + (255,), width=1)
    draw.line([350, 246, 398, 234], fill=wood[3] + (255,), width=4)
    draw.polygon([(356, 247), (392, 238), (388, 258), (383, 252), (378, 266), (371, 256), (363, 264), (362, 254)], fill=(112, 108, 130, 255))
    draw.polygon([(356, 247), (374, 243), (371, 256), (363, 264), (362, 254)], fill=(146, 142, 160, 255))
    stamp(outlined(sail))
    hull = Image.new("L", (W, H))
    ImageDraw.Draw(hull).polygon([(304, 268), (316, 300), (326, 316), (436, 318), (450, 298), (464, 258), (446, 268), (424, 276), (350, 280), (326, 276)], fill=1)
    for y in range(256, 320):
        for x in range(300, 468):
            if not hull.getpixel((x, y)):
                continue
            curve = y + round(7 * ((x - 384) / 80) ** 2)
            plank = (curve - 262) % 8
            v = .78 - (y - 268) / 60 * .55 + Random.one.uniform(-.1, .1) - (.34 if plank == 0 else 0) + (.14 if plank == 1 else 0)
            if (x + (curve - 262) // 8 * 23) % 46 == 0:
                v -= .3
            dot(x, y, pick(wood, v))
    picture = Image.new("RGBA", (W, H))
    picture.putalpha(Image.fromarray(np.array(hull) * 255))
    edge = outlined(picture)
    edge[np.array(hull) > 0] = 0
    stamp(edge)
    for x, y, rx, ry in ((410, 296, 10, 6), (332, 290, 4, 4)):     # 破洞
        for py in range(y - ry, y + ry + 1):
            for px in range(x - rx, x + rx + 1):
                if math.hypot((px - x) / rx, (py - y) / ry) < 1 - Random.one.random() * .25:
                    dot(px, py, (16, 14, 28))
    for x in (350, 370, 388):
        for py in range(-4, 5):
            for px in range(-4, 5):
                d = math.hypot(px, py)
                if d < 4.4:
                    dot(x + px, 290 + py, wood[4] if d > 3 else (255, 206, 104) if px + py > -2 else (255, 240, 180))


def chest(x, y):
    image = Image.new("RGBA", (W, H))
    draw = ImageDraw.Draw(image)
    draw.rounded_rectangle([x, y, x + 29, y + 10], 4, fill=(160, 102, 62, 255))
    draw.rectangle([x, y + 8, x + 29, y + 20], fill=(118, 72, 54, 255))
    draw.line([x + 2, y + 1, x + 27, y + 1], fill=(204, 142, 88, 255))
    for py in (y + 13, y + 17):
        draw.line([x + 1, py, x + 28, py], fill=(88, 52, 48, 255))
    draw.rectangle([x, y + 7, x + 29, y + 9], fill=(240, 196, 84, 255))
    for px in (x + 3, x + 24):
        draw.rectangle([px, y, px + 2, y + 20], fill=(206, 152, 60, 255))
    draw.rectangle([x + 12, y + 6, x + 17, y + 12], fill=(255, 226, 120, 255))
    draw.rectangle([x + 14, y + 8, x + 15, y + 10], fill=(74, 46, 42, 255))
    stamp(outlined(image))


def abyss():
    reset(31)
    scene = Scene("abyss")
    R = kit.Random.one
    ramp(0, 112, hexes("30364e 3a4058 464c66 545a76 666c86 7e8298"))
    gray = hexes("4c5066 60647a 74788e 8e92a6")
    for args in ((90, 20, 1.1, 2.6), (200, 38, 1.25, 3.0), (336, 46, 1.2, 2.8), (290, 16, 1.0, 2.2), (20, 44, .9, 2.0), (446, 20, .8, 1.8)):
        scene.add_cloud(*args, gray)
    put(scene.land, grab(mountain, 104, 26, 12, hexes("3c4460 464e6a 525a76 626a84")))
    put(scene.land, grab(mountain, 110, 16, 15, hexes("2a3048 323a54 3c4460 4a526e")))
    pine = hexes("161c2c 1e263a 283248 36425a")
    for x in range(-4, 410, 13):
        put(scene.land, grab(conifer, x + R.randint(-4, 4), GROUND, R.randint(12, 24), pine))
    put(scene.land, grab(lighthouse, 432))
    for cx, h in ((10, 52), (132, 46), (150, 58), (170, 40), (276, 44), (292, 32), (350, 48), (398, 40), (464, 44), (477, 56)):
        scene.add_tree(cx, h, int(h * .3) + 2, conifer, cx, GROUND, h, pine)
    # 燈塔的光，左右兩道輪流亮
    for side in (-1, 1):
        far = (xx - 432) * side
        beam = (far > 7) & (np.abs(yy - 43 - far * .12) < 3 + far * .17) & (yy < 110)
        blend(scene.glow, beam, (255, 238, 170), .55 - far / 260 * .55)
    lamp = 1 - np.hypot(xx - 432, yy - 43) / 20
    blend(scene.glow, yy < 110, (255, 238, 170), lamp * .8)
    scene.add_light([172, 0, 260, 112], 14.0, 0.0, 0.0)
    scene.add_light([432, 0, 48, 112], 14.0, 0.0, .5)
    put(scene.front, grab(shore, hexes("343c44 465054 5c6866 768278 98a690"), hexes("1c1c2c 2c2e42 3e4056 54566e 74768e")))
    strip, scene.config["grass"] = grass_strip(hexes("343c44 465054 5c6866 768278 98a690"))
    store(strip, OUT, "background_abyss_grass.png")
    ramp(128, H, hexes("2a5478 224868 1b3c5c 15304e 102440 0c1a32 081226"))
    rays([(60, 20), (230, 26), (400, 16)], [8, 14, 20])
    rock(hill(266, 16, 6), hexes("0c1c36 10223e 142a48 1c3654"), 2)
    wreck()
    chest(78, 286)
    rock(hill(306, 4, 10), hexes("060a18 0a1022 10182e 182640 2c4260"), 5)
    for x in (350, 370, 388):
        blend(scene.glow, yy > 200, (255, 206, 104), (1 - np.hypot(xx - x, yy - 290) / 17) * .6)
    blend(scene.glow, yy > 200, (255, 226, 120), (1 - np.hypot((xx - 93) / 1.5, yy - 292) / 17) * .4)
    scene.add_light([330, 264, 80, 52], 6.0, .35, .2)
    scene.add_light([60, 264, 70, 52], 7.5, .2, .6)
    scene.add_weeds([(24, 40), (32, 26), (48, 32), (140, 30), (150, 46), (158, 24), (196, 28), (286, 36), (294, 24), (470, 40)],
                    hexes("14344a 1e4c60 3c7c88"), 314)
    scene.config["twinkles"] = {"color": "7cc4e4", "low": 0.0, "spots": [
        [R.randrange(1, W - 1), R.randrange(176, 292), 1, 1] for _ in range(48)]}
    scene.config["rain"] = 60
    scene.save()


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for paint in (reef, aurora, ice, abyss):
        if len(sys.argv) < 3 or paint.__name__ in sys.argv[2:]:
            paint()
