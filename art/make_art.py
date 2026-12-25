from PIL import Image, ImageDraw, ImageFont
import random

# ---------- 調色盤（參考原作的配色風格：深紫外框、青綠天空、墨綠水域、粉紅點綴、奶油色介面） ----------
PAL = {
    "K": (42, 27, 45),      # 外框
    "S": (247, 212, 178),   # 皮膚
    "s": (222, 160, 130),   # 皮膚陰影
    "C": (240, 128, 150),   # 腮紅
    "M": (118, 214, 178),   # 薄荷色頭髮
    "m": (66, 158, 136),    # 頭髮陰影
    "G": (140, 146, 168),   # 護目鏡框
    "g": (170, 236, 244),   # 鏡片
    "W": (252, 242, 214),   # 白 / 奶油
    "O": (246, 150, 70),    # 橘色連帽衫
    "o": (200, 98, 50),     # 連帽衫陰影
    "P": (60, 66, 112),     # 褲子
    "B": (98, 58, 44),      # 靴子
    # 微生物
    "1": (124, 200, 98),    # 綠
    "2": (70, 146, 74),     # 深綠
    "3": (198, 240, 150),   # 亮綠
    "4": (34, 92, 56),      # 細胞核
    "5": (244, 130, 160),   # 粉紅
    "6": (196, 80, 116),    # 深粉
    "7": (255, 196, 212),   # 淺粉
    "8": (96, 190, 230),    # 藍
    "9": (52, 120, 176),    # 深藍
    "0": (190, 236, 252),   # 淺藍
    "Y": (248, 206, 80),    # 黃
    "V": (178, 132, 230),   # 紫
    "v": (120, 80, 176),    # 深紫
    "U": (226, 204, 252),   # 淺紫
    "y": (206, 150, 40),    # 深黃
    "L": (255, 240, 170),   # 淺黃
    # 垃圾
    "R": (214, 72, 92),     # 紅
    "r": (150, 44, 64),     # 深紅
    "A": (176, 182, 196),   # 灰
    "a": (110, 116, 136),   # 深灰
    "N": (128, 84, 60),     # 棕
    "n": (88, 54, 40),      # 深棕
    "T": (120, 200, 170),   # 玻璃
    "t": (70, 140, 120),    # 玻璃陰影
}

