"""產生餵食器的圖：箱子直接貼地，飼料從岸邊土牆裡的扁長方形噴口撒出來（2027-01-02 照使用者的手繪圖）。

用法：python art/make_feeder.py <輸出資料夾>
原圖（有腳和長管子的舊版）在 art/feeder_source/，這裡拿掉腳和管子，加上底座和噴口。
會印出每張圖的箱子往下移了幾格，換原圖時 supply_art.gd 的 FEEDER_WINDOWS 也要跟著改。
"""
import os
import sys

from PIL import Image, ImageDraw

SOURCE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "feeder_source")
INK = (42, 27, 45, 255)
HOLE = (24, 16, 28, 255)
FOOD = (214, 158, 52, 255)
# 每個顏色三階：亮、中、暗
WOOD = [(150, 108, 72, 255), (112, 73, 59, 255), (84, 54, 50, 255)]
METAL = [(206, 214, 226, 255), (160, 166, 184, 255), (112, 116, 138, 255)]
GOLD = [(255, 224, 120, 255), (232, 176, 60, 255), (166, 114, 34, 255)]
ORANGE = [(255, 176, 110, 255), (240, 132, 74, 255), (178, 78, 56, 255)]
RED = [(250, 128, 124, 255), (214, 62, 80, 255), (148, 34, 60, 255)]
PINK = [(255, 196, 216, 255), (238, 130, 172, 255), (178, 74, 124, 255)]
GREEN = [(200, 226, 122, 255), (126, 170, 64, 255), (80, 118, 48, 255)]
BROWN = [(140, 96, 74, 255), (98, 62, 54, 255), (66, 42, 42, 255)]
# 每款的底座和噴口顏色，各 4 個階段
COLORS = {
    "": ([WOOD, METAL, METAL, GOLD], [WOOD, METAL, ORANGE, GOLD]),
    "candy_": ([METAL, METAL, METAL, GOLD], [RED, RED, RED, GOLD]),
    "cat_": ([ORANGE, ORANGE, RED, GOLD], [PINK, PINK, PINK, GOLD]),
    "forest_": ([BROWN, BROWN, BROWN, BROWN], [GREEN, GREEN, GREEN, GREEN]),
    "space_": ([METAL, METAL, METAL, GOLD], [METAL, METAL, METAL, GOLD]),
}
# 各階段：圖寬、地面那一排、舊管子的中間
WIDTHS = [28, 32, 40, 48]
GROUND = [34, 40, 46, 58]
OLD_PIPES = [28, 32, 40, 48]
# 各階段噴口裡有幾顆飼料、顆粒之間空幾格。左右留白和間距一樣大，噴口的寬度由這兩個數字算出來
# 箱子寬度是單數就用第一組，雙數用第二組，噴口才能剛好對齊箱子正中間
GRAINS_ODD = [(3, 2), (3, 3), (4, 3), (5, 3)]
GRAINS_EVEN = [(4, 2), (4, 2), (6, 2), (8, 2)]
# 預設款的上蓋和管子一樣寬，分不出來，直接寫箱子有幾排（管子接頭凸起來的那幾排不算）
DEFAULT_KEEP = [22, 27, 33, 45]
# 噴口在地面下幾格（貼齊土牆下緣）、多高；底座多高
NOZZLE_DOWN = 14
NOZZLE_HEIGHT = 7
BASE_HEIGHT = 5


def make(skin, stage):
    old = Image.open(os.path.join(SOURCE, "feeder_%s%d.png" % (skin, stage + 1))).convert("RGBA")
    alpha = old.getchannel("A").load()
    # 管子最高的那一排以上才是箱子
    keep = next(y for y in range(old.height) if any(alpha[x, y] for x in range(OLD_PIPES[stage] - 1, old.width)))
    if skin == "":
        keep = DEFAULT_KEEP[stage]
    box = old.crop((0, 0, WIDTHS[stage], keep))
    solid = [x for x in range(box.width) if box.getpixel((x, keep - 1))[3]]
    ground = GROUND[stage] + 2
    down = ground - BASE_HEIGHT + 1 - keep
    image = Image.new("RGBA", (WIDTHS[stage], GROUND[stage] + NOZZLE_DOWN + NOZZLE_HEIGHT))
    image.alpha_composite(box, (0, down))
    draw = ImageDraw.Draw(image)
    base, trim = COLORS[skin][0][stage], COLORS[skin][1][stage]
    left, right = max(0, solid[0] - 1), min(image.width - 1, solid[-1] + 1)
    top = ground - BASE_HEIGHT + 1
    draw.rectangle((left, top, right, ground - 1), fill=INK)
    draw.rectangle((left + 1, top + 1, right - 1, ground - 2), fill=base[1])
    draw.line((left + 1, top + 1, right - 2, top + 1), fill=base[0])
    draw.line((right - 1, top + 1, right - 1, ground - 2), fill=base[2])

    count, gap = (GRAINS_ODD if (right - left) % 2 == 0 else GRAINS_EVEN)[stage]
    width = count + (count + 1) * gap + 4
    x0 = (left + right + 1 - width) // 2
    x1, y0 = x0 + width - 1, GROUND[stage] + NOZZLE_DOWN
    y1 = y0 + NOZZLE_HEIGHT - 1
    draw.rectangle((x0, y0, x1, y1), fill=INK)
    draw.line((x0 + 1, y0 + 1, x1 - 1, y0 + 1), fill=trim[0])
    draw.line((x0 + 1, y0 + 2, x0 + 1, y1 - 1), fill=trim[1])
    draw.line((x1 - 1, y0 + 2, x1 - 1, y1 - 1), fill=trim[2])
    draw.rectangle((x0 + 2, y0 + 2, x1 - 2, y1), fill=HOLE)
    for i in range(count):
        image.putpixel((x0 + 2 + gap + i * (gap + 1), y0 + 4), FOOD)
    return image, down


def main():
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    for skin in COLORS:
        downs = []
        for stage in range(4):
            image, down = make(skin, stage)
            image.save(os.path.join(folder, "feeder_%s%d.png" % (skin, stage + 1)))
            downs.append(down)
        print(skin or "default", "箱子往下移", downs)


if __name__ == "__main__":
    main()
