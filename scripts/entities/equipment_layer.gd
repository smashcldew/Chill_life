class_name EquipmentLayer
extends Node2D
## 擺在岸邊的餵食器和撈網。解鎖後才出現，外觀隨階段變大。

const GROUND_Y := 110.0
const FEEDER_X := 316.0
const NET_X := 372.0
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

## 網子破掉時：幾秒破一級、用力晃幾秒、最多晃幾個像素
const TEAR_SECONDS := 0.3
const JOLT_SECONDS := 1.2
const JOLT_PIXELS := 5.0
const JOLT_SPEED := 22.0
## 斷掉的線慢慢沉下去，幾秒後看不見
const THREADS := 12
const THREAD_SECONDS := 3.5

var state: GameState

var _seconds := 0.0


## 擺在岸邊的設備，圖片左上角在場景裡的位置。
static func top_left_of(equipment_id: String, stage: int) -> Vector2:
	if equipment_id == "feeder":
		return Vector2(FEEDER_X, GROUND_Y) - FEEDER_ANCHORS[stage - 1]
	return Vector2(NET_X, GROUND_Y) - NET_ANCHORS[stage - 1]


## 設備現在的樣子：飼料槽看飼料量，撈網看有沒有破。
static func picture_of(state: GameState, equipment_id: String) -> Texture2D:
	var stage := state.upgrades.stage(state.upgrades.find_equipment(equipment_id))
	var skin := state.wardrobe.using(equipment_id)
	if equipment_id == "feeder":
		return SupplyArt.feeder(stage, skin, state.supplies.fill("feeder"))
	return SupplyArt.net(stage, skin, net_tear(state.supplies))


## 網子破到第幾級。快用完時先有一個小洞，破掉時一級一級裂開。
static func net_tear(supplies: Supplies) -> int:
	if supplies.is_empty("net"):
		return mini(SupplyArt.TEARS, 1 + int(supplies.empty_seconds("net") / TEAR_SECONDS))
	return 1 if supplies.fill("net") == Supplies.Fill.LOW else 0


## 餵食器的出口在場景裡的位置。
static func feeder_outlet(stage: int) -> Vector2:
	return top_left_of("feeder", stage) + FEEDER_OUTLETS[stage - 1] + Vector2(0, FEEDER_PIPE_EXTRA)


## 畫出擺在岸邊的設備，在 _draw() 裡呼叫。texture 用 picture_of() 拿，每款外觀的大小和出口位置都一樣。介面的預覽圖也用這個，offset 是整個場景的位移。
## seconds 是撈網飄動的時間，0 = 不飄。jolt 是網子剛破時往旁邊晃幾個像素。
static func draw_item(canvas: CanvasItem, equipment_id: String, stage: int, texture: Texture2D, offset: Vector2,
		color := Color.WHITE, seconds := 0.0, jolt := 0.0) -> void:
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
		_draw_swaying_net(canvas, texture, at, line, color, seconds, jolt)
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
static func _draw_swaying_net(canvas: CanvasItem, texture: Texture2D, at: Vector2, line: float, color: Color, seconds: float, jolt: float) -> void:
	var width := float(texture.get_width())
	for row in texture.get_height() + NET_ROPE_EXTRA:
		var y := at.y + row
		var from := row if row < NET_ROPE_ROW else maxi(NET_ROPE_ROW, row - NET_ROPE_EXTRA)
		var is_wet := y >= line
		var aside := net_sway(y - line, seconds) + roundf(jolt * clampf((y - line) / SWAY_DEPTH, 0.0, 1.0))
		canvas.draw_texture_rect_region(texture, Rect2(at.x + aside, y, width, 1),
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
	var texture := picture_of(state, id)
	if id == "feeder" or not state.supplies.is_empty("net"):
		draw_item(self, id, stage, texture, Vector2.ZERO, Color.WHITE, _seconds)
		return
	var broken := state.supplies.empty_seconds("net")
	var jolt := sin(broken * JOLT_SPEED) * JOLT_PIXELS * maxf(0.0, 1.0 - broken / JOLT_SECONDS)
	draw_item(self, id, stage, texture, Vector2.ZERO, Color.WHITE, _seconds, jolt)
	if broken < THREAD_SECONDS:
		_draw_threads(SupplyArt.thread_color(stage, state.wardrobe.using(id)), stage, broken)


## 斷線從網子裡散開，慢慢沉下去，越來越透明。
func _draw_threads(color: Color, stage: int, broken: float) -> void:
	var width := 10.0 + stage * 6.0
	color = Color(color * UNDER_WATER, 1.0 - broken / THREAD_SECONDS)
	for i in THREADS:
		# 用編號算出每條線不同的位置和速度，不用另外記
		var spread := fposmod(i * 0.618, 1.0) * 2.0 - 1.0
		var at := GameState.NET_POS + Vector2(spread * width / 2.0, i % 4 * 4.0)
		at += Vector2(spread * 7.0 * sqrt(broken), broken * (5.0 + i % 5 * 2.5))
		at.x += sin(broken * 2.5 + i) * 2.0
		draw_rect(Rect2(at.round(), Vector2(3, 1) if i % 3 == 0 else Vector2(1, 3)), color)
