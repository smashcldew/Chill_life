class_name HeroArt
extends RefCounted
## 把長相和衣服的圖層疊成一張人物圖。只在換長相或換衣服時疊一次，之後重複使用。

const FOLDER := "res://assets/sprites/looks/"
const RECT := Rect2i(0, 0, 32, 48)
## 側面圖裡垂在身旁的手臂。深色邊線也要包含，不然背後會留一條直線，像穿了兩件衣服
const SIDE_ARM := Rect2i(10, 29, 11, 10)
## 眉毛只畫在膚色的這兩個顏色上（額頭），瀏海、眼睛和眼鏡才會擋住眉毛
const BROW_SKIN: Array[int] = [2, 3]
## 眼鏡的鏡框在圖上的哪裡，不含鏡腳。鏡框要蓋在瀏海上面才不會缺角，鏡腳則是被頭髮蓋住
const LENS_FRONT := Rect2i(8, 14, 16, 7)
const LENS_SIDE := Rect2i(19, 14, 6, 7)
## 側面圖上鏡腳的起點和長度
const TEMPLE_FROM := Vector2i(12, 17)
const TEMPLE_LENGTH := 7
## 這些衣服的帽子自己有墨鏡，戴著時就不畫玩家選的眼鏡，才不會兩副疊在一起
const SUNGLASSES: Array[String] = ["hawaii"]
## 躺著時另外畫的圓鏡框，轉過的圖太小，線條會斷掉
const LYING_LENS: Array[String] = [
	"..###..", ".#...#.", "#.....#", "#.....#", "#.....#", ".#...#.", "..###.."]
## 疊好的圖最多留這麼多張，才不會一直換長相就越用越多記憶體
const MAX_PICTURES := 60
## 褲管和鞋子在正面圖的這幾列
const PANTS_ROWS := Rect2i(0, 41, 32, 2)
const SHOE_ROWS := Rect2i(0, 43, 32, 5)
## 躺著時另外畫的腿：外框、褲管、亮面的半徑
const LEG_OUTLINE := 4.6
const LEG_FILL := 3.6
const LEG_LIGHT := 2.3
## 側面的鞋子，以腳踝為準：腳跟在後面幾格、腳尖在前面幾格、鞋底在下面幾格、鞋底多厚
const SHOE_HEEL := 4.0
const SHOE_TOE := 6.6
const SHOE_BOTTOM := 4.8
const SHOE_SOLE := 1.1
## 鞋面從這裡開始往腳尖斜下去
const SHOE_SLOPE := 1.5
const INK := Color8(42, 27, 45)
## 躺著的頭和身體：側面圖整個往後轉，頭、脖子、背和椅背平行
const LYING_SIZE := Vector2i(62, 52)
## 側面圖用到這一列為止，下面的腿另外畫
const LYING_WAIST := 39
## 側面圖上腰的後側，和它轉完後在哪裡
const LYING_PIVOT := Vector2(8, 39)
const LYING_HIP := Vector2(41, 43)
## 墊子的上緣：椅背頂端和折角，以這張圖的左上角為準。頭和頭髮陷進墊子的部分不畫，才會收在椅子裡面
const CUSHION_TOP := Vector2(4, 15)
const CUSHION_CORNER := Vector2(40, 45)
## 轉之前先放大 2 的幾次方倍，轉完的像素才不會碎掉
const TURN_DOUBLINGS := 3


## 小人的臉，一個字是縮小後的一格：深色、亮點、淡色、嘴巴、舌頭、鏡框。沒列出來的眼睛用 round
const SMALL_COLORS := {"i": "2b1c2f", "k": "fffffe", "l": "5c425c", "m": "965454", "p": "f08096", "f": "3a2c4a"}
const SMALL_EYES := {
	"round": ["ii", "ki", "ll"],
	"smile": [".i.", "i.i"],
	"sleepy": ["..", "ii", "ll"],
}
const SMALL_MOUTHS := {
	"open": ["mmm", "mmm"],
	"smile": ["m.m", ".m."],
	"calm": ["...", "mmm"],
	"grin": ["mmm", ".m."],
	"cat": ["m.m", "mmm"],
	"tongue": ["mmm", ".p."],
	"pout": ["...", ".m."],
}
const SMALL_GLASSES := ["ffff...ffff", "f..fffff..f", "f..f...f..f", "f..f...f..f", "ffff...ffff"]
const SMALL_GLASSES_SIDE := ["....ffff", "fffff..f", "....f..f", "....f..f", "....ffff"]


