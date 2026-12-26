class_name EquipmentLayer
extends Node2D
## 擺在岸邊的餵食器和撈網。解鎖後才出現，外觀隨階段變大。

const GROUND_Y := 110.0
const FEEDER_X := 176.0
const NET_X := 364.0
## 各階段圖片裡，對齊 (設備 x, 地面 y) 的點。和 art/make_art.py 回傳的地面錨點相同。
const FEEDER_ANCHORS: Array[Vector2] = [Vector2(14, 34), Vector2(16, 40), Vector2(20, 46), Vector2(24, 58)]
## 各階段圖片裡，餵食器管子出口的中間。飼料從這裡掉出來，見 FeedLayer
const FEEDER_OUTLETS: Array[Vector2] = [Vector2(28, 64), Vector2(32, 70), Vector2(40, 76), Vector2(48, 88)]
## 出口往上這麼多的那一排只有直直的管子，從這裡把管子拉長，管口才會貼到水面
const FEEDER_PIPE_UP := 12
const FEEDER_PIPE_EXTRA := 28
const NET_ANCHORS: Array[Vector2] = [Vector2(6, 32), Vector2(6, 40), Vector2(6, 52), Vector2(6, 60)]

## 撈網的圖在這一排只有繩子（四個階段都是），從這裡把繩子拉長，網子才會泡在水面下
const NET_ROPE_ROW := 64
const NET_ROPE_EXTRA := 36
## 浪線的位置，網子比這裡低的部分泡在水裡
const WATER_LINE := 168.0
## 泡在水裡的部分變暗，而且透出後面的水色
const UNDER_WATER := Color(0.66, 0.8, 0.8, 0.8)

## 網子被水流帶著左右飄：最多飄幾個像素、幾秒來回一次、越深的地方慢多少（弧度）
const SWAY_PIXELS := 5.0
const SWAY_SECONDS := 4.5
const SWAY_LAG := 1.1
## 從浪線往下這麼深時飄得最多
const SWAY_DEPTH := 56.0

## 圖要一直留著：只在畫的時候載入的話，畫完就被釋放，畫面上會變成白色方塊
static var _textures := {}

var state: GameState

var _seconds := 0.0


## 擺在岸邊的設備，圖片左上角在場景裡的位置。
static func top_left_of(equipment_id: String, stage: int) -> Vector2:
	if equipment_id == "feeder":
		return Vector2(FEEDER_X, GROUND_Y) - FEEDER_ANCHORS[stage - 1]
	return Vector2(NET_X, GROUND_Y) - NET_ANCHORS[stage - 1]


## 餵食器的出口在場景裡的位置。
static func feeder_outlet(stage: int) -> Vector2:
	return top_left_of("feeder", stage) + FEEDER_OUTLETS[stage - 1] + Vector2(0, FEEDER_PIPE_EXTRA)


## 設備某個階段的圖。介面的預覽圖也用這個。
static func texture_of(equipment_id: String, stage: int) -> Texture2D:
	var file := "magnet" if stage == 1 else "magnet_%d" % stage
	match equipment_id:
		"feeder":
			file = "feeder_%d" % stage
		"net":
			file = "auto_net_%d" % stage
	if not _textures.has(file):
		_textures[file] = load("res://assets/sprites/%s.png" % file)
	return _textures[file]


