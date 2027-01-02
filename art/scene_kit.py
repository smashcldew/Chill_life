"""畫場景背景用的共用工具：漸層、雲、山、樹、岩石、岸邊、水草，還有把樹和水草排成一張大圖。

畫布是 480x320 的陣列 a。grab() 會在空白畫布上畫一樣東西，只回傳畫出來的部分，遊戲裡才能各自移動。
畫法和 make_backdrop.py（小屋湖畔）相同。
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

W, H = 480, 320
# 草地的高度；樹根在這裡
GROUND = 112
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
INK = (42, 27, 45)
MARK = (1, 2, 3)
a = np.zeros((H, W, 3), np.uint8)
yy, xx = np.mgrid[0:H, 0:W]


class Random:
    """每個場景用固定的種子，重跑時才會畫出一樣的圖。"""
    grid = np.random.default_rng(0)
    one = random.Random(0)


def reset(seed):
    Random.grid = np.random.default_rng(seed)
    Random.one = random.Random(seed)
    a[:] = 0


def hexes(text):
    return [tuple(int(part[i:i + 2], 16) for i in (0, 2, 4)) for part in text.split()]


def pick(colors, value):
    return colors[int(max(0, min(len(colors) - 1, value * len(colors))))]


def dot(x, y, color):
    if 0 <= x < W and 0 <= y < H:
        a[y, x] = color


def grab(paint, *args):
    keep = a.copy()
    a[:] = MARK
    paint(*args)
    mask = (a != np.array(MARK, np.uint8)).any(2)
    picture = np.dstack([a, np.where(mask, 255, 0).astype(np.uint8)])
    a[:] = keep
    return picture


def put(base, top):
    mask = top[..., 3] > 0
    base[mask] = top[mask]


def stamp(picture):
    """把有透明度的圖直接畫到畫布上。"""
    mask = picture[..., 3] > 0
    a[mask] = picture[..., :3][mask]


def empty():
    return np.zeros((H, W, 4), np.uint8)


def ramp(y0, y1, colors):
    """有限色數的漸層，用橫向條紋和抖動銜接。"""
    n = len(colors) - 1
    streak = np.repeat(Random.grid.random((H, W // 12 + 1)), 12, axis=1)[:, :W]
    for y in range(y0, y1):
        t = (y - y0) / (y1 - y0) * n
        mix = BAYER[y % 4][np.arange(W) % 4] * .35 + streak[y] * .65
        a[y] = np.array(colors)[np.clip(np.floor(t + mix - .5), 0, n).astype(int)]


def cloud(cx, cy, size, colors):
    field = np.full((H, W), -9.)
    for dx, dy, r in [(-26, 5, 11), (-13, -1, 15), (3, -7, 18), (19, -1, 14), (33, 5, 10)]:
        field = np.maximum(field, 1 - np.hypot(xx - cx - dx * size, (yy - cy - dy * size) * 1.35) / (r * size))
    field[cy + int(9 * size):] = -9
    noise = np.kron(Random.grid.random((H // 2, W // 3 + 1)), np.ones((2, 3)))[:H, :W]
    light = (cy + 9 * size - yy) / (24 * size) + (noise - .5) * .35 - (xx - cx) / (200 * size)
    for level, color in zip((-9, .22, .42, .68), colors):
        a[(field > 0) & (light > level)] = color


def mountain(base, amp, seed, colors, bottom=GROUND):
    r = np.random.default_rng(seed)
    x = np.arange(W)
    height = sum(amp / (k ** 1.05) * np.abs(((x / (150 / k) + r.random()) % 1) * 2 - 1) for k in (1, 2, 5, 11, 23))
    top = (base - height).astype(int)
    noise = np.kron(r.random((H, W // 4 + 1)), np.ones((1, 4)))[:, :W]
    slope = np.convolve(np.gradient(height), np.ones(5) / 5, "same")
    for i in x:
        for y in range(top[i], bottom):
            v = .5 + slope[i] * .45 + (noise[y, i] - .5) * .5 - (y - top[i]) * .004 + (.35 if y - top[i] < 2 else 0)
            a[y, i] = pick(colors, v)


def snow_peak(cx, top, half, seed, rock_colors, snow_colors):
    r = np.random.default_rng(seed)
    jitter = np.cumsum(r.normal(0, .9, 420))
    for y in range(top, GROUND):
        spread = (y - top) / (GROUND - top) * half + 1
        for x in range(int(cx - spread + jitter[y]), int(cx + spread + jitter[y + 130])):
            side = x - cx - jitter[y + 60] * 1.6
            line = (GROUND - top) * .42 + 7 * math.sin(x * .55) + 4 * math.sin(x * 1.7)
            v = (.74 if side < 0 else .3) + Random.one.uniform(-.13, .13)
            dot(x, y, pick(snow_colors if y - top < line else rock_colors, v))


def conifer(cx, base, h, colors, w=.27):
    for j in range(h):
        y, half = base - h + j, (j * w) * (.62 + .38 * ((j % 7) / 6)) + .6
        for x in range(int(cx - half), int(cx + half) + 1):
            if abs(x - cx) / half > .75 and Random.one.random() < .4:
                continue
            v = .55 - (x - cx) / half * .28 - (j % 7) / 6 * .32 + Random.one.uniform(-.2, .2)
            dot(x, y, pick(colors, v))


def rock(points, colors, seed):
    image = Image.new("L", (W, H))
    ImageDraw.Draw(image).polygon(points, fill=1)
    mask = np.array(image) > 0
    r = np.random.default_rng(seed)
    noise = np.kron(r.random((H // 2, W // 5 + 1)), np.ones((2, 5)))[:H, :W]
    fine = r.random((H, W))
    top = np.where(mask.any(0), mask.argmax(0), H)
    slope = np.convolve(-np.gradient(top.astype(float)), np.ones(7) / 7, "same")
    v = .38 + (noise - .5) * .42 + (fine - .5) * .18 + np.clip(slope, -1, 1)[None] * .22 \
        - (yy - top[None]) * .0035 + np.where(yy - top[None] < 3, .35, 0)
    a[mask] = np.array(colors, np.uint8)[np.clip((v * len(colors)).astype(int), 0, len(colors) - 1)][mask]


def hill(base, amp, seed):
    r = np.random.default_rng(seed)
    x = np.arange(0, W + 8, 8)
    y = base + np.cumsum(r.integers(-4, 5, len(x))).clip(-amp, amp)
    return [(0, H)] + list(zip(x.tolist(), y.tolist())) + [(W + 8, H)]


def rays(beams, color):
    """從水面斜斜照進水裡的光。"""
    for x0, width in beams:
        left = x0 + (yy - 168) * .45
        mask = (yy > 166) & (xx > left) & (xx < left + width + (yy - 168) * .12) & (BAYER[yy % 4, xx % 4] > (yy - 150) / 150)
        a[mask] = np.clip(a[mask].astype(int) + np.array(color), 0, 255)


def weed(x, base, h, colors):
    """細細的水草。"""
    phase = Random.one.random() * 6
    for j in range(h):
        left = int(x + math.sin(j * .28 + phase) * 2.2)
        for q in ((0, 1) if j < h * .7 else (0,)):
            dot(left + q, base - 1 - j, colors[min(2, int(j / h * 3))])


def shore(top, stone, tufts=True):
    """岸：上面是草、沙或雪，下面是石塊。"""
    R = Random.one
    for y in range(109, 120):
        for x in range(W):
            if y < 111 and (R.random() < .6 or not tufts):
                continue
            a[y, x] = pick(top, .95 - (y - 109) / 13 + R.uniform(-.22, .22))
    a[119:129] = stone[0]
    x = -3
    while x < W:
        width, y0 = R.randint(9, 20), R.randint(119, 121)
        for y in range(y0, 128):
            for px in range(x, x + width - 1):
                if not (y in (y0, 127) and px in (x, x + width - 2)):
                    v = .75 - (y - y0) / 11 - (px - x) / width * .2 + R.uniform(-.14, .14)
                    dot(px, y, stone[int(max(1, min(4, v * 5)))])
        x += width
    if not tufts:
        for x in range(0, W, 2):
            if R.random() < .7:
                for y in range(118, 119 + R.randint(1, 3)):
                    a[y, x] = top[R.randint(0, 2)]


def outlined(image):
    """在圖的外圍補一圈深色的線。"""
    alpha = np.pad(np.array(image)[..., 3] > 0, 1)
    near = alpha[:-2, 1:-1] | alpha[2:, 1:-1] | alpha[1:-1, :-2] | alpha[1:-1, 2:]
    picture = np.array(image)
    picture[near & ~alpha[1:-1, 1:-1]] = (*INK, 255)
    return picture


def pack(items):
    """每棵樹各佔一格，排成一張大圖。items 是 (中心 x, 根部 y, 高度, 半寬, 圖)。

    回傳大圖，和每一棵在圖裡的位置、在畫面上的左上角。
    被畫面邊緣切掉的那一側用另一側補上，擺動時才不會露出缺口。
    """
    sheet = empty()
    boxes = []
    sx = sy = row = 0
    for cx, base, h, half, picture in items:
        width = half * 2 + 1
        cell = np.zeros((h, width, 4), np.uint8)
        for x in range(width):
            source = cx - half + x
            if not 0 <= source < W:
                source = 2 * cx - source
            if 0 <= source < W:
                cell[:, x] = picture[base - h:base, source]
        if sx + width > W:
            sx, sy, row = 0, sy + row + 1, 0
        sheet[sy:sy + h, sx:sx + width] = cell
        boxes.append([sx, sy, width, h, cx - half, base - h])
        sx += width + 1
        row = max(row, h)
    return sheet[:sy + row], boxes


def grass_strip(colors):
    """草葉往左、直立、往右三張上下疊在一起，草根不動。每 8 像素一格。"""
    cell, top, height = 8, 104, 22
    strip = np.zeros((height * 3, W, 4), np.uint8)
    r = random.Random(12)
    blades = [(x + r.randint(1, cell - 2), r.randint(3, 6), r.choice(colors[1:4]), colors[4] if r.random() < .35 else colors[3])
              for x in range(0, W, cell) for _ in range(r.randint(2, 3))]
    hanging = [(x, [colors[r.randint(0, 2)] for _ in range(r.randint(2, 7))]) for x in range(0, W, 2) if r.random() < .7]
    for pose, lean in enumerate((-1, 0, 1)):
        def put_dot(x, y, color):
            if 0 <= x < W:
                strip[pose * height + y - top, x] = (*color, 255)
        for x, h, color, tip in blades:
            for j in range(h):
                put_dot(x + lean * ((j >= 2) + (j >= 4)), 111 - j, tip if j == h - 1 else color)
        for x, column in hanging:
            for j, color in enumerate(column):
                put_dot(x + (lean if j >= 3 else 0), 118 + j, color)
    return strip, {"cell": cell, "y": top, "height": height}


def store(picture, folder, name):
    Image.fromarray(picture).save(os.path.join(folder, name))