static var _layers := {}
static var _pictures := {}


## 有給 arm_cloth 時，用圖上這一塊衣服蓋掉垂著的手臂（只用在側面圖）。
## 有給 mouth、eyes 時，嘴巴、眼睛換成這一種，不用玩家選的。
static func picture(outfit: String, pose: String, looks: Looks, arm_cloth := Rect2i(), mouth := "", eyes := "", is_small := false) -> Texture2D:
	var key := "%s %s %s %s %s %s %s" % [outfit, pose, looks.key(), arm_cloth, mouth, eyes, is_small]
	if not _pictures.has(key):
		if _pictures.size() >= MAX_PICTURES:
			_pictures.clear()
		_pictures[key] = ImageTexture.create_from_image(compose(outfit, pose, looks, arm_cloth, mouth, eyes, "", is_small))
	return _pictures[key]


## 場景裡的小人用的圖：大小一樣，但眼睛、嘴巴、眼鏡換成縮小後還看得清楚的樣子。
static func small_picture(outfit: String, pose: String, looks: Looks, arm_cloth := Rect2i(), mouth := "", eyes := "") -> Texture2D:
	return picture(outfit, pose, looks, arm_cloth, mouth, eyes, true)


## 這套衣服有沒有附帽子。
static func has_hat(outfit: String) -> bool:
	return _layer("hat_%s_idle" % outfit) != null


## 躺著的頭和身體，眼睛舒服地瞇著。腿和手臂另外畫，arm_cloth 是蓋掉垂著的手臂用的衣服。
static func small_lying(outfit: String, looks: Looks, arm_cloth: Rect2i) -> Texture2D:
	var key := "lying %s %s" % [outfit, looks.key()]
	if not _pictures.has(key):
		_pictures[key] = ImageTexture.create_from_image(compose_lying(outfit, looks, arm_cloth))
	return _pictures[key]


static func compose_lying(outfit: String, looks: Looks, arm_cloth: Rect2i) -> Image:
	var side := compose(outfit, "side_1", looks, arm_cloth, "", "smile", "none" if _has_glasses(outfit, looks) else "", true) \
			.get_region(Rect2i(0, 0, RECT.size.x, LYING_WAIST))
	var big := side
	for i in TURN_DOUBLINGS:
		big = _doubled(big)
	var scale := big.get_width() / side.get_width()
	var up := (CUSHION_TOP - CUSHION_CORNER).normalized()
	var front := Vector2(-up.y, up.x)
	var result := Image.create_empty(LYING_SIZE.x, LYING_SIZE.y, false, Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, big.get_size())
	for x in LYING_SIZE.x:
		var along := minf(1.0, inverse_lerp(CUSHION_TOP.x, CUSHION_CORNER.x, x))
		var cushion := roundi(lerpf(CUSHION_TOP.y, CUSHION_CORNER.y, along)) - 1
		for y in mini(cushion, LYING_SIZE.y):
			var away := Vector2(x, y) - LYING_HIP
			var from := Vector2i(((LYING_PIVOT + Vector2(away.dot(front), -away.dot(up)) + Vector2(0.5, 0.5)) * scale).floor())
			if whole.has_point(from):
				result.set_pixel(x, y, big.get_pixelv(from))
	if _has_glasses(outfit, looks):
		_draw_lying_glasses(result, side, compose(outfit, "side_1", looks, arm_cloth, "", "smile", "", true), front, up)
	return result