def sprite(rows):
    w = max(len(r) for r in rows)
    img = Image.new("RGBA", (w, len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != ".":
                img.putpixel((x, y), PAL[ch] + (255,))
    return img

# ---------- 角色（原創：薄荷色頭髮、護目鏡、橘色連帽衫） ----------
HERO_IDLE = [
    "................",
    ".....KKKKKK.....",
    "...KKMMMMMMKK...",
    "..KMMMMMMMMMMK..",
    "..KGGGGGGGGGGK..",
    ".KMGggGGGGggGMK.",
    ".KMMGGGGGGGGMMK.",
    ".KMSSSSSSSSSSMK.",
    ".KmSKSSSSSSKSmK.",
    ".KmSKSSSSSSKSmK.",
    "..KCSSSSSSSSCK..",
    "...KSSSKKSSSK...",
    "....KKSSSSKK....",
    "...KOOOWWOOOK...",
    "..KOOOOWWOOOOK..",
    ".KOKOOOOOOOOKOK.",
    ".KOKOOOOOOOOKOK.",
    ".KSKooOOOOooKSK.",
    "..KKKooooooKKK..",
    "...KPPPPPPPPK...",
    "...KPPPKKPPPK...",
    "...KPPK..KPPK...",
    "...KBBK..KBBK...",
    "..KKKKK..KKKKK..",
]

HERO_WALK = HERO_IDLE[:20] + [
    "...KPPPKKPPK....",
    "..KPPK...KPPK...",
    "..KBBK...KBBK...",
    ".KKKK.....KKKK..",
]

# 釣魚姿勢：雙手往前握竿
HERO_FISH = HERO_IDLE[:15] + [
    ".KOKOOOOOOOOKKK.",
    ".KOKOOOOOOOOKSSK",
    ".KSKooOOOOooKSSK",
    "..KKKooooooKKKK.",
] + HERO_IDLE[19:]

# ---------- 魚 ----------
FISH_BODY = [
    "....KKKKK.......",
    "..KKBBSBBKK...KK",
    ".KBBBBSBBBBK.KBK",
    "KBHKBBSBBBBBKBBK",
    "KBKKBBSBBBBBBBBK",
    "KBBBBBSBbBBBKBBK",
    ".KBBBBSBBBbK.KBK",
    "..KKbbSbbbKK..KK",
    "....KKKKK.......",
]

def recolor(rows, mapping):
    return ["".join(mapping.get(c, c) for c in r) for r in rows]

FISH = {
    "orange": recolor(FISH_BODY, {"B": "O", "b": "o", "S": "O", "H": "W"}),
    "blue": recolor(FISH_BODY, {"B": "8", "b": "9", "S": "W", "H": "W"}),
    "puffer": [
        ".....K..K.....",
        "...K.KKKK.K...",
        "...KKYYYYKK...",
        "..KYYYYYYYYK..",
        ".KYWKYYYYYYYKKK",
        ".KYKKYYYYYYYYYK",
        "KKYYYYYYYYYKKYK",
        ".KYY55YYYYYYKKK",
        ".KLLLLLLLLLLK..",
        "..KLLLLLLLLK...",
        "...KKLLLLKK....",
        "...K.KKKK.K....",
    ],
    "angel": [
        "......K.......",
        ".....KVK......",
        "....KVVVK.....",
        "...KVVUVVK....",
        "..KVVVUVVVK.KK",
        ".KVWKVVUVVVKVK",
        "KVVKKVVUVVVVVK",
        ".KVVVVVUVVVKVK",
        "..KVVVVUVvK.KK",
        "...KVVVUvK....",
        "....KVVvK.....",
        ".....KvK......",
        "......K.......",
    ],
}

# ---------- 垃圾 ----------
JUNK = {
    "can": [
        "...KKKKKK...",
        "..KAAAAAAK..",
        "..KaAAAAaK..",
        "..KRRRRRRK..",
        "..KRWWRRrK..",
        "..KRWRRRrK..",
        "..KRRRRRrK..",
        "..KRWWWRrK..",
        "..KRRRRRrK..",
        "..KaAAAAaK..",
        "...KKKKKK...",
    ],
    "boot": [
        "..KKKKKK....",
        "..KNNNNnK...",
        "..KNWWNnK...",
        "..KNNNNnK...",
        "..KNWWNnK...",
        "..KNNNNnKK..",
        "..KNNNNNNnK.",
        ".KNNNNNNNNnK",
        ".KnnnnnnnnnK",
        ".KKKKKKKKKKK",
    ],
    "bottle": [
        "....KKK.....",
        "....KNK.....",
        "....KTK.....",
        "...KTTtK....",
        "..KTTTTtK...",
        "..KTWWWtK...",
        "..KTWnWtK...",
        "..KTWWWtK...",
        "..KTTTTtK...",
        "..KTTTttK...",
        "...KKKKK....",
    ],
    "gear": [
        "....KKKK....",
        ".KK.KAAK.KK.",
        ".KAKKAAKKAK.",
        "..KAAAAAAK..",
        "KKKAAKKAAKKK",
        "KAAAK..KAAaK",
        "KAAAK..KAaaK",
        "KKKAAKKAaKKK",
        "..KAAAaaaK..",
        ".KAKKaaKKaK.",
        ".KK.KaaK.KK.",
        "....KKKK....",
    ],
}

# ---------- 磁鐵 ----------
MAGNET = [
    "..KKKKKKKK..",
    ".KRRRRRRRrK.",
    "KRRWKKKKRRrK",
    "KRRK....KRrK",
    "KRRK....KRrK",
    "KAAK....KAaK",
    "KAAK....KAaK",
    "KKKK....KKKK",
]

# ---------- 小字型 3x5 ----------
FONT = {
    "0": ["111", "101", "101", "101", "111"],
    "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"],
    "3": ["111", "001", "111", "001", "111"],
    "4": ["101", "101", "111", "001", "001"],
    "5": ["111", "100", "111", "001", "111"],
    "6": ["111", "100", "111", "101", "111"],
    "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"],
    "9": ["111", "101", "111", "001", "111"],
    "L": ["100", "100", "100", "100", "111"],
    "v": ["000", "101", "101", "101", "010"],
    ".": ["000", "000", "000", "000", "010"],
}

