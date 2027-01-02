"""畫出從岸邊斜斜伸到水面的棧道。

用法：python art/make_dock.py <輸出資料夾>
產生水面倒影用的 dock_mirror.png，和各場景的棧道：
dock.png 湖邊（青苔）、dock_sea.png 海邊（藤壺）、dock_snow.png 和 dock_sea_snow.png（再加上木板上的積雪）。
會印出圖片左上角要放的位置，填進 scripts/entities/dock.gd 的 POS。

要換位置或斜度時改下面的 SHORE、FRONT。人物走的路線在 data/hero.json 的
dock_entry_x（踏上棧道的位置）和 fishing_x（釣魚的位置），要一起改。
"""
import math
import os
import random
import sys

from PIL import Image

# 棧道靠岸那一邊、靠近我們那一邊的左右緣和高度（480x320 的場景座標）
SHORE = (194, 236, 111)
FRONT = (208, 268, 142)
# 浪線的高度，和 EquipmentLayer.WATER_LINE 相同
WATER_LINE = 168
# 近的兩根木樁插進水底的泥土裡
POST_BOTTOM = 308
# 每塊木板的厚度，越靠近我們越厚。加起來要等於 FRONT 和 SHORE 的高度差
PLANKS = [3, 3, 4, 4, 5, 6, 6]

# 水面的範圍，和 WaterSurface 的 TOP、SIZE 相同
WATER_TOP = 128
WATER_SIZE = (480, 42)
# 木板底面靠岸、靠近我們那一邊，倒映在水面的高度
UNDER_SHORE = 136
UNDER_FRONT = 178
# 左下角露出天空的倒影：倒影的左緣在這個高度就退到左邊木樁後面
UNDER_LEFT_END = 158

INK = (42, 27, 45, 255)
SHADE = (74, 46, 42, 255)
DARK = (98, 58, 44, 255)
MIDDLE = (134, 88, 62, 255)
LIGHT = (168, 116, 80, 255)
BRIGHT = (206, 156, 108, 255)
EDGE = (222, 176, 126, 255)
# 木板底面照不到太陽，比上面暗
UNDER = (138, 82, 56, 255)
UNDER_DARK = (112, 64, 48, 255)
UNDER_GAP = (44, 24, 34, 255)
UNDER_BEAM = (84, 46, 42, 255)
FOAM = (170, 232, 214, 200)
MUD_LIGHT = (56, 106, 88, 255)
MUD = (24, 66, 64, 255)
MUD_DARK = (18, 54, 56, 255)
# 青苔由亮到暗：水面上、水裡
MOSS_DRY = [(150, 196, 84, 255), (104, 156, 60, 255), (66, 112, 52, 255)]
MOSS_WET = [(112, 186, 104, 235), (66, 140, 84, 230), (34, 92, 70, 225)]
# 兩根木樁的青苔故意排得不一樣：左邊多、右邊少。木樁的範圍是 -4 到 3
# 每塊是（離木樁中心多遠、上緣高度、寬、高）
MOSS_LEFT = [(-5, 157, 6, 18), (-1, 163, 5, 9), (-4, 181, 9, 23), (2, 212, 2, 3), (-5, 219, 4, 7),
             (-3, 254, 7, 11), (-4, 263, 3, 6), (1, 290, 3, 4)]
MOSS_RIGHT = [(-3, 165, 7, 6), (2, 163, 3, 5), (-4, 199, 2, 3), (-1, 236, 5, 14), (3, 246, 2, 5)]
# 垂下來的長絲：（離木樁中心多遠、上緣高度、長度）
STRANDS_LEFT = [(-4, 173, 21), (3, 201, 9)]
STRANDS_RIGHT = [(1, 170, 14)]
# 藤壺：外緣暗、殼、亮面、中間的開口
BARNACLE = [(82, 82, 96, 255), (168, 164, 166, 255), (228, 222, 210, 255), (46, 38, 54, 255)]
BARNACLE_WET = [(44, 66, 84, 240), (104, 138, 148, 240), (164, 198, 198, 240), (22, 32, 50, 240)]
# 每一顆是（離木樁中心多遠、高度、大小）。兩根故意排得不一樣，越靠近水面越密
SHELLS_LEFT = [(-4, 158, 3), (0, 160, 4), (3, 164, 3), (-3, 164, 4), (1, 167, 3), (-5, 170, 3), (-1, 172, 4), (3, 174, 3),
               (-4, 178, 4), (1, 180, 3), (-2, 186, 3), (3, 190, 3), (-4, 197, 3), (0, 214, 3), (2, 217, 3), (-4, 246, 3), (-1, 249, 4)]
