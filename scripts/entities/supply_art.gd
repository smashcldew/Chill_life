class_name SupplyArt
extends RefCounted
## 飼料槽全滿、半滿、見底和用完的樣子，還有撈網破掉的樣子。
## 都是從原本的圖改出來的，換外觀不用另外畫。每種只改一次，之後重複使用。

## 飼料槽裡，飼料佔窗口高度的幾分之幾
const FILL_RATIOS := {
	Supplies.Fill.EMPTY: 0.0, Supplies.Fill.LOW: 0.2, Supplies.Fill.HALF: 0.5, Supplies.Fill.FULL: 0.9,
}
## 每款餵食器的窗口：start 是窗口裡的一點（各階段），從這裡往外找到 edge 這些顏色為止；
## empty 是沒有飼料時的顏色，step 是飼料花紋上下幾排重複一次（各階段）
const FEEDER_WINDOWS := {
	"default": {
		"start": [Vector2i(12, 17), Vector2i(14, 20), Vector2i(17, 25), Vector2i(20, 34)],
		"edge": ["2a1b2d", "99755d", "80543c", "70493b"],
		"empty": ["43292b", "bbeff0", "bbeff0", "bbeff0"], "step": [2, 4, 4, 4],
	},
	"candy": {
		"start": [Vector2i(12, 11), Vector2i(14, 16), Vector2i(17, 21), Vector2i(20, 28)],
		"edge": ["263146", "cefafa", "86e4ec", "4ec4d6", "421d31", "3f364a", "482f2c"],
		"empty": ["9ee0ea", "9ee0ea", "9ee0ea", "9ee0ea"], "step": [6, 8, 10, 10],
	},
	"cat": {
		"start": [Vector2i(12, 22), Vector2i(14, 27), Vector2i(17, 33), Vector2i(20, 44)],
		"edge": ["2c2038", "281a2d", "482f2c"],
		"empty": ["64bad2", "64bad2", "64bad2", "64bad2"], "step": [2, 4, 4, 4],
	},
	"forest": {
		"start": [Vector2i(12, 20), Vector2i(14, 27), Vector2i(17, 29), Vector2i(20, 40)],
		"edge": ["2c2038", "281a2d", "482f2c", "282a30", "a8da6a", "74b84e", "4c9440"],
		"empty": ["8a6a50", "64bad2", "64bad2", "64bad2"], "step": [4, 4, 4, 4],
	},
	"space": {
		"start": [Vector2i(12, 20), Vector2i(14, 26), Vector2i(17, 29), Vector2i(20, 38)],
		"edge": ["33293c", "3f364a", "acb4c6", "8a90a6", "686c84", "ced6e2"],
		"empty": ["64bad2", "64bad2", "64bad2", "64bad2"], "step": [4, 4, 4, 4],
	},
}

## 網子破洞的大小，0 是沒有破
const TEARS := 3
## 網框到網底，破洞的中心在多深的地方；每一級的半徑（和網子寬度的比例）
const TEAR_DEPTH := 0.72
const TEAR_RADII: Array[float] = [0.0, 0.16, 0.29, 0.41]
## 破洞邊緣垂下來的線，每隔幾個像素一條、最長幾個像素
const STRAND_GAP := 4
const STRAND_LENGTH := 6
## 和網子分開、這麼小的碎點要去掉
const SPECK_PIXELS := 5

static var _textures := {}


static func feeder(stage: int, skin: String, fill: Supplies.Fill) -> Texture2D:
	var key := "feeder %d %s %d" % [stage, skin, fill]
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(feeder_image(stage, skin, fill))
	return _textures[key]


static func net(stage: int, skin: String, tear: int) -> Texture2D:
	if tear <= 0:
		return SkinArt.equipment("net", stage, skin)
	var key := "net %d %s %d" % [stage, skin, tear]
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(net_image(stage, skin, tear))
	return _textures[key]


## 網子的線是什麼顏色。
static func thread_color(stage: int, skin: String) -> Color:
	var key := "thread %d %s" % [stage, skin]
	if not _textures.has(key):
		var image := _image("net", stage, skin)
		for x in image.get_width():
			if image.get_pixel(x, EquipmentLayer.NET_ROPE_ROW).a > 0.0:
				_textures[key] = image.get_pixel(x, EquipmentLayer.NET_ROPE_ROW)
				break
	return _textures[key]


static func feeder_image(stage: int, skin: String, fill: Supplies.Fill) -> Image:
	var image := _image("feeder", stage, skin)
	var config: Dictionary = FEEDER_WINDOWS[skin]
	var window := feeder_window(image, stage, skin)
	var top := image.get_height()
	var bottom := 0
	for at: Vector2i in window:
		top = mini(top, at.y)
		bottom = maxi(bottom, at.y)
	var source := image.duplicate() as Image
	var old_top := _food_top(image, window, top, bottom)
	var new_top := bottom + 1 - roundi((bottom + 1 - top) * float(FILL_RATIOS[fill]))
	var empty := Color.html(config["empty"][stage - 1])
	var step: int = config["step"][stage - 1]
	for at: Vector2i in window:
		if at.y < new_top:
			if at.y >= old_top:
				image.set_pixelv(at, empty)
			continue
		# 比原本高的地方，照著下面的花紋往上接
		var from := at
		while from.y < old_top or not window.has(from):
			from.y += step
			if from.y > bottom:
				from = Vector2i(config["start"][stage - 1].x, bottom)
				break
		image.set_pixelv(at, source.get_pixelv(from))
	return image


