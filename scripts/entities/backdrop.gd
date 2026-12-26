class_name Backdrop
extends Node2D
## 會動的背景：雲慢慢飄過天空，一陣一陣的微風吹過樹和草，水草隨水流飄。
## 圖和位置由 art/make_backdrop.py 產生。水面倒影和升級頁的預覽各放一份，用同樣的 seconds 就會同步。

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

## 天空和水下，整張不透明
var background: Texture2D = preload("res://assets/sprites/background.png")

var _seconds := 0.0
var _drawn_step := -1
var _clouds: Array = []
var _trees: Array = []
var _plants: Array = []
var _grass: Dictionary
var _cloud_textures: Array[Texture2D] = []
var _land: Texture2D = preload("res://assets/sprites/background_land.png")
var _tree_sheet: Texture2D = preload("res://assets/sprites/background_trees.png")
var _plant_sheet: Texture2D = preload("res://assets/sprites/background_plants.png")
var _front: Texture2D = preload("res://assets/sprites/background_front.png")
var _grass_sheet: Texture2D = preload("res://assets/sprites/background_grass.png")


func _init() -> void:
	var config := GameData.load_file("backdrop_lake.json")
	_clouds = config["clouds"]
	_trees = config["trees"]
	_plants = config["plants"]
	_grass = config["grass"]
	for cloud: Dictionary in _clouds:
		_cloud_textures.append(load(SPRITES + cloud["sprite"]))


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


func update_view(seconds: float) -> void:
	_seconds = seconds
	var step := int(seconds / STEP_SECONDS)
	if step != _drawn_step:
		_drawn_step = step
		queue_redraw()


func _draw() -> void:
	draw_texture(background, Vector2.ZERO)
	for plant: Array in _plants:
		var x: float = plant[4]
		var height: float = plant[3]
		_draw_bending(_plant_sheet, plant, func(up: float) -> float: return plant_bend(up, height, x, _seconds))
	for i in _clouds.size():
		var cloud: Dictionary = _clouds[i]
		var texture := _cloud_textures[i]
		draw_texture(texture, Vector2(cloud_x(cloud["x"], cloud["speed"], texture.get_width(), _seconds), cloud["y"]))
	draw_texture(_land, Vector2.ZERO)
	for tree: Array in _trees:
		var wind := wind_at(tree[4] + tree[2] / 2.0, _seconds)
		var height: float = tree[3]
		_draw_bending(_tree_sheet, tree, func(up: float) -> float: return tree_bend(up, height, wind))
	draw_texture(_front, Vector2.ZERO)
	_draw_grass()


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
func _draw_grass() -> void:
	var cell: float = _grass["cell"]
	var height: float = _grass["height"]
	for i in int(SCREEN_WIDTH / cell):
		var x := i * cell
		var pose := roundf(wind_at(x, _seconds) * 1.2) + 1.0
		draw_texture_rect_region(_grass_sheet, Rect2(x, _grass["y"], cell, height), Rect2(x, clampf(pose, 0.0, 2.0) * height, cell, height))