def draw_text(img, x, y, text, color, outline=PAL["K"]):
    px = img.load()
    def dot(cx, cy, c):
        if 0 <= cx < img.width and 0 <= cy < img.height:
            px[cx, cy] = c + (255,)
    for pass_ in (0, 1):
        cx = x
        for ch in text:
            g = FONT[ch]
            for gy, row in enumerate(g):
                for gx, v in enumerate(row):
                    if v == "1":
                        if pass_ == 0:
                            for dx in (-1, 0, 1):
                                for dy in (-1, 0, 1):
                                    dot(cx + gx + dx, y + gy + dy, outline)
                        else:
                            dot(cx + gx, y + gy, color)
            cx += 4
    return x + 4 * len(text)

def paste(base, spr, x, y):
    base.alpha_composite(spr, (x, y))

# ---------- 素材表 ----------
def make_sheet():
    W, H = 150, 96
    sheet = Image.new("RGBA", (W, H), (252, 239, 199, 255))
    d = ImageDraw.Draw(sheet)
    d.rectangle([0, 0, W - 1, H - 1], outline=PAL["K"])
    # 角色三格
    for i, rows in enumerate([HERO_IDLE, HERO_WALK, HERO_FISH]):
        paste(sheet, sprite(rows), 6 + i * 22, 6)
    paste(sheet, sprite(MAGNET), 76, 14)
    # 微生物
    for i, rows in enumerate(FISH.values()):
        paste(sheet, sprite(rows), 6 + i * 20, 38)
    # 垃圾
    for i, rows in enumerate(JUNK.values()):
        paste(sheet, sprite(rows), 6 + i * 20, 62)
    # 介面元件示範：經驗條、金幣
    d.rectangle([92, 38, 144, 46], fill=PAL["K"])
    d.rectangle([94, 40, 142, 44], fill=(31, 63, 95))
    d.rectangle([94, 40, 118, 44], fill=(232, 90, 122))
    coin(sheet, 94, 52)
    draw_text(sheet, 106, 54, "42", PAL["W"])
    draw_text(sheet, 94, 66, "Lv.3", PAL["W"])
    big = sheet.resize((W * 6, H * 6), Image.NEAREST)
    # 標籤
    font = ImageFont.truetype("/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc", 22, index=0)
    bd = ImageDraw.Draw(big)
    labels = [
        (6 * 6, 31 * 6, "待機"), (28 * 6, 31 * 6, "走路"), (50 * 6, 31 * 6, "釣魚"), (74 * 6, 31 * 6, "磁鐵"),
        (6 * 6, 53 * 6, "魚 ×4"), (6 * 6, 74 * 6, "垃圾 ×4"), (92 * 6, 76 * 6, "介面元件"),
    ]
    for x, y, t in labels:
        bd.text((x, y), t, fill=PAL["K"], font=font)
    big.save("sprite_sheet.png")

def coin(img, x, y):
    c = [
        "..KKKK..",
        ".KYYYYK.",
        "KYLYYyyK",
        "KYLYKyyK",
        "KYLYKyyK",
        "KYYYYyyK",
        ".KyyyyK.",
        "..KKKK..",
    ]
    paste(img, sprite(c), x, y)