## bare 是沒有眼鏡的側面圖，full 是有眼鏡的。兩張不一樣的地方，就是沒被頭髮和帽子蓋住的鏡腳。
static func _draw_lying_glasses(result: Image, bare: Image, full: Image, front: Vector2, up: Vector2) -> void:
	var turned := func(at: Vector2) -> Vector2i:
		var away := at - LYING_PIVOT
		return Vector2i((LYING_HIP + front * away.x - up * away.y - Vector2(0.5, 0.5)).round())
	var ink := _layer("face_glasses_side_1").get_pixelv(TEMPLE_FROM)
	for i in TEMPLE_LENGTH:
		var at := TEMPLE_FROM + Vector2i(i, 0)
		if bare.get_pixelv(at) != full.get_pixelv(at):
			result.set_pixelv(turned.call(Vector2(at) + Vector2(0.5, 0.5)), ink)
	var corner: Vector2i = turned.call(Rect2(LENS_SIDE).get_center()) - Vector2i(3, 3)
	for y in LYING_LENS.size():
		for x in LYING_LENS[y].length():
			if LYING_LENS[y][x] == "#":
				result.set_pixelv(corner + Vector2i(x, y), ink)


## 放大兩倍，斜線的邊緣會補平（Scale2x），不會產生新的顏色。
static func _doubled(image: Image) -> Image:
	var width := image.get_width()
	var height := image.get_height()
	var source := image.get_data().to_int32_array()
	var result := PackedInt32Array()
	result.resize(source.size() * 4)
	for y in height:
		for x in width:
			var at := y * width + x
			var here := source[at]
			var above := source[at - width] if y > 0 else here
			var below := source[at + width] if y < height - 1 else here
			var left := source[at - 1] if x > 0 else here
			var right := source[at + 1] if x < width - 1 else here
			var to := y * 2 * width * 2 + x * 2
			var can_smooth := above != below and left != right
			result[to] = left if can_smooth and left == above else here
			result[to + 1] = right if can_smooth and right == above else here
			result[to + width * 2] = left if can_smooth and left == below else here
			result[to + width * 2 + 1] = right if can_smooth and right == below else here
	return Image.create_from_data(width * 2, height * 2, false, Image.FORMAT_RGBA8, result.to_byte_array())


## 正面圖這幾列的主要顏色，畫躺著的腿用。亮的顏色優先，才不會取到陰影和邊線。
static func main_color(idle: Texture2D, rows: Rect2i) -> Color:
	var image := idle.get_image()
	var counts := {}
	for y in range(rows.position.y, rows.end.y):
		for x in range(rows.position.x, rows.end.x):
			var color := image.get_pixel(x, y)
			if color.a > 0.0 and color.get_luminance() > 0.14:
				counts[color] = counts.get(color, 0.0) + color.get_luminance()
	var best := INK
	for color: Color in counts:
		if counts[color] > counts.get(best, 0.0):
			best = color
	return best


## 一條彎著膝蓋的腿，points 是大腿根、膝蓋、腳踝，圖的左上角是 (0, 0)。
static func leg_picture(points: Array[Vector2], size: Vector2i, pants: Color, shoe: Color, foot_tilt := 0.0) -> Texture2D:
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	_stroke(image, points, LEG_OUTLINE, INK)
	_stroke(image, points, LEG_FILL, pants.darkened(0.2))
	_stroke(image, points, LEG_LIGHT, pants, Vector2(0, -1))
	var ankle := points[points.size() - 1]
	_draw_shoe(image, ankle, (ankle - points[points.size() - 2]).normalized().rotated(foot_tilt), shoe)
	return ImageTexture.create_from_image(image)


## 側面的鞋子，鞋底和小腿垂直，腳尖朝上。down 是小腿的方向。
static func _draw_shoe(image: Image, ankle: Vector2, down: Vector2, shoe: Color) -> void:
	var toe := Vector2(down.y, -down.x)
	var inside := {}
	for y in image.get_height():
		for x in image.get_width():
			var away := Vector2(x, y) - ankle
			var along := away.dot(toe)
			var deep := away.dot(down)
			var top := -1.0 if along < SHOE_SLOPE else -1.0 + (along - SHOE_SLOPE) * 0.5
			if along < -SHOE_HEEL or along > SHOE_TOE or deep > SHOE_BOTTOM or deep < top:
				continue
			var color := shoe
			if deep > SHOE_BOTTOM - SHOE_SOLE:
				color = shoe.lightened(0.45)
			elif deep < top + 1.3:
				color = shoe.lightened(0.2)
			inside[Vector2i(x, y)] = color
	for pixel: Vector2i in inside:
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not inside.has(pixel + side):
				image.set_pixelv(pixel + side, INK)
	for pixel: Vector2i in inside:
		image.set_pixelv(pixel, inside[pixel])