SHELLS_RIGHT = [(2, 161, 4), (-3, 164, 3), (0, 168, 4), (3, 170, 3), (-4, 173, 4), (1, 176, 3), (3, 184, 3), (-4, 203, 3),
                (-1, 206, 4), (2, 231, 3), (3, 235, 3), (-3, 272, 3)]
SNOW = [(255, 255, 255, 255), (226, 238, 250, 255), (184, 206, 232, 255)]
GRASS = [(98, 176, 64, 255), (74, 146, 58, 255), (136, 204, 84, 255)]


def edges(y):
    t = (y - SHORE[2]) / (FRONT[2] - SHORE[2])
    return tuple(round(SHORE[i] + (FRONT[i] - SHORE[i]) * t) for i in (0, 1))


def draw_reflection(px, rng):
    """水面上的倒影：從下面看到的木板底面，所以比較暗，背後的樹和上面的人物都被它擋住。

    水波、碎波和偏水色由 water.gdshader 處理，這裡只畫倒影的內容。
    """
    top, bottom = UNDER_SHORE - WATER_TOP, UNDER_FRONT - WATER_TOP
    gaps = []
    y = float(top)
    for height in PLANKS:
        y += height * (bottom - top) / sum(PLANKS)
        gaps.append(round(y))
    for y in range(WATER_SIZE[1]):
        slide = max(0.0, (y + WATER_TOP - UNDER_SHORE) / (UNDER_LEFT_END - UNDER_SHORE))
        left = round(SHORE[0] + (FRONT[0] + 1 - SHORE[0]) * min(1.25, slide))
        # 右邊畫到木樁，棧道正下方才不會露出樹
        right = edges(min(y + WATER_TOP, FRONT[2]))[1]
        beams = [round(left + (right - left) * k) for k in (0.18, 0.5, 0.82)]
        for x in range(left, right + 1):
            if y < top or y in gaps:
                color = UNDER_GAP
            else:
                color = UNDER if rng.random() > 0.12 else UNDER_DARK
            if any(0 <= x - beam < 3 for beam in beams):
                color = UNDER_BEAM
            if x - left < 2 and y >= top:
                color = LIGHT
            px[x, y] = color


