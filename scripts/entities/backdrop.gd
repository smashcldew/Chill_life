class_name Backdrop
extends Node2D
## 會動的背景：雲慢慢飄過天空，一陣一陣的微風吹過樹和草，水草隨水流飄。
## 有些場景還有極光、雪、細雨、忽明忽暗的燈光和波光，有哪些寫在 data/backdrop_<場景>.json。
## 圖和位置由 art/make_backdrop.py（小屋湖畔）和 art/make_scenes.py 產生。
## 水面倒影和選單的預覽各放一份，用同樣的 seconds 就會同步。

const SPRITES := "res://assets/sprites/"
## 雲飄出畫面後，再走這麼遠才從另一側出現
const CLOUD_MARGIN := 20.0
const SCREEN_WIDTH := 480.0
## 樹梢最多歪掉樹高的幾分之幾。樹越高歪越多，樹根不動
const TREE_BEND := 0.045
## 水草最多歪掉高度的幾分之幾、幾秒來回一次、葉尖比根部慢多少（弧度）
const PLANT_BEND := 0.1
const PLANT_SECONDS := 7.0
const PLANT_LAG := 1.7
## 一次重畫之間隔多久。動作很慢，不用每一格都重畫
const STEP_SECONDS := 0.1
## 天空的高度，雪和雨也只下到這裡
const SKY_HEIGHT := 112.0
const SNOW_COLOR := Color8(255, 255, 255)
const RAIN_COLOR := Color(0.72, 0.78, 0.9, 0.3)

## 讀過的場景資料和圖。換場景和打開地圖時不用重新載入
static var _cache := {}

var scene := ""
## 天空和水下，整張不透明
var background: Texture2D:
	get:
		return _art["background"]

var _seconds := 0.0
var _drawn_step := -1
var _config: Dictionary
var _art: Dictionary
## 天空和極光在最底下，這樣雲和樹才會蓋在極光前面
var _sky := Node2D.new()
var _aurora := ColorRect.new()


func _init(scene_id := "lake") -> void:
	_sky.show_behind_parent = true
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	_aurora.show_behind_parent = true
	_aurora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aurora.size = Vector2(SCREEN_WIDTH, SKY_HEIGHT)
	var light := ShaderMaterial.new()
	light.shader = preload("res://assets/shaders/aurora.gdshader")
	_aurora.material = light
	add_child(_aurora)
	show_scene(scene_id)


func show_scene(scene_id: String) -> void:
	if scene_id == scene:
		return
	scene = scene_id
	if not _cache.has(scene_id):
		_cache[scene_id] = _load_scene(scene_id)
	_config = _cache[scene_id]["config"]
	_art = _cache[scene_id]["art"]
	_aurora.visible = _config.get("aurora", false)
	_drawn_step = -1
	update_view(_seconds)


static func _load_scene(scene_id: String) -> Dictionary:
	var config := GameData.load_file("backdrop_%s.json" % scene_id)
	# 小屋湖畔最早做，檔名沒有場景 id
	var prefix := SPRITES + ("background" if scene_id == "lake" else "background_" + scene_id)
	var art := {"background": load(prefix + ".png")}
	for layer: String in ["land", "trees", "plants", "front", "grass", "glow"]:
		var path := "%s_%s.png" % [prefix, layer]
		if ResourceLoader.exists(path):
			art[layer] = load(path)
	art["clouds"] = config["clouds"].map(func(cloud: Dictionary) -> Texture2D: return load(SPRITES + cloud["sprite"]))
	return {"config": config, "art": art}


## 風從左往右吹過畫面。1 = 往右吹得最強，-1 = 往左彈回來。樹和草用同一陣風。
static func wind_at(x: float, seconds: float) -> float:
	return sin(TAU * (seconds / 6.0 - x / 300.0)) * 0.6 + sin(TAU * (seconds / 15.0 - x / 520.0)) * 0.4


## 雲的左緣。飄出右邊後從左邊再進來。
static func cloud_x(start: float, speed: float, width: float, seconds: float) -> float:
	var span := SCREEN_WIDTH + width + CLOUD_MARGIN
	return roundf(fposmod(start + width + speed * seconds, span) - width)


## 樹上離根部 up（0 = 樹根，1 = 樹梢）的地方，往旁邊歪幾個像素。
static func tree_bend(up: float, height: float, wind: float) -> float:
	return roundf(height * TREE_BEND * wind * up * up)


## 水草上離根部 up 的地方，往旁邊飄幾個像素。葉尖比根部慢，所以整棵會彎成 S 形。
static func plant_bend(up: float, height: float, x: float, seconds: float) -> float:
	var swing := sin(TAU * seconds / PLANT_SECONDS - x * 0.045 - PLANT_LAG * up)
	return roundf(height * PLANT_BEND * up * swing)


## 燈光現在多亮：在 low 和 1 之間慢慢來回。
static func glow_at(glow: Dictionary, seconds: float) -> float:
	var wave := 0.5 + 0.5 * sin(TAU * (seconds / glow["seconds"] + glow["phase"]))
	return lerpf(glow["low"], 1.0, wave)


