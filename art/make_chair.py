"""畫休息處的三折式躺椅（純側面）：左邊靠屋子的是往後仰的椅背，中間是平的椅面，
右邊靠棧道的是往下斜的腿部。解鎖自動釣魚後才會出現在岸上。

用法：python art/make_chair.py <輸出資料夾>
產生 lounge_chair.png，和水面倒影用的 lounge_chair_mirror.png。倒影會壓扁成一半，
細的線條會斷掉看不清楚，所以倒影那張的墊子和木腳畫得比較粗、沒有邊線。會印出兩張圖的左上角要放的位置，填進 scripts/entities/lounge_chair.gd 的 POS 和 MIRROR_POS。

下面的點都是 480x320 的場景座標。椅子是照場景裡的小人（60%）縮小的。
人物躺的位置在 scripts/entities/hero_body.gd 的 LYING_、LEGS 開頭的數字（原尺寸），改這裡的點時要一起看。
"""
import math
import os
import sys

from PIL import Image

# 墊子上緣經過的點：椅背頂端、椅背和椅面的折角、椅面和腿部的折角、腳那一頭
POINTS = [(125, 85), (147, 103), (161, 103), (168, 110)]
THICK = 3
STRIPE = 4
# 倒影那張的墊子厚度
MIRROR_THICK = 6
# 木腳：（上端、下端），寬 2
LEGS = [((130, 93), (130, 111)), ((144, 104), (144, 111)), ((156, 106), (156, 111))]
# 連著木腳的橫桿，左右端和高度
FRAME = (131, 156, 108)

INK = (42, 27, 45, 255)
WOOD_DARK = (98, 58, 44, 255)
WOOD = (150, 100, 70, 255)
WOOD_LIGHT = (206, 156, 108, 255)
# 布的條紋：上緣亮面、中間、下緣暗面
CREAM = [(255, 248, 226, 255), (246, 232, 196, 255), (214, 188, 148, 255)]
PINK = [(252, 146, 168, 255), (236, 104, 134, 255), (184, 62, 98, 255)]


def outlined(pixels, color=INK):
    """在像素外面包一圈邊線。"""
    around = {(x + dx, y + dy) for x, y in pixels for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))}
    result = {point: color for point in around}
    result.update(pixels)
    return result


def draw_legs():
    pixels = {}
    for (x0, y0), (x1, y1) in LEGS:
        for y in range(y0, y1 + 1):
            x = round(x0 + (x1 - x0) * (y - y0) / (y1 - y0))
            pixels[(x, y)], pixels[(x + 1, y)] = WOOD, WOOD_DARK
    left, right, top = FRAME
    for x in range(left, right + 1):
        pixels[(x, top)], pixels[(x, top + 1)] = WOOD_LIGHT, WOOD
    return pixels


def draw_cushion(thick=THICK):
    """沿著三段畫有厚度的墊子，厚度垂直於每一段。條紋依走過的長度換色。"""
    pixels, walked = {}, 0.0
    for (x0, y0), (x1, y1) in zip(POINTS, POINTS[1:]):
        length = math.hypot(x1 - x0, y1 - y0)
        ux, uy = (x1 - x0) / length, (y1 - y0) / length
        for i in range(int(length * 4) + 1):
            along = i / 4
            colors = PINK if int((walked + along) / STRIPE) % 2 == 0 else CREAM
            # 由下往上畫，折角的地方亮面才會留在上面
            for j in range((thick - 1) * 3, -1, -1):
                deep = j / 3
                point = (round(x0 + ux * along - uy * deep), round(y0 + uy * along + ux * deep))
                shade = 0 if deep < 0.8 else 2 if deep > thick - 2 else 1
                if shade == 2 and point in pixels:
                    continue
                pixels[point] = colors[shade]
        walked += length
    return pixels


def draw_chair(is_mirror=False):
    if is_mirror:
        pixels = {(x + dx, y + dy): color for (x, y), color in draw_legs().items() for dx in (0, 1) for dy in (0, 1)}
        pixels.update(draw_cushion(MIRROR_THICK))
    else:
        pixels = outlined(draw_legs())
        pixels.update(outlined(draw_cushion()))
    left = min(x for x, _ in pixels)
    top = min(y for _, y in pixels)
    image = Image.new("RGBA", (max(x for x, _ in pixels) - left + 1, max(y for _, y in pixels) - top + 1))
    for (x, y), color in pixels.items():
        image.putpixel((x - left, y - top), color)
    return image, (left, top)


def main():
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    for name, is_mirror in (("lounge_chair", False), ("lounge_chair_mirror", True)):
        image, pos = draw_chair(is_mirror)
        image.save(os.path.join(folder, name + ".png"))
        print("%s：Vector2(%d, %d)，大小 %s" % (name, *pos, image.size))


if __name__ == "__main__":
    main()