## 畫出擺在岸邊的設備，在 _draw() 裡呼叫。介面的預覽圖也用這個，offset 是整個場景的位移。
## seconds 是撈網飄動的時間，0 = 不飄。
static func draw_item(canvas: CanvasItem, equipment_id: String, stage: int, offset: Vector2, color := Color.WHITE, seconds := 0.0) -> void:
	var texture := texture_of(equipment_id, stage)
	var at := top_left_of(equipment_id, stage) + offset
	var width := float(texture.get_width())
	if equipment_id == "feeder":
		var pipe := FEEDER_OUTLETS[stage - 1].y - FEEDER_PIPE_UP
		var rest := texture.get_height() - pipe
		canvas.draw_texture_rect_region(texture, Rect2(at, Vector2(width, pipe)), Rect2(0, 0, width, pipe), color)
		canvas.draw_texture_rect_region(texture, Rect2(at + Vector2(0, pipe), Vector2(width, FEEDER_PIPE_EXTRA)), Rect2(0, pipe, width, 1), color)
		canvas.draw_texture_rect_region(texture, Rect2(at + Vector2(0, pipe + FEEDER_PIPE_EXTRA), Vector2(width, rest)), Rect2(0, pipe, width, rest), color)
		return
	var below := float(texture.get_height() - NET_ROPE_ROW)
	var rope_at := at + Vector2(0, NET_ROPE_ROW)
	var line := WATER_LINE + offset.y
	if seconds > 0.0:
		_draw_swaying_net(canvas, texture, at, line, color, seconds)
		return
	_draw_part(canvas, texture, Rect2(at, Vector2(width, NET_ROPE_ROW)), Rect2(0, 0, width, NET_ROPE_ROW), line, color)
	_draw_part(canvas, texture, Rect2(rope_at, Vector2(width, NET_ROPE_EXTRA)), Rect2(0, NET_ROPE_ROW, width, 1), line, color)
	_draw_part(canvas, texture, Rect2(rope_at + Vector2(0, NET_ROPE_EXTRA), Vector2(width, below)),
			Rect2(0, NET_ROPE_ROW, width, below), line, color)


## 水面下 depth 深的地方，這時往旁邊飄了幾個像素。越深飄越多，水面上不動。
static func net_sway(depth: float, seconds: float) -> float:
	var deep := clampf(depth / SWAY_DEPTH, 0.0, 1.0)
	return roundf(SWAY_PIXELS * deep * sin(seconds * TAU / SWAY_SECONDS - SWAY_LAG * deep))


## 水面上的部分照原樣畫，水面下的一排一排畫，每排移動整數個像素，才不會模糊。
static func _draw_swaying_net(canvas: CanvasItem, texture: Texture2D, at: Vector2, line: float, color: Color, seconds: float) -> void:
	var width := float(texture.get_width())
	for row in texture.get_height() + NET_ROPE_EXTRA:
		var y := at.y + row
		var from := row if row < NET_ROPE_ROW else maxi(NET_ROPE_ROW, row - NET_ROPE_EXTRA)
		var is_wet := y >= line
		canvas.draw_texture_rect_region(texture, Rect2(at.x + net_sway(y - line, seconds), y, width, 1),
				Rect2(0, from, width, 1), color * UNDER_WATER if is_wet else color)


## 畫圖的一部分，在 line 以下的用水裡的顏色。
static func _draw_part(canvas: CanvasItem, texture: Texture2D, to: Rect2, from: Rect2, line: float, color: Color) -> void:
	var dry := clampf(line - to.position.y, 0.0, to.size.y)
	var ratio := dry / to.size.y
	if ratio > 0.0:
		canvas.draw_texture_rect_region(texture, Rect2(to.position, Vector2(to.size.x, dry)),
				Rect2(from.position, Vector2(from.size.x, from.size.y * ratio)), color)
	if ratio < 1.0:
		canvas.draw_texture_rect_region(texture, Rect2(to.position + Vector2(0, dry), Vector2(to.size.x, to.size.y - dry)),
				Rect2(from.position + Vector2(0, from.size.y * ratio), Vector2(from.size.x, from.size.y * (1.0 - ratio))),
				color * UNDER_WATER)


func update_view(delta: float) -> void:
	_seconds += delta
	queue_redraw()


func _draw() -> void:
	_draw_item("feeder")
	_draw_item("net")


func _draw_item(id: String) -> void:
	if not state.is_unlocked(id):
		return
	var stage := state.upgrades.stage(state.upgrades.find_equipment(id))
	draw_item(self, id, stage, Vector2.ZERO, Color.WHITE, _seconds)