def draw_post(px, rng, center, width, top, bottom):
    for y in range(top, bottom):
        for i in range(width):
            if i in (0, width - 1) or y == top:
                color = INK
            elif y == top + 1:
                color = EDGE
            elif i == 1:
                color = LIGHT
            elif i == width - 2:
                color = SHADE
            else:
                color = MIDDLE if rng.random() > 0.18 else DARK
            if y >= WATER_LINE:
                # 水裡的部分變暗、偏水色，越深越淡
                deep = (y - WATER_LINE) / (POST_BOTTOM - WATER_LINE)
                r, g, b, _ = color
                color = (int(r * 0.45), int(g * 0.75), int(b * 0.75), round(215 - 95 * deep))
            px[center - width // 2 + i, y] = color


def draw_moss(px, rng, center, patches, strands):
    """每塊青苔中間厚、邊緣不規則，下緣長短不同。"""
    def put(x, y, tone):
        px[center + x, y] = (MOSS_DRY if y < WATER_LINE else MOSS_WET)[tone]

    for start, top, width, height in patches:
        for i in range(width):
            side = abs((i + 0.5) / width * 2 - 1)
            begin = top + round(height * 0.35 * side ** 2) + rng.randint(0, 1)
            end = top + round(height * (1 - 0.45 * side ** 2)) + rng.choice([-1, 0, 0, 2])
            for y in range(begin, max(begin + 1, end)):
                put(start + i, y, 0 if y == begin else 2 if y >= end - 2 else rng.choice([0, 1, 1, 1, 2]))
    for x, top, length in strands:
        for y in range(top, top + length):
            put(x, y, 0 if y == top + length - 1 else 1 + (y // 3) % 2)
            # 長絲被水帶得微微彎
            if y % 7 == 6:
                x += rng.choice([-1, 1, 1])


def draw_barnacles(px, rng, center, shells):
    """一顆一顆圓錐形的小貝殼，左上亮、中間有開口。"""
    for x, y, size in shells:
        tones = BARNACLE if y < WATER_LINE else BARNACLE_WET
        for row in range(size):
            for column in range(size):
                corner = row in (0, size - 1) and column in (0, size - 1)
                if corner and size > 3:
                    continue
                tone = 2 if row + column < size - 1 else 1 if row < size - 1 else 0
                if row == (size - 1) // 2 and column == (size - 1) // 2 + (size > 3 and rng.random() < 0.5):
                    tone = 3
                px[center + x + column, y + row] = tones[tone]


def wave(at, seed):
    """-1 到 1 之間慢慢起伏的數字，積雪的邊緣才會有厚有薄，不會碎碎的。"""
    return 0.6 * math.sin(at * 0.37 + seed) + 0.4 * math.sin(at * 0.83 + seed * 2.3)


def draw_snow_on_planks(px, rng):
    """雪積在木板朝上的那一面：靠岸和左右兩邊比較厚，中間走過的地方露出木頭。要在前面的木樁之前畫。"""
    for y in range(SHORE[2], FRONT[2]):
        left, right = edges(y)
        near_shore = max(0.0, 8 - (y - SHORE[2]) * 1.3)
        for x in range(left, right + 1):
            is_left = x - left < right - x
            thick = (5 if is_left else 6) + near_shore + 2 * wave(y, 1 if is_left else 4)
            inside = thick - min(x - left, right - x)
            if inside <= 0:
                # 走道上只剩木板邊緣卡著一點點雪
                if y > SHORE[2] + 3 and inside > -5 and px[x, y][:3] in ((BRIGHT[:3]), (190, 140, 96)) and rng.random() < 0.35:
                    px[x, y] = SNOW[1]
                continue
            # 靠走道那一邊是雪堆的斜面，比較暗
            px[x, y] = SNOW[2] if inside <= 1 else SNOW[1] if inside <= 2 or rng.random() < 0.08 else SNOW[0]


def draw_snow_lip(px):
    """木板前緣的雪，稍微垂下來，走道的地方比較薄。要在前面的木樁之前畫，才會在木樁後面斷開。"""
    left, right = edges(FRONT[2])
    for x in range(left + 7, right - 6):
        side = min(x - left - 7, right - 7 - x)
        up = round(max(0.0, 3.4 - side * 0.28 + 0.8 * wave(x, 2)))
        down = round(max(0.0, 2.2 - side * 0.07 + 1.3 * wave(x, 5)))
        if up + down == 0:
            continue
        for y in range(FRONT[2] - up, FRONT[2] + down + 1):
            px[x, y] = SNOW[0] if y < FRONT[2] else SNOW[2] if y == FRONT[2] + down else SNOW[1]


def draw_snow_cap(px, center, width, top):
    """木樁頂端圓圓的一坨雪，比木樁寬一點。"""
    rows = [width - 4, width - 1, width + 1, width + 1] if width > 4 else [width - 1, width + 1, width + 1]
    for row, size in enumerate(rows):
        begin = center - width // 2 + (width - size) // 2
        for i in range(size):
            is_low = row == len(rows) - 1
            px[begin + i, top - len(rows) + 2 + row] = SNOW[2] if is_low else SNOW[1] if i >= size - 2 else SNOW[0]
    # 邊緣垂下來一小滴
    px[center - width // 2 + 1, top + 2] = SNOW[2]


def draw_mound(px, rng, center):
    """木樁底部堆起來的泥土和小石頭，看起來才是插進去的。"""
    for x in range(-11, 12):
        top = POST_BOTTOM - round(7 * (1 - (x / 12) ** 2)) + rng.choice([0, 0, 1])
        for y in range(top, POST_BOTTOM + 3):
            color = MUD_LIGHT if y == top else MUD if rng.random() > 0.25 else MUD_DARK
            px[center + x, y] = color


def draw_planks(px, rng):
    y = SHORE[2]
    for height in PLANKS:
        body, top = rng.choice([(LIGHT, BRIGHT), (MIDDLE, LIGHT), (LIGHT, BRIGHT),
                                ((156, 104, 72, 255), (190, 140, 96, 255))])
        for row in range(height):
            left, right = edges(y)
            for x in range(left, right + 1):
                color = top if row == 0 else DARK if row == height - 1 else body
                if 0 < row < height - 1 and rng.random() < 0.10:
                    color = MIDDLE if body != MIDDLE else DARK
                px[x, y] = INK if x in (left, right) else color
            if row == height // 2:
                px[left + 4, y] = px[right - 4, y] = INK
            y += 1


def draw_front(px, rng, is_sea, has_snow):
    left, right = edges(FRONT[2])
    for row in range(6):
        for x in range(left, right + 1):
            is_line = x in (left, right) or row in (0, 5)
            px[x, FRONT[2] + row] = INK if is_line else DARK if row > 2 else MIDDLE
    if has_snow:
        draw_snow_lip(px)
    for center, patches, strands, shells in ((left + 4, MOSS_LEFT, STRANDS_LEFT, SHELLS_LEFT),
                                             (right - 4, MOSS_RIGHT, STRANDS_RIGHT, SHELLS_RIGHT)):
        draw_post(px, rng, center, 8, FRONT[2] - 9, POST_BOTTOM)
        if has_snow:
            draw_snow_cap(px, center, 8, FRONT[2] - 9)
        if is_sea:
            draw_barnacles(px, rng, center, shells)
        else:
            draw_moss(px, rng, center, patches, strands)
        draw_mound(px, rng, center)
    for center in (left + 4, right - 4):
        for i in (-6, -5, -4, 4, 5, 6):
            px[center + i, WATER_LINE - 2] = FOAM


def draw_grass(px, rng):
    """草蓋住木板的開頭，看起來才是接在地上。"""
    left, right = edges(SHORE[2])
    for x in range(left - 3, right + 4):
        for up in range(rng.choice([1, 1, 2, 3, 2])):
            px[x, SHORE[2] + 1 - up] = rng.choice(GRASS)


def draw_dock(is_sea, has_snow):
    rng = random.Random(4)
    image = Image.new("RGBA", (480, 320))
    px = image.load()
    left, right = edges(SHORE[2] + 7)
    for center in (left + 1, right - 1):
        draw_post(px, rng, center, 4, SHORE[2] - 3, 136)
        if has_snow:
            draw_snow_cap(px, center, 4, SHORE[2] - 3)
    draw_planks(px, rng)
    if has_snow:
        # 雪用自己的亂數，木頭的紋路才會和沒有雪的那張一樣
        draw_snow_on_planks(px, random.Random(7))
    draw_front(px, rng, is_sea, has_snow)
    if not has_snow and not is_sea:
        draw_grass(px, rng)
    return image, rng


def main():
    assert sum(PLANKS) == FRONT[2] - SHORE[2]
    _, rng = draw_dock(False, False)
    images = {"dock": draw_dock(False, False)[0], "dock_sea": draw_dock(True, False)[0],
              "dock_snow": draw_dock(False, True)[0], "dock_sea_snow": draw_dock(True, True)[0]}
    # 四張用一樣的範圍，放的位置才一樣
    boxes = [image.getbbox() for image in images.values()]
    box = (*(min(b[i] for b in boxes) for i in (0, 1)), *(max(b[i] for b in boxes) for i in (2, 3)))
    for name, image in images.items():
        image.crop(box).save(os.path.join(sys.argv[1], name + ".png"))
    mirror = Image.new("RGBA", WATER_SIZE)
    draw_reflection(mirror.load(), rng)
    mirror.save(os.path.join(sys.argv[1], "dock_mirror.png"))
    print("POS = Vector2(%d, %d)，大小 %dx%d" % (box[0], box[1], box[2] - box[0], box[3] - box[1]))


main()
