class_name FeedLayer
extends Node2D
## 餵食器每隔一段時間從土牆上的噴口撒下幾顆飼料。只是畫面效果，不影響魚。
## 過程（2027-01-02 使用者決定）：噴口掉出來 → 碰到水面就看不見（水面會折射）→ 低於水面那條線才出現，慢慢往下飄 → 落在水底，淡化消失

const SPRINKLE_SECONDS := 10.0
const GRAINS_MIN := 3
const GRAINS_MAX := 5
## 同一次的飼料一顆接一顆掉出來，前後相隔這麼久
const GRAIN_GAP := 0.12
## 每秒往下飄幾個像素，從水面那條線到水底約 11～18 秒
const SINK_SPEED := Vector2(8, 12.5)
## 從噴口掉下來越掉越快，每秒增加多少速度
const GRAVITY := 130.0
## 飼料碰到水面的高度
const SURFACE := 138.0
## 在水面底下看不見的那一段，每秒往下幾個像素
const HIDDEN_SPEED := 26.0
const WATER_LINE := EquipmentLayer.WATER_LINE
## 落在水底後，這麼多秒淡化消失
const FADE_SECONDS := 2.5
const GRAIN_HEIGHT := 2.0
## 往下飄時慢慢散開，每秒往旁邊最多幾個像素
const SPREAD_SPEED := 1.25
const SWAY_PIXELS := 3.0
const SWAY_SECONDS := 5.0
const COLORS: Array[Color] = [Color8(248, 206, 80), Color8(255, 232, 150), Color8(214, 158, 52)]

var state: GameState

var _grains: Array[Dictionary] = []
var _until_sprinkle := 0.0
var _scene := ""


## 飼料在這個高度看得到的上下範圍：碰到水面就藏起來，低於水面那條線再出現。都看不到時高度是 0。
static func visible_span(y: float) -> Vector2:
	if y < SURFACE:
		return Vector2(y, minf(GRAIN_HEIGHT, SURFACE - y))
	var top := maxf(y, WATER_LINE)
	return Vector2(top, maxf(0.0, y + GRAIN_HEIGHT - top))


## 落在水底多久了：一開始不透明，慢慢變成看不見
static func alpha_at(rest_seconds: float) -> float:
	return clampf(1.0 - rest_seconds / FADE_SECONDS, 0.0, 1.0)


func count() -> int:
	return _grains.size()


func update_view(delta: float) -> void:
	# 換場景後水底高度不同，之前撒的就不留
	if _scene != state.current_scene:
		_scene = state.current_scene
		_grains.clear()
		queue_redraw()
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
		_move(grain, delta)
	_grains = _grains.filter(func(grain: Dictionary) -> bool: return grain["rest"] < FADE_SECONDS)
	queue_redraw()


func _move(grain: Dictionary, delta: float) -> void:
	var at: Vector2 = grain["at"]
	if at.y >= grain["land"]:
		grain["rest"] += delta
		return
	grain["age"] += delta
	if at.y < SURFACE:
		grain["fall"] += GRAVITY * delta
		at.y += grain["fall"] * delta
	else:
		at.y += (HIDDEN_SPEED if at.y < WATER_LINE else grain["speed"]) * delta
		at.x += grain["spread"] * delta
	at.y = minf(at.y, grain["land"])
	grain["at"] = at


func _add_grain(wait: float) -> void:
	var stage := state.upgrades.stage(state.upgrades.find_equipment("feeder"))
	var half_width := EquipmentLayer.FEEDER_OUTLET_HALF_WIDTHS[stage - 1]
	var seabed: Array = state.find_scene(state.current_scene)["seabed"]
	_grains.append({
		"at": EquipmentLayer.feeder_outlet(stage) + Vector2(randf_range(-half_width, half_width), -GRAIN_HEIGHT),
		# 要是整數，不然和座標比較時會差一點點，永遠不算到底
		"land": roundf(randf_range(seabed[0], seabed[1])) - GRAIN_HEIGHT,
		"fall": 0.0,
		"rest": 0.0,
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
		var span := visible_span(roundf(at.y))
		if span.y <= 0.0:
			continue
		# 從 0 開始左右飄，才會剛好從噴口出來
		var sway: float = sin(grain["age"] * TAU / SWAY_SECONDS) * SWAY_PIXELS * grain["side"]
		var left := roundf(at.x + sway - grain["size"] / 2.0)
		draw_rect(Rect2(left, span.x, grain["size"], span.y), Color(grain["color"], alpha_at(grain["rest"])))