## 第 index 片雪在哪裡。每一片的速度和左右飄的幅度不同，落地後從上面重來。
static func snow_at(index: int, seconds: float) -> Vector2:
	var speed := 7.0 + _scatter(index, 1) * 7.0
	var y := fposmod(_scatter(index, 2) * SKY_HEIGHT + speed * seconds, SKY_HEIGHT + 4.0)
	var x := _scatter(index, 3) * SCREEN_WIDTH + seconds * 3.0 + sin(seconds * 0.7 + index) * 5.0
	return Vector2(fposmod(x, SCREEN_WIDTH), y).floor()


static func rain_at(index: int, seconds: float) -> Vector2:
	var fallen := _scatter(index, 2) * SKY_HEIGHT + (95.0 + _scatter(index, 1) * 30.0) * seconds
	var x := _scatter(index, 3) * SCREEN_WIDTH - fallen * 0.3
	return Vector2(fposmod(x, SCREEN_WIDTH), fposmod(fallen, SKY_HEIGHT)).floor()


## 0 到 1 之間固定的亂數，同一片雪每次都一樣，倒影才會同步。
static func _scatter(index: int, part: int) -> float:
	return fposmod(sin(index * 12.9898 + part * 78.233) * 43758.5453, 1.0)


func update_view(seconds: float) -> void:
	_seconds = seconds
	var step := int(seconds / STEP_SECONDS)
	if step == _drawn_step:
		return
	_drawn_step = step
	queue_redraw()
	_sky.queue_redraw()
	if _aurora.visible:
		(_aurora.material as ShaderMaterial).set_shader_parameter("seconds", step * STEP_SECONDS)


func _draw_sky() -> void:
	_sky.draw_texture(_art["background"], Vector2.ZERO)
	var twinkles: Dictionary = _config.get("twinkles", {})
	if twinkles.is_empty():
		return
	# 星星、海面的波光和水裡的小光點，各自忽明忽暗
	var color := Color(twinkles["color"])
	for i: int in twinkles["spots"].size():
		var spot: Array = twinkles["spots"][i]
		var wave := 0.5 + 0.5 * sin(_seconds * (0.7 + _scatter(i, 4) * 0.9) + i * 2.4)
		color.a = lerpf(twinkles["low"], 1.0, wave * wave)
		_sky.draw_rect(Rect2(spot[0], spot[1], spot[2], spot[3]), color)


func _draw() -> void:
	for plant: Array in _config["plants"]:
		var x: float = plant[4]
		var height: float = plant[3]
		_draw_bending(_art["plants"], plant, func(up: float) -> float: return plant_bend(up, height, x, _seconds))
	for i: int in _config["clouds"].size():
		var cloud: Dictionary = _config["clouds"][i]
		var texture: Texture2D = _art["clouds"][i]
		draw_texture(texture, Vector2(cloud_x(cloud["x"], cloud["speed"], texture.get_width(), _seconds), cloud["y"]))
	draw_texture(_art["land"], Vector2.ZERO)
	for tree: Array in _config["trees"]:
		var wind := wind_at(tree[4] + tree[2] / 2.0, _seconds)
		var height: float = tree[3]
		_draw_bending(_art["trees"], tree, func(up: float) -> float: return tree_bend(up, height, wind))
	draw_texture(_art["front"], Vector2.ZERO)
	if _config.has("grass"):
		_draw_grass(_config["grass"])
	for glow: Dictionary in _config.get("glows", []):
		var box: Array = glow["rect"]
		var rect := Rect2(box[0], box[1], box[2], box[3])
		draw_texture_rect_region(_art["glow"], rect, rect, Color(1, 1, 1, glow_at(glow, _seconds)))
	for i: int in _config.get("snow", 0):
		draw_rect(Rect2(snow_at(i, _seconds), Vector2.ONE * (2.0 if i % 4 == 0 else 1.0)), SNOW_COLOR)
	for i: int in _config.get("rain", 0):
		var drop := rain_at(i, _seconds)
		draw_rect(Rect2(drop, Vector2(1, 3)), RAIN_COLOR)
		draw_rect(Rect2(drop + Vector2(-1, 3), Vector2(1, 3)), RAIN_COLOR)


## 畫一棵會彎的樹或水草。box 是在圖裡的位置、大小，和在畫面上的左上角；bend_at 給離根部的比例，回傳歪幾個像素。
## 歪的程度相同的幾排一起畫，每一段都移動整數個像素，才不會模糊。
func _draw_bending(sheet: Texture2D, box: Array, bend_at: Callable) -> void:
	var width: float = box[2]
	var rows := int(box[3])
	var from := 0
	var bend: float = bend_at.call(1.0)
	for row in range(1, rows + 1):
		var next: float = bend_at.call(1.0 - float(row) / rows)
		if row < rows and next == bend:
			continue
		draw_texture_rect_region(sheet, Rect2(box[4] + bend, box[5] + from, width, row - from),
				Rect2(box[0], box[1] + from, width, row - from))
		from = row
		bend = next


## 圖裡由上到下是往左、直立、往右三種樣子，每一小格依當地的風選一種。
func _draw_grass(grass: Dictionary) -> void:
	var cell: float = grass["cell"]
	var height: float = grass["height"]
	for i in int(SCREEN_WIDTH / cell):
		var x := i * cell
		var pose := roundf(wind_at(x, _seconds) * 1.2) + 1.0
		draw_texture_rect_region(_art["grass"], Rect2(x, grass["y"], cell, height), Rect2(x, clampf(pose, 0.0, 2.0) * height, cell, height))
