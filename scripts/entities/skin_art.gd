class_name SkinArt
extends RefCounted
## 小木屋和設備每款外觀的圖。人物的圖在 HeroArt。

const FILES := {"feeder": "feeder", "net": "auto_net", "magnet": "magnet"}

## 圖要一直留著：只在畫的時候載入的話，畫完就被釋放，畫面上會變成白色方塊
static var _textures := {}


## 下雪的場景用屋頂積雪的那一張。
static func house(skin: String, has_snow := false) -> Texture2D:
	return _load(("house" if skin == Wardrobe.FIRST else "house_" + skin) + ("_snow" if has_snow else ""))


## 設備某個階段的圖。磁鐵不能換外觀，不用給 skin。
static func equipment(id: String, stage: int, skin := Wardrobe.FIRST) -> Texture2D:
	if skin != Wardrobe.FIRST:
		return _load("%s_%s_%d" % [FILES[id], skin, stage])
	# 磁鐵第 1 階段，檔名沒有數字
	return _load("magnet" if id == "magnet" and stage == 1 else "%s_%d" % [FILES[id], stage])


static func _load(file: String) -> Texture2D:
	if not _textures.has(file):
		_textures[file] = load("res://assets/sprites/%s.png" % file)
	return _textures[file]