# ---------- 遊戲畫面示意圖 ----------
def make_scene():
    random.seed(7)
    W, H = 240, 160
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    # 天空
    d.rectangle([0, 0, W, 56], fill=(47, 179, 191))
    d.rectangle([0, 30, W, 56], fill=(66, 192, 200))
    # 雲
    for cx, cy, r in [(40, 22, 8), (52, 18, 10), (64, 23, 7), (170, 28, 7), (182, 24, 9), (194, 29, 6)]:
        d.ellipse([cx - r, cy - r // 2, cx + r, cy + r // 2 + 2], fill=(251, 238, 198))
        d.line([cx - r + 2, cy + r // 2 + 2, cx + r - 2, cy + r // 2 + 2], fill=(233, 214, 166))
    # 遠景樹林
    for x in range(0, W, 1):
        h = 6 + int(4 * abs(((x * 7) % 23) - 11) / 11) + (3 if (x // 9) % 2 else 0)
        d.line([x, 56 - h, x, 56], fill=(52, 150, 160))
    for x in range(0, W, 1):
        h = 3 + int(3 * abs(((x * 5) % 17) - 8) / 8)
        d.line([x, 56 - h, x, 56], fill=(40, 128, 140))
    # 地面：草 + 泥土磚
    d.rectangle([0, 55, W, 58], fill=(108, 194, 74))
    d.line([0, 59, W, 59], fill=(63, 143, 58))
    for x in range(0, W, 3):
        if (x // 3) % 3 == 0:
            d.point((x, 54), fill=(108, 194, 74))
    d.rectangle([0, 60, W, 70], fill=(122, 75, 58))
    for row, yy in enumerate([60, 65]):
        off = 0 if row == 0 else 6
        for x in range(-off, W, 12):
            d.line([x, yy, x, yy + 4], fill=(90, 51, 40))
            d.line([x + 1, yy, x + 10, yy], fill=(154, 102, 80))
    d.line([0, 70, W, 70], fill=(90, 51, 40))
    # 草從邊緣垂下
    for x in range(2, W, 7):
        d.line([x, 60, x, 60 + (x % 3) + 1], fill=(63, 143, 58))
    # 水面
    d.line([0, 71, W, 71], fill=(150, 220, 180))
    bands = [(72, (42, 138, 90)), (90, (34, 120, 80)), (112, (28, 104, 72)), (134, (23, 86, 64))]
    for i, (yy, col) in enumerate(bands):
        y2 = bands[i + 1][0] if i + 1 < len(bands) else H
        d.rectangle([0, yy, W, y2], fill=col)
    # 水面波光
    for _ in range(30):
        x, y = random.randrange(W), random.randrange(73, 80)
        d.line([x, y, x + 3, y], fill=(80, 170, 120))
    # 海底岩石剪影
    floor = []
    y = 146
    for x in range(W):
        y += random.choice([-1, 0, 0, 1])
        y = max(138, min(154, y))
        floor.append(y)
    for x, fy in enumerate(floor):
        d.line([x, fy, x, H], fill=(24, 70, 66))
    for x, fy in enumerate(floor):
        d.point((x, fy), fill=(40, 100, 90))
    # 海底大石頭
    d.polygon([(170, 160), (178, 128), (196, 120), (214, 126), (222, 160)], fill=(30, 82, 76))
    d.line([(178, 128), (196, 120), (214, 126)], fill=(46, 110, 100))
    d.polygon([(10, 160), (16, 136), (30, 130), (44, 140), (48, 160)], fill=(30, 82, 76))
    # 氣泡
    for _ in range(8):
        x, y = random.randrange(10, W - 10), random.randrange(84, 135)
        d.ellipse([x, y, x + 3, y + 3], outline=(110, 200, 150))
    # 小木屋
    house_x = 22
    d.rectangle([house_x, 34, house_x + 40, 55], fill=PAL["K"])
    d.rectangle([house_x + 1, 35, house_x + 39, 55], fill=(214, 160, 110))
    for yy in range(37, 55, 3):
        d.line([house_x + 1, yy, house_x + 39, yy], fill=(176, 120, 80))
    d.polygon([(house_x - 4, 35), (house_x + 20, 20), (house_x + 44, 35)], fill=PAL["K"])
    d.polygon([(house_x - 1, 34), (house_x + 20, 22), (house_x + 41, 34)], fill=(232, 90, 122))
    d.line([(house_x + 4, 32), (house_x + 20, 23), (house_x + 36, 32)], fill=(250, 140, 160))
    d.rectangle([house_x + 6, 42, house_x + 15, 55], fill=PAL["K"])
    d.rectangle([house_x + 7, 43, house_x + 14, 55], fill=(110, 70, 50))
    d.rectangle([house_x + 22, 40, house_x + 34, 49], fill=PAL["K"])
    d.rectangle([house_x + 23, 41, house_x + 33, 48], fill=(170, 236, 244))
    d.line([house_x + 28, 41, house_x + 28, 48], fill=PAL["K"])
    # 碼頭木板
    d.rectangle([110, 53, 160, 56], fill=PAL["K"])
    d.rectangle([111, 53, 159, 55], fill=(176, 120, 80))
    for x in range(114, 160, 6):
        d.point((x, 54), fill=(120, 80, 56))
    d.rectangle([114, 57, 116, 75], fill=(98, 58, 44))
    d.rectangle([154, 57, 156, 75], fill=(98, 58, 44))
    # 角色（釣魚中）
    hx, hy = 128, 30
    paste(img, sprite(HERO_FISH), hx, hy)
    # 釣竿與線
    tip = (158, 26)
    d.line([(hx + 15, hy + 17), tip], fill=(98, 58, 44))
    d.line([(hx + 15, hy + 16), (tip[0] - 1, tip[1])], fill=(150, 100, 70))
    mag = sprite(MAGNET)
    my = 112
    d.line([tip, (tip[0], my)], fill=(252, 242, 214))
    paste(img, mag, tip[0] - 6, my)
    # 集中力倒數條（角色頭上）
    d.rectangle([hx - 2, hy - 7, hx + 17, hy - 3], fill=PAL["K"])
    d.rectangle([hx - 1, hy - 6, hx + 16, hy - 4], fill=(31, 63, 95))
    d.rectangle([hx - 1, hy - 6, hx + 10, hy - 4], fill=(248, 206, 80))
    # 魚（有些往右游，就水平翻轉）
    spots = [(30, 92, "orange", False), (72, 118, "blue", True), (196, 96, "puffer", False),
             (104, 100, "angel", True), (60, 82, "orange", True)]
    for x, y, k, flip in spots:
        s = sprite(FISH[k])
        if flip:
            s = s.transpose(Image.FLIP_LEFT_RIGHT)
        paste(img, s, x, y)
    # 點擊提示
    d.line([(37, 88), (37, 86)], fill=(252, 242, 214))
    d.line([(32, 90), (30, 89)], fill=(252, 242, 214))
    d.line([(42, 90), (44, 89)], fill=(252, 242, 214))
    # 海底的垃圾
    paste(img, sprite(JUNK["boot"]), 96, 142)
    paste(img, sprite(JUNK["can"]), 226, 146)
    # HUD
    draw_text(img, 4, 4, "Lv.3", PAL["W"])
    d.rectangle([24, 3, 140, 9], fill=PAL["K"])
    d.rectangle([25, 4, 139, 8], fill=(31, 63, 95))
    d.rectangle([25, 4, 70, 8], fill=(232, 90, 122))
    d.line([25, 4, 70, 4], fill=(250, 140, 160))
    coin(img, 192, 2)
    draw_text(img, 203, 4, "000042", PAL["W"])
    # 外框
    d.rectangle([0, 0, W - 1, H - 1], outline=PAL["K"])
    img.resize((W * 4, H * 4), Image.NEAREST).save("scene_mockup.png")

make_sheet()
make_scene()
print("ok")

# ---------- 匯出單張素材（1 倍原始尺寸，給遊戲直接用） ----------
def export_sprites(out_dir):
    import os
    os.makedirs(out_dir, exist_ok=True)
    items = {
        "hero_idle": HERO_IDLE, "hero_walk": HERO_WALK, "hero_fish": HERO_FISH,
        "magnet": MAGNET,
    }
    for k, v in FISH.items():
        items["fish_" + k] = v
    for k, v in JUNK.items():
        items["junk_" + k] = v
    for name, rows in items.items():
        sprite(rows).save(os.path.join(out_dir, name + ".png"))
    print("exported", len(items), "sprites")

import sys
if len(sys.argv) > 1:
    export_sprites(sys.argv[1])
