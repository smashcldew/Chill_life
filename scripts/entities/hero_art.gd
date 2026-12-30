class_name HeroArt
extends RefCounted
## 把長相和衣服的圖層疊成一張人物圖。只在換長相或換衣服時疊一次，之後重複使用。

const FOLDER := "res://assets/sprites/looks/"
const RECT := Rect2i(0, 0, 32, 48)
## 側面圖裡垂在身旁的手臂。深色邊線也要包含，不然背後會留一條直線，像穿了兩件衣服
const SIDE_ARM := Rect2i(10, 29, 11, 10)
## 眉毛只畫在膚色的這兩個顏色上（額頭），瀏海、眼睛和眼鏡才會擋住眉毛
const BROW_SKIN: Array[int] = [2, 3]
## 疊好的圖最多留這麼多張，才不會一直換長相就越用越多記憶體
const MAX_PICTURES := 60

static var _layers := {}
static var _pictures := {}


## 有給 arm_cloth 時，用圖上這一塊衣服蓋掉垂著的手臂（只用在側面圖）。
## 有給 mouth 時，嘴巴換成這一種，不用玩家選的。
static func picture(outfit: String, pose: String, looks: Looks, arm_cloth := Rect2i(), mouth := "") -> Texture2D:
	var key := "%s %s %s %s %s" % [outfit, pose, looks.key(), arm_cloth, mouth]
	if not _pictures.has(key):
		if _pictures.size() >= MAX_PICTURES:
			_pictures.clear()
		_pictures[key] = ImageTexture.create_from_image(compose(outfit, pose, looks, arm_cloth, mouth))
	return _pictures[key]


## 這套衣服有沒有附帽子。
static func has_hat(outfit: String) -> bool:
	return _layer("hat_%s_idle" % outfit) != null


static func compose(outfit: String, pose: String, looks: Looks, arm_cloth := Rect2i(), mouth := "") -> Image:
	var result := Image.create_empty(RECT.size.x, RECT.size.y, false, Image.FORMAT_RGBA8)
	# 戴帽子時，收進帽子裡的頭髮和超出帽子的臉不畫
	var masks := {}
	if looks.show_hat:
		var hair_mask := _layer("hatmask_%s_%s" % [outfit, pose])
		masks = {"hair": hair_mask, "hair_back": hair_mask, "head": _layer("headmask_%s_%s" % [outfit, pose])}
	for layer: String in looks.config["layers"]:
		if layer in ["hat", "hat_back"] and not looks.show_hat:
			continue
		var image := _layer("mouth_%s_%s" % [mouth, pose]) if layer == "mouth" and mouth != "" \
				else _layer_of(layer, outfit, pose, looks)
		if image == null:
			continue
		if layer == "brows":
			_draw_brows(result, image, looks)
			continue
		if masks.get(layer) != null:
			image = image.duplicate()
			var nothing := Image.create_empty(RECT.size.x, RECT.size.y, false, Image.FORMAT_RGBA8)
			image.blit_rect_mask(nothing, masks[layer], RECT, Vector2i.ZERO)
		result.blit_rect_mask(image, image, RECT, Vector2i.ZERO)
		# 頭髮之前就要蓋，長髮才不會被衣服切斷，也不會取到頭髮的顏色
		if layer == "outfit" and arm_cloth.has_area():
			var cloth := result.get_region(arm_cloth)
			cloth.resize(SIDE_ARM.size.x, SIDE_ARM.size.y, Image.INTERPOLATE_NEAREST)
			result.blit_rect(cloth, Rect2i(Vector2i.ZERO, SIDE_ARM.size), SIDE_ARM.position)
	return _recolored(result, looks)


static func _draw_brows(result: Image, brows: Image, looks: Looks) -> void:
	var source: Array = looks.config["skin_color"]["source"]
	var skin: Array[int] = []
	for i in BROW_SKIN:
		skin.append(Color.html(source[i]).to_rgba32())
	var area := brows.get_used_rect()
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if brows.get_pixel(x, y).a > 0.0 and result.get_pixel(x, y).to_rgba32() in skin:
				result.set_pixel(x, y, brows.get_pixel(x, y))


static func _layer_of(layer: String, outfit: String, pose: String, looks: Looks) -> Image:
	match layer:
		"body":
			return _layer("body_%s" % pose)
		"outfit", "hat", "hat_back":
			return _layer("%s_%s_%s" % [layer, outfit, pose])
		"hair_back":
			return _layer("hair_back_%s_%s" % [looks.chosen("hair"), pose])
	var image := _layer("%s_%s_%s" % [layer, looks.chosen(layer), pose])
	if image == null and layer == "face":
		# 鬍子每種臉型各一張
		return _layer("face_%s_%s_%s" % [looks.chosen("face"), looks.chosen("head"), pose])
	return image


## 三組顏色一起對照同一張原圖，換過的顏色才不會又被換一次。
static func _recolored(image: Image, looks: Looks) -> Image:
	var table := {}
	for part in Looks.COLOR_PARTS:
		var source: Array = looks.config[part]["source"]
		var target: Array = looks.items(part)[looks.chosen_index(part)]["colors"]
		for i in source.size():
			table[(source[i] as String).hex_to_int()] = (target[i] as String).hex_to_int()
	var data := image.get_data()
	for i in range(0, data.size(), 4):
		var color := data[i] << 16 | data[i + 1] << 8 | data[i + 2]
		if data[i + 3] > 0 and table.has(color):
			var new_color: int = table[color]
			data[i] = new_color >> 16
			data[i + 1] = new_color >> 8 & 255
			data[i + 2] = new_color & 255
	return Image.create_from_data(RECT.size.x, RECT.size.y, false, Image.FORMAT_RGBA8, data)


## 沒有內容的圖層不會有檔案，回傳 null。
static func _layer(file: String) -> Image:
	if not _layers.has(file):
		var path := FOLDER + file + ".png"
		var image: Image = null
		if ResourceLoader.exists(path):
			image = (load(path) as Texture2D).get_image()
			image.convert(Image.FORMAT_RGBA8)
		_layers[file] = image
	return _layers[file]
