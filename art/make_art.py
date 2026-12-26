from PIL import Image, ImageDraw, ImageFont
import os
import random
import sys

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

# 側面走路（面向右，遊戲裡往左走時水平翻轉）：雙腳併攏、跨步兩格
HERO_SIDE_1 = [
    "................",
    ".....KKKKKK.....",
    "...KKMMMMMMKK...",
    "..KMMMMMMMMMMK..",
    "..KMMGGGGGGGGK..",
    ".KMMGGGGGGGggGK.",
    ".KMMGGGGGGGggGK.",
    ".KMMMMSSSSSSSK..",
    ".KmMMSSSSSKSSK..",
    ".KmmMSSSSSKSSK..",
    "..KmmSSSSCSSSK..",
    "...KmSSSSSSSK...",
    "....KKSSSSKK....",
    "....KOOOOOWK....",
    "...KOOOOOOWK....",
    "...KOOKKOOOK....",
    "...KOKOOKOOK....",
    "...KoKOOKooK....",
    "...KoKSSKooK....",
    "....KPKKPPPK....",
    "....KPPPPPPK....",
    "....KPPPPPK.....",
    "....KBBBBBBK....",
    "....KKKKKKKK....",
]
HERO_SIDE_2 = HERO_SIDE_1[:15] + [
    "...KOOOOOOOK....",
    "...KOOKOOOKKK...",
    "...KoooKOOSSK...",
    "...KooooKKKKK...",
    "....KPPPKKPK....",
    "...KPPPKKPPPK...",
    "..KPPK...KPPK...",
    "..KBBK...KBBBK..",
    "..KKKK...KKKKK..",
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

# ---------- 標籤字型（只用在素材表的中文標籤，不影響遊戲素材） ----------
def label_font_paths():
    # Windows：系統字型資料夾，以及「只為我安裝」的使用者字型資料夾
    win_dirs = [os.path.join(os.environ.get("WINDIR", "C:\\Windows"), "Fonts")]
    if os.environ.get("LOCALAPPDATA"):
        win_dirs.append(os.path.join(os.environ["LOCALAPPDATA"], "Microsoft", "Windows", "Fonts"))
    # 依序是微軟正黑體粗體、正黑體、微軟雅黑粗體、雅黑、細明體
    win_names = ["msjhbd.ttc", "msjh.ttc", "msyhbd.ttc", "msyh.ttc", "mingliu.ttc"]
    linux_paths = [
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc",
        "/usr/share/fonts/noto-cjk/NotoSansCJK-Bold.ttc",
        "/usr/share/fonts/google-noto-cjk/NotoSansCJK-Bold.ttc",
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
        "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc",
    ]
    return linux_paths + [os.path.join(d, n) for d in win_dirs for n in win_names]

def load_label_font(size):
    for path in label_font_paths():
        try:
            return ImageFont.truetype(path, size, index=0)
        except OSError:
            continue
    return None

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
    font = load_label_font(22)
    if font is None:
        # 沒有中文字型時只省略標籤，圖案照常產生
        print("找不到中文字型，素材表不加文字標籤", file=sys.stderr)
    bd = ImageDraw.Draw(big)
    labels = [
        (6 * 6, 31 * 6, "待機"), (28 * 6, 31 * 6, "走路"), (50 * 6, 31 * 6, "釣魚"), (74 * 6, 31 * 6, "磁鐵"),
        (6 * 6, 53 * 6, "魚 ×4"), (6 * 6, 74 * 6, "垃圾 ×4"), (92 * 6, 76 * 6, "介面元件"),
    ]
    if font is not None:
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

# ---------- 場景與設備素材 ----------
# 擺放位置（素材左上角在 240x160 畫面的座標），總覽圖和遊戲都照這份擺。
# 餵食器和撈網四個階段的地面線不同高，所以記的是「地面錨點」：
# (畫面 x, 地面 y)，對齊素材裡的 (anchor_x, anchor_y)。
HOUSE_POS = (18, 20)
DOCK_POS = (110, 53)
GROUND_Y = 55
FEEDER_X = 88
NET_X = 182

def blank(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))

def outlined(img):
    """在圖案外圍補一圈 1 像素深紫外框（只補上下左右，角落保持階梯狀）。"""
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(img.height):
        for x in range(img.width):
            if src[x, y][3]:
                continue
            for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                if 0 <= nx < img.width and 0 <= ny < img.height and src[nx, ny][3]:
                    dst[x, y] = PAL["K"] + (255,)
                    break
    return out