## 窗口裡的每一個像素。
static func feeder_window(image: Image, stage: int, skin: String) -> Dictionary:
	var config: Dictionary = FEEDER_WINDOWS[skin]
	var window := {}
	var waiting: Array[Vector2i] = [config["start"][stage - 1]]
	while not waiting.is_empty():
		var at: Vector2i = waiting.pop_back()
		if window.has(at) or not Rect2i(Vector2i.ZERO, image.get_size()).has_point(at):
			continue
		var color := image.get_pixelv(at)
		if color.a <= 0.0 or color.to_html(false) in config["edge"]:
			continue
		window[at] = true
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			waiting.append(at + side)
	return window


## 原圖裡飼料的最上面一排：飼料是暖色，玻璃是藍色。
static func _food_top(image: Image, window: Dictionary, top: int, bottom: int) -> int:
	var warm := {}
	var all := {}
	for at: Vector2i in window:
		var color := image.get_pixelv(at)
		all[at.y] = all.get(at.y, 0) + 1
		if color.r > color.b + 0.15:
			warm[at.y] = warm.get(at.y, 0) + 1
	for y in range(top, bottom + 1):
		if warm.get(y, 0) * 4 >= all.get(y, 0) and warm.has(y):
			return y
	return bottom + 1


static func net_image(stage: int, skin: String, tear: int) -> Image:
	var image := _image("net", stage, skin)
	var bag := net_bag(image)
	var center := Vector2(bag.position.x + bag.size.x * 0.56, bag.position.y + bag.size.y * TEAR_DEPTH)
	var radius := bag.size.x * TEAR_RADII[tear]
	# 破洞上緣每一直排的最後一個網線像素，線從這裡垂下來
	var ends := {}
	for x in range(bag.position.x, bag.end.x):
		for y in range(bag.position.y, bag.end.y):
			var away := Vector2(x, y) - center
			# 邊緣高高低低，看起來才像扯破的
			var ragged: float = radius + [0.0, 1.0, 2.0, 0.0, -1.0][(x * 3 + y) % 5]
			if Vector2(away.x, away.y * 0.8).length() >= ragged:
				if away.y < 0.0 and image.get_pixel(x, y).a > 0.0 and absf(away.x) < radius:
					ends[x] = y
				continue
			image.set_pixel(x, y, Color.TRANSPARENT)
	for x: int in ends:
		if x % STRAND_GAP != 0:
			continue
		var color := image.get_pixel(x, ends[x])
		for i in range(1, STRAND_LENGTH - x / STRAND_GAP % 3 * 2 + 1):
			if ends[x] + i < bag.end.y - 1:
				image.set_pixel(x, ends[x] + i, color)
	_remove_specks(image, bag)
	return image


## 去掉破洞旁邊零星的小點。
static func _remove_specks(image: Image, bag: Rect2i) -> void:
	var seen := {}
	for y in range(bag.position.y, bag.end.y):
		for x in range(bag.position.x, bag.end.x):
			var speck: Array[Vector2i] = []
			var waiting: Array[Vector2i] = [Vector2i(x, y)]
			while not waiting.is_empty():
				var at: Vector2i = waiting.pop_back()
				if seen.has(at) or not Rect2i(Vector2i.ZERO, image.get_size()).has_point(at) or image.get_pixelv(at).a <= 0.0:
					continue
				seen[at] = true
				speck.append(at)
				for side_y in range(-1, 2):
					for side_x in range(-1, 2):
						waiting.append(at + Vector2i(side_x, side_y))
			if speck.size() <= SPECK_PIXELS:
				for at in speck:
					image.set_pixelv(at, Color.TRANSPARENT)


## 網框下面的網子。網框是繩子下面第一段很寬、中間沒有洞的地方。
static func net_bag(image: Image) -> Rect2i:
	var used := image.get_used_rect()
	var y := EquipmentLayer.NET_ROPE_ROW
	while _solid_pixels(image, y) < used.size.x / 3:
		y += 1
	while _solid_pixels(image, y) >= used.size.x / 3:
		y += 1
	var left := image.get_width()
	var right := 0
	for row in range(y, used.end.y):
		for x in image.get_width():
			if image.get_pixel(x, row).a > 0.0:
				left = mini(left, x)
				right = maxi(right, x)
	return Rect2i(left, y, right - left + 1, used.end.y - y)


static func _solid_pixels(image: Image, y: int) -> int:
	var count := 0
	for x in image.get_width():
		count += 1 if image.get_pixel(x, y).a > 0.0 else 0
	return count


static func _image(id: String, stage: int, skin: String) -> Image:
	# 一定要複製，不然會改到原本的圖
	var image := SkinArt.equipment(id, stage, skin).get_image().duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	return image