static func _stroke(image: Image, points: Array[Vector2], radius: float, color: Color, move := Vector2.ZERO) -> void:
	var reach := ceili(radius)
	for i in points.size() - 1:
		for step in 41:
			var at := Vector2i((points[i].lerp(points[i + 1], step / 40.0) + move).round())
			for y in range(-reach, reach + 1):
				for x in range(-reach, reach + 1):
					if x * x + y * y <= radius * radius:
						image.set_pixelv(at + Vector2i(x, y), color)


static func _has_glasses(outfit: String, looks: Looks) -> bool:
	return looks.chosen("face") == "glasses" and not (looks.show_hat and outfit in SUNGLASSES)


static func compose(outfit: String, pose: String, looks: Looks, arm_cloth := Rect2i(), mouth := "", eyes := "", face := "", is_small := false) -> Image:
	var instead := {"mouth": mouth, "eyes": eyes, "face": face}
	var result := Image.create_empty(RECT.size.x, RECT.size.y, false, Image.FORMAT_RGBA8)
	# 戴帽子時，收進帽子裡的頭髮和超出帽子的臉不畫
	var masks := {}
	if looks.show_hat:
		var hair_mask := _layer("hatmask_%s_%s" % [outfit, pose])
		masks = {"hair": hair_mask, "hair_back": hair_mask, "head": _layer("headmask_%s_%s" % [outfit, pose])}
	for layer: String in looks.config["layers"]:
		if layer in ["hat", "hat_back"] and not looks.show_hat:
			continue
		if layer == "face" and looks.chosen("face") == "glasses" and not _has_glasses(outfit, looks):
			continue
		if is_small and _skips_when_small(layer, outfit, looks):
			continue
		var image := _small_part(layer, pose, instead[layer] if instead[layer] != "" else looks.chosen(layer)) \
				if is_small and layer in ["eyes", "mouth"] else _layer("%s_%s_%s" % [layer, instead[layer], pose]) if instead.get(layer, "") != "" \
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
		if layer == "hair" and _has_glasses(outfit, looks) and face == "":
			var glasses := _small_part("face", pose, "glasses") if is_small else _layer_of("face", outfit, pose, looks)
			var lens := RECT if is_small else LENS_SIDE if pose.begins_with("side") else LENS_FRONT
			result.blit_rect_mask(glasses, glasses, lens, lens.position)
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


## 戴墨鏡時不畫眼睛，眼鏡等頭髮畫完再畫。
static func _skips_when_small(layer: String, outfit: String, looks: Looks) -> bool:
	return (layer == "eyes" and looks.show_hat and outfit in SUNGLASSES) or (layer == "face" and _has_glasses(outfit, looks))


## 小人的眼睛、嘴巴或眼鏡。
static func _small_part(layer: String, pose: String, id: String) -> Image:
	var image := Image.create_empty(RECT.size.x, RECT.size.y, false, Image.FORMAT_RGBA8)
	var is_side := pose.begins_with("side")
	match layer:
		"eyes":
			var eye: Array = SMALL_EYES.get(id, SMALL_EYES["round"])
			_small_dots(image, eye, Vector2i(12, 10))
			if not is_side:
				_small_dots(image, eye, Vector2i(4 if id == "smile" else 5, 10))
		"face":
			_small_dots(image, SMALL_GLASSES_SIDE if is_side else SMALL_GLASSES, Vector2i(7 if is_side else 4, 9))
		"mouth":
			if is_side:
				_small_dots(image, ["mm", "mm"] if id == "open" else ["..", "mm"], Vector2i(13, 13))
			else:
				_small_dots(image, SMALL_MOUTHS[id], Vector2i(8, 13))
	return image


## 畫在縮小後剛好是一格的範圍，縮小時才會整齊。at 是小人圖上的格子。
static func _small_dots(image: Image, rows: Array, at: Vector2i) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var cell := Vector2i(((Vector2(x, y) + Vector2(0.5, 0.5) - Hero.FEET) * Hero.SCALE + Hero.SMALL_FEET).floor()) - at
			if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= (rows[0] as String).length():
				continue
			var dot: String = rows[cell.y][cell.x]
			if dot != ".":
				image.set_pixel(x, y, Color.html(SMALL_COLORS[dot]))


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