def make_background():
    """天空、雲、樹林、地面、水域、海底。不含小木屋、碼頭、氣泡和介面。"""
    # 自己的亂數，種子和 make_scene 相同，海底形狀才會和示意圖一樣
    rng = random.Random(7)
    W, H = 240, 160
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 56], fill=(47, 179, 191))
    d.rectangle([0, 30, W, 56], fill=(66, 192, 200))
    for cx, cy, r in [(40, 22, 8), (52, 18, 10), (64, 23, 7), (170, 28, 7), (182, 24, 9), (194, 29, 6)]:
        d.ellipse([cx - r, cy - r // 2, cx + r, cy + r // 2 + 2], fill=(251, 238, 198))
        d.line([cx - r + 2, cy + r // 2 + 2, cx + r - 2, cy + r // 2 + 2], fill=(233, 214, 166))
    for x in range(W):
        h = 6 + int(4 * abs(((x * 7) % 23) - 11) / 11) + (3 if (x // 9) % 2 else 0)
        d.line([x, 56 - h, x, 56], fill=(52, 150, 160))
    for x in range(W):
        h = 3 + int(3 * abs(((x * 5) % 17) - 8) / 8)
        d.line([x, 56 - h, x, 56], fill=(40, 128, 140))
    d.rectangle([0, 55, W, 58], fill=(108, 194, 74))
    d.line([0, 59, W, 59], fill=(63, 143, 58))
    for x in range(0, W, 9):
        d.point((x, 54), fill=(108, 194, 74))
    d.rectangle([0, 60, W, 70], fill=(122, 75, 58))
    for row, yy in enumerate([60, 65]):
        for x in range(-6 * row, W, 12):
            d.line([x, yy, x, yy + 4], fill=(90, 51, 40))
            d.line([x + 1, yy, x + 10, yy], fill=(154, 102, 80))
    d.line([0, 70, W, 70], fill=(90, 51, 40))
    for x in range(2, W, 7):
        d.line([x, 60, x, 60 + (x % 3) + 1], fill=(63, 143, 58))
    d.line([0, 71, W, 71], fill=(150, 220, 180))
    for yy, col in [(72, (42, 138, 90)), (90, (34, 120, 80)), (112, (28, 104, 72)), (134, (23, 86, 64))]:
        d.rectangle([0, yy, W, H], fill=col)
    for _ in range(30):
        x, y = rng.randrange(W), rng.randrange(73, 80)
        d.line([x, y, x + 3, y], fill=(80, 170, 120))
    floor = []
    y = 146
    for x in range(W):
        y = max(138, min(154, y + rng.choice([-1, 0, 0, 1])))
        floor.append(y)
    for x, fy in enumerate(floor):
        d.line([x, fy, x, H], fill=(24, 70, 66))
        d.point((x, fy), fill=(40, 100, 90))
    d.polygon([(170, 160), (178, 128), (196, 120), (214, 126), (222, 160)], fill=(30, 82, 76))
    d.line([(178, 128), (196, 120), (214, 126)], fill=(46, 110, 100))
    d.polygon([(10, 160), (16, 136), (30, 130), (44, 140), (48, 160)], fill=(30, 82, 76))
    return img

def make_house():
    """小木屋，49x36。照示意圖，多了門把和屋簷陰影。"""
    img = blank(49, 36)
    d = ImageDraw.Draw(img)
    d.rectangle([4, 14, 44, 35], fill=PAL["K"])
    d.rectangle([5, 15, 43, 35], fill=(214, 160, 110))
    for yy in range(17, 35, 3):
        d.line([5, yy, 43, yy], fill=(176, 120, 80))
    d.line([5, 16, 43, 16], fill=(176, 120, 80))
    d.polygon([(0, 15), (24, 0), (48, 15)], fill=PAL["K"])
    d.polygon([(3, 14), (24, 2), (45, 14)], fill=(232, 90, 122))
    d.line([(8, 12), (24, 3), (40, 12)], fill=(250, 140, 160))
    d.rectangle([10, 22, 19, 35], fill=PAL["K"])
    d.rectangle([11, 23, 18, 35], fill=(110, 70, 50))
    d.point((17, 29), fill=PAL["Y"])
    d.rectangle([26, 20, 38, 29], fill=PAL["K"])
    d.rectangle([27, 21, 37, 28], fill=PAL["g"])
    d.line([32, 21, 32, 28], fill=PAL["K"])
    return img

def make_dock():
    """碼頭，51x23。木樁下端 5 像素在水面下。"""
    img = blank(51, 23)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 50, 3], fill=PAL["K"])
    d.rectangle([1, 0, 49, 2], fill=(176, 120, 80))
    for x in range(4, 50, 6):
        d.point((x, 1), fill=(120, 80, 56))
    for x in (4, 44):
        d.rectangle([x, 4, x + 2, 22], fill=PAL["B"])
    return img

# 餵食器四階段：(桶寬, 桶高, 桶身色, 桶身陰影, 蓋子色, 蓋子陰影)
FEEDER_STAGES = [
    (10, 8, "N", "n", "Y", "y"),
    (12, 11, "A", "a", "O", "o"),
    (16, 14, "8", "9", "O", "o"),
    (20, 18, "5", "6", "Y", "y"),
]

def make_feeder(stage):
    """餵食器（stage 1~4）。站在草地上，管子垂到水面撒飼料。回傳 (圖, 地面錨點)。"""
    bw, bh, body, shade, lid, lid_s = FEEDER_STAGES[stage - 1]
    top = 6 if stage == 4 else 4          # 蓋子（第 4 階段多一顆燈）
    legs = 5
    w = bw + 8
    ground = top + bh + legs
    img = blank(w, ground + 17)
    d = ImageDraw.Draw(img)
    x0, x1 = 2, 1 + bw
    y0, y1 = top, top + bh - 1
    pipe = x1 + 2                          # 管子在右側往下
    # 腳架
    for x in (x0 + 1, x1 - 2):
        d.rectangle([x, y1 + 1, x + 1, ground], fill=PAL["B"])
    # 出料管：從桶底往右，再垂到水面
    d.rectangle([x1 - 3, y1 + 1, pipe + 1, y1 + 2], fill=PAL["A"])
    d.rectangle([pipe, y1 + 1, pipe + 1, ground + 12], fill=PAL["A"])
    d.line([pipe + 1, y1 + 2, pipe + 1, ground + 12], fill=PAL["a"])
    d.rectangle([pipe - 1, ground + 12, pipe + 2, ground + 13], fill=PAL["a"])
    # 桶身
    d.rectangle([x0, y0, x1, y1], fill=PAL[body])
    d.rectangle([x1 - 1 - stage // 3, y0, x1, y1], fill=PAL[shade])
    d.line([x0, y1, x1, y1], fill=PAL[shade])
    # 蓋子
    d.rectangle([x0 - 1, y0 - 2, x1 + 1, y0 - 1], fill=PAL[lid])
    d.line([x0 - 1, y0 - 1, x1 + 1, y0 - 1], fill=PAL[lid_s])
    if stage >= 2:
        mid = (x0 + x1) // 2
        d.rectangle([mid, y0 - 3, mid + 1, y0 - 3], fill=PAL[lid])
    if stage == 4:
        d.rectangle([mid, y0 - 5, mid + 1, y0 - 4], fill=PAL["1"])
    img = outlined(img)
    d = ImageDraw.Draw(img)
    # 蓋子和桶身之間的內框線
    d.line([x0, y0, x1, y0], fill=PAL["K"])
    # 觀察窗：看得到裡面的飼料
    if stage == 1:
        d.rectangle([x0 + 2, y0 + 3, x0 + 6, y0 + 5], fill=PAL["y"])
        d.point([(x0 + 3, y0 + 3), (x0 + 5, y0 + 4)], fill=PAL["L"])
    else:
        wx0, wy0, wx1, wy1 = x0 + 2, y0 + 3, x1 - 3 - stage // 3, y1 - 2
        d.rectangle([wx0, wy0, wx1, wy1], fill=PAL["K"])
        d.rectangle([wx0 + 1, wy0 + 1, wx1 - 1, wy1 - 1], fill=PAL["g"])
        fy = wy0 + 1 + (wy1 - wy0) // 3
        d.rectangle([wx0 + 1, fy, wx1 - 1, wy1 - 1], fill=PAL["y"])
        for y in range(fy, wy1):
            for x in range(wx0 + 1, wx1):
                if (x + y * 2) % 4 == 0:
                    d.point((x, y), fill=PAL["L"])
    # 落下的飼料（沒有外框的小點）
    for dx, dy in [(0, 15), (2, 16)][:1 + stage // 2]:
        d.point((pipe - 1 + dx, ground + dy), fill=PAL["Y"])
    return img, (x0 + bw // 2, ground)

# 自動撈網四階段：(柱高, 橫桿長, 網袋寬, 網袋深, 柱子色, 柱子陰影, 網框色, 網框陰影)
NET_STAGES = [
    (14, 11, 11, 9, "N", "n", "N", "n"),
    (18, 13, 15, 12, "N", "n", "A", "a"),
    (22, 16, 19, 16, "A", "a", "O", "o"),
    (26, 19, 25, 20, "A", "a", "5", "6"),
]

def make_net(stage):
    """自動撈網（stage 1~4）。初版假設：岸上的吊桿把網袋垂在水裡，網袋存魚，
    點擊整台設備收魚。回傳 (圖, 地面錨點)。"""
    ph, arm, nw, nd, post, post_s, rim, rim_s = NET_STAGES[stage - 1]
    px = 3                                 # 柱子左緣
    rope = px + arm                        # 吊繩 x
    top = 4 if stage >= 3 else 2           # 橫桿 y
    ground = top + ph
    net_y = ground + 21                    # 網框 y，在水面下 5 像素
    nx0 = rope - nw // 2
    shift = max(0, 1 - nx0)                # 網袋太寬時整張往右移
    px, rope, nx0 = px + shift, rope + shift, nx0 + shift
    nx1 = nx0 + nw - 1
    img = blank(max(nx1, rope + 2) + 2, net_y + nd + 3)
    d = ImageDraw.Draw(img)
    # 柱子、底座、斜撐、橫桿
    d.rectangle([px, top, px + 1, ground], fill=PAL[post])
    d.line([px + 1, top + 2, px + 1, ground], fill=PAL[post_s])
    d.rectangle([px - 2, ground - 1, px + 3, ground], fill=PAL[post_s])
    d.line([px + 2, top + 6, px + 6, top + 2], fill=PAL[post_s])
    d.rectangle([px - 1, top, rope + 1, top + 1], fill=PAL[post])
    d.line([px + 2, top + 1, rope + 1, top + 1], fill=PAL[post_s])
    if stage >= 3:                         # 馬達
        d.rectangle([px - 1, top - 2, px + 4, top + 2], fill=PAL[rim])
        d.line([px - 1, top + 2, px + 4, top + 2], fill=PAL[rim_s])
    if stage == 4:                         # 運轉燈
        d.point([(px + 1, top - 3), (px + 2, top - 3)], fill=PAL["1"])
    # 網框
    d.rectangle([nx0, net_y, nx1, net_y + 1], fill=PAL[rim])
    d.line([nx0 + 1, net_y + 1, nx1, net_y + 1], fill=PAL[rim_s])
    img = outlined(img)
    d = ImageDraw.Draw(img)
    # 吊繩、分岔的吊帶和網線都用灰色，在水裡和奶油色介面上都看得清楚
    d.line([rope, top + 2, rope, net_y - 5], fill=PAL["A"])
    spread = nw // 2 - 1
    d.line([rope, net_y - 5, rope - spread, net_y - 1], fill=PAL["A"])
    d.line([rope, net_y - 5, rope + spread, net_y - 1], fill=PAL["A"])
    # 網袋：半橢圓輪廓 + 斜格網線，格子之間透明
    cx = (nx0 + nx1) / 2
    y_top = net_y + 3
    inside = set()
    for i in range(nd - 1):
        half = (nw / 2 - 0.5) * (1 - ((i + 0.5) / (nd - 0.5)) ** 2.4) ** 0.5
        for x in range(nx0, nx1 + 1):
            if abs(x - cx) <= half:
                inside.add((x, y_top + i))
    for x, y in inside:
        near = ((x - 1, y), (x + 1, y), (x, y + 1))
        edge = any(n not in inside for n in near)
        u = x - int(cx)
        if edge:
            d.point((x, y), fill=PAL["K"])
        elif (u + y - y_top) % 6 == 0 or (u - y + y_top) % 6 == 0:
            d.point((x, y), fill=PAL["A"])
    return img, (px, ground)

# 磁鐵第 2~4 階段：(寬, 高, 臂寬, 接頭高, 接頭色, 接頭陰影)。第 1 階段是 MAGNET。
MAGNET_STAGES = {
    2: (14, 10, 3, 2, "A", "a"),
    3: (16, 11, 4, 3, "g", "8"),
    4: (18, 13, 4, 3, "Y", "y"),
}

def make_magnet(stage):
    """比較大的磁鐵（stage 2~4），開口朝下。"""
    w, h, arm, tip, tip_c, tip_s = MAGNET_STAGES[stage]
    img = blank(w, h)
    d = ImageDraw.Draw(img)
    d.rectangle([1, 1, w - 2, h - 2], fill=PAL["R"])
    d.line([w - 2, 1, w - 2, h - 2], fill=PAL["r"])
    d.line([3, 2, w - 6, 2], fill=PAL["7"])
    # 接頭
    d.rectangle([1, h - 1 - tip, w - 2, h - 2], fill=PAL[tip_c])
    d.line([w - 2, h - 1 - tip, w - 2, h - 2], fill=PAL[tip_s])
    # 中間挖空、上面兩角削掉
    d.rectangle([1 + arm, 2 + arm - 1, w - 2 - arm, h - 1], fill=(0, 0, 0, 0))
    for x in (1, w - 2):
        img.putpixel((x, 1), (0, 0, 0, 0))
    return outlined(img)

def scene_items():
    """匯出用：檔名 -> 圖。"""
    c = blank(8, 8)
    coin(c, 0, 0)
    items = {"background": make_background(), "house": make_house(), "dock": make_dock(), "coin": c}
    for s in MAGNET_STAGES:
        items["magnet_%d" % s] = make_magnet(s)
    for s in range(1, 5):
        items["feeder_%d" % s] = make_feeder(s)[0]
        items["auto_net_%d" % s] = make_net(s)[0]
    return items

def make_scene_sheet():
    """新素材總覽圖：上面是放進畫面的樣子（第 1、第 4 階段），下面是單張素材。"""
    font = load_label_font(22)
    items = scene_items()
    Z = 4
    out = Image.new("RGBA", (2040, 1470), (252, 239, 199, 255))
    d = ImageDraw.Draw(out)

    def label(x, y, text, color):
        if font is not None:
            d.text((x, y), text, fill=PAL[color], font=font)

    def put(img, x, y):
        out.alpha_composite(img.resize((img.width * Z, img.height * Z), Image.NEAREST), (x, y))

    for col, stage in enumerate((1, 4)):
        sc = items["background"].copy()
        paste(sc, items["house"], *HOUSE_POS)
        paste(sc, items["dock"], *DOCK_POS)
        for x, (img, (ax, ay)) in ((FEEDER_X, make_feeder(stage)), (NET_X, make_net(stage))):
            paste(sc, img, x - ax, GROUND_Y - ay)
        paste(sc, sprite(HERO_IDLE), 128, 30)
        paste(sc, sprite(FISH["orange"]), 60, 96)
        paste(sc, sprite(FISH["blue"]), 130, 120)
        x = 40 + col * 1000
        label(x, 20, "放進畫面：設備第 %d 階段" % stage, "K")
        put(sc, x, 56)

    def row(names, x, bottom, gap):
        for name, title in names:
            img = items[name]
            put(img, x, bottom - img.height * Z)
            label(x, bottom + 8, title, "K")
            label(x, bottom + 36, "%d×%d" % img.size, "a")
            x += max(img.width * Z, 110) + gap

    row([("house", "小木屋"), ("dock", "碼頭"), ("coin", "金幣")], 40, 920, 50)
    row([("feeder_%d" % s, "餵食器 %d" % s) for s in range(1, 5)], 40, 1370, 40)
    row([("auto_net_%d" % s, "自動撈網 %d" % s) for s in range(1, 5)], 1040, 1370, 60)
    label(1040, 760, "背景 240×160：即上方畫面的底圖，單獨存成 background.png", "K")
    label(1040, 800, "本圖一律放大 4 倍，尺寸標示為原始像素", "a")
    out.convert("RGB").save("scene_sheet.png")

make_sheet()
make_scene()
make_scene_sheet()
print("ok")

# ---------- 匯出單張素材（1 倍原始尺寸，給遊戲直接用） ----------
def export_sprites(out_dir):
    import os
    os.makedirs(out_dir, exist_ok=True)
    items = {
        "hero_idle": HERO_IDLE, "hero_walk": HERO_WALK, "hero_fish": HERO_FISH,
        "hero_side_1": HERO_SIDE_1, "hero_side_2": HERO_SIDE_2,
        "magnet": MAGNET,
    }
    for k, v in FISH.items():
        items["fish_" + k] = v
    for k, v in JUNK.items():
        items["junk_" + k] = v
    for name, rows in items.items():
        sprite(rows).save(os.path.join(out_dir, name + ".png"))
    extra = scene_items()
    for name, img in extra.items():
        img.save(os.path.join(out_dir, name + ".png"))
    print("exported", len(items) + len(extra), "sprites")

import sys
if len(sys.argv) > 1:
    export_sprites(sys.argv[1])
