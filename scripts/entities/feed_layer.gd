class_name FeedLayer
extends Node2D
## 餵食器每隔一段時間從出口撒下幾顆飼料：在水裡慢慢往下飄，越靠近水底越透明。只是畫面效果，不影響魚。

const SPRINKLE_SECONDS := 10.0
const GRAINS_MIN := 3
const GRAINS_MAX := 5
## 同一次的飼料一顆接一顆掉出來，前後相隔這麼久
const GRAIN_GAP := 0.12
## 每秒往下飄幾個像素，從水面到水底約 11～18 秒
const SINK_SPEED := Vector2(8, 12.5)
const WATER_LINE := EquipmentLayer.WATER_LINE
## 飄到這裡就完全透明
const BOTTOM := 308.0
## 往下飄時慢慢散開，每秒往旁邊最多幾個像素
const SPREAD_SPEED := 1.25
const SWAY_PIXELS := 3.0
const SWAY_SECONDS := 5.0
## 從出口的中間往左右多遠都可能掉出來
const OUTLET_HALF_WIDTH := 3.0
const COLORS: Array[Color] = [Color8(248, 206, 80), Color8(255, 232, 150), Color8(214, 158, 52)]

var state: GameState

var _grains: Array[Dictionary] = []
var _until_sprinkle := 0.0


## 越深越透明：水面上是 1，到水底是 0。
static func alpha_at(y: float) -> float:
	return clampf((BOTTOM - y) / (BOTTOM - WATER_LINE), 0.0, 1.0)


func count() -> int:
	return _grains.size()


func update_view(delta: float) -> void:
	# 沒有飼料就不撒，已經在水裡的照樣往下飄
	if state.is_unlocked("feeder") and not state.supplies.is_empty("feeder"):
		_until_sprinkle -= delta
		if _until_sprinkle <= 0.0:
			_until_sprinkle += SPRINKLE_SECONDS
			for i in randi_range(GRAINS_MIN, GRAINS_MAX):
				_add_grain(i * GRAIN_GAP)
	if _grains.is_empty():
		return
	for grain in _grains:
		if grain["wait"] > 0.0:
			grain["wait"] -= delta
			continue
		var at: Vector2 = grain["at"]
		at.y += grain["speed"] * delta
		at.x += grain["spread"] * delta
		grain["age"] += delta
		grain["at"] = at
	_grains = _grains.filter(func(grain: Dictionary) -> bool: return grain["at"].y < BOTTOM)
	queue_redraw()


func _add_grain(wait: float) -> void:
	var stage := state.upgrades.stage(state.upgrades.find_equipment("feeder"))
	_grains.append({
		"at": EquipmentLayer.feeder_outlet(stage) + Vector2(randf_range(-OUTLET_HALF_WIDTH, OUTLET_HALF_WIDTH), 0),
		"speed": randf_range(SINK_SPEED.x, SINK_SPEED.y),
		"color": COLORS.pick_random(),
		"size": 3.0 if randf() < 0.25 else 2.0,
		"side": [-1.0, 1.0].pick_random(),
		"spread": randf_range(-SPREAD_SPEED, SPREAD_SPEED),
		"age": 0.0,
		"wait": wait,
	})


func _draw() -> void:
	for grain in _grains:
		if grain["wait"] > 0.0:
			continue
		var at: Vector2 = grain["at"]
		# 從 0 開始左右飄，才會剛好從管口出來
		var sway: float = sin(grain["age"] * TAU / SWAY_SECONDS) * SWAY_PIXELS * grain["side"]
		var corner := (at + Vector2(sway - grain["size"] / 2.0, 0)).round()
		draw_rect(Rect2(corner, Vector2(grain["size"], 2)), Color(grain["color"], alpha_at(at.y)))
