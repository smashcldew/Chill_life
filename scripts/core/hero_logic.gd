class_name HeroLogic
extends RefCounted
## 人物的狀態與移動。純邏輯，不依賴節點和畫面。
## x 是人物圖片左緣在 480x320 畫面上的位置。

## GOING_TO_DOCK：被點擊後走向碼頭，到了才拋竿並開始倒數
enum State { WALKING, GOING_TO_DOCK, FISHING }

## 釣竿尖端相對於人物左上角的位置
const ROD_TIP := Vector2(52, -8)
const MAGNET_SIZE := Vector2(24, 16)
## 人物上緣的位置：在岸上走動時、站在棧道前端釣魚時
const SHORE_TOP := 64.0
const DOCK_TOP := 90.0
## 磁鐵收到最高時，離竿尖的距離
const REELED_IN := 10.0
## 垃圾拉出水面後停在頭上的位置，相對於人物左上角
const OVERHEAD := Vector2(16, -28)

var state := State.WALKING
var x := 0.0
## 0 = 在岸上，1 = 站在棧道前端。中間是沿著棧道斜斜地走
var dock_progress := 0.0
## 1 = 面向右，-1 = 面向左
var facing := 1
var is_moving := false
var focus_total := 0.0
var focus_left := 0.0
## 0 = 磁鐵收起，1 = 垂到定位
var line_progress := 0.0
## 拋竿時，磁鐵離定位剩這麼高就碰到水面，之後每秒只沉 sink_speed 個像素
var sink_height := 0.0
var sink_speed := 0.0
## 還有垃圾正在拉上岸時設為 true，倒數結束後會等它上岸才收線
var line_busy := false
## 釣到垃圾收竿時，磁鐵被拉高多少
var lift := 0.0
## 正在收釣到的垃圾
var is_hauling := false
## 垃圾拉出水面後過了幾秒，見 JunkField.toss_time
var toss_time := 0.0

var _config: Dictionary
var _rng: RandomNumberGenerator
var _target_x := 0.0
var _pause_left := 0.0


func _init(config: Dictionary, rng: RandomNumberGenerator) -> void:
	_config = config
	_rng = rng
	x = _rng.randf_range(_config["walk_min_x"], _config["walk_max_x"])
	_begin_pause()


## 走到碼頭釣魚。已經在路上或釣魚中時不做事，也不重置倒數。
func start_fishing(seconds: float) -> bool:
	if state != State.WALKING or seconds <= 0.0:
		return false
	focus_total = seconds
	focus_left = seconds
	if dock_progress >= 1.0:
		_cast()
	else:
		state = State.GOING_TO_DOCK
		is_moving = true
		_face_dock()
	return true


## 釣魚中或正走向碼頭時，延長這一次的時間。
func extend_focus(seconds: float) -> void:
	if state != State.WALKING:
		focus_total += seconds
		focus_left += seconds


func focus_ratio() -> float:
	return focus_left / focus_total if focus_total > 0.0 else 0.0


## 倒數結束後，磁鐵已經被拉高，就從那裡接著收線，不用先放回水裡。
func keep_reeling_from(height: float) -> void:
	line_progress = clampf(1.0 - height / _line_length(), 0.0, 1.0)


## 磁鐵從收起到定位，總共移動多遠。
func _line_length() -> float:
	return _config["magnet_y"] - DOCK_TOP - ROD_TIP.y - REELED_IN


## 拋竿：在空中很快掉下去，碰到水面後慢慢沉。
func _lower_line(seconds: float) -> void:
	var speed := _line_length() / float(_config["cast_seconds"])
	var height := (1.0 - line_progress) * _line_length()
	if height > sink_height:
		var used := minf(seconds, (height - sink_height) / speed)
		height -= used * speed
		seconds -= used
	height = maxf(0.0, height - sink_speed * seconds)
	line_progress = 1.0 - height / _line_length() if height > 0.001 else 1.0


## 釣魚中，而且磁鐵已經垂到定位。
func is_magnet_ready() -> bool:
	return state == State.FISHING and line_progress >= 1.0


## 在碼頭上時，頭頂上方的位置。
func overhead() -> Vector2:
	return Vector2(_config["fishing_x"], DOCK_TOP) + OVERHEAD


## 磁鐵垂到定位時的中心位置。
func magnet_center() -> Vector2:
	return Vector2(_config["fishing_x"] + ROD_TIP.x, _config["magnet_y"] + MAGNET_SIZE.y / 2.0)


func advance(delta: float) -> void:
	if state == State.GOING_TO_DOCK:
		delta = _go_to_dock(delta)
		if state == State.GOING_TO_DOCK:
			return
	if state == State.FISHING:
		var used := minf(delta, focus_left)
		focus_left -= used
		delta -= used
		_lower_line(used)
		if focus_left > 0.0:
			return
		state = State.WALKING
		_begin_pause()
	# 先把線收完才走動
	if line_progress > 0.0:
		if line_busy:
			return
		var cast_seconds: float = _config["cast_seconds"]
		var reel := minf(delta, line_progress * cast_seconds)
		line_progress -= reel / cast_seconds
		delta -= reel
		if line_progress > 0.0001:
			return
		line_progress = 0.0
	_walk(delta)


## 人物上緣現在的高度。
func top() -> float:
	return lerpf(SHORE_TOP, DOCK_TOP, dock_progress)


## 站到棧道前端。
func stand_on_dock() -> void:
	_set_dock_progress(1.0)


## 還在岸上時面向棧道入口，踏上棧道後面向前端。
func _face_dock() -> void:
	var toward: float = _config["fishing_x"] if dock_progress > 0.0 or is_equal_approx(x, _config["dock_entry_x"]) \
			else _config["dock_entry_x"]
	facing = 1 if toward > x else -1


func _set_dock_progress(value: float) -> void:
	dock_progress = value
	x = lerpf(_config["dock_entry_x"], _config["fishing_x"], value)


## 沿著棧道走向 target（0 或 1），回傳走到後剩下的時間。
func _walk_dock(target: float, speed: float, delta: float) -> float:
	var length := Vector2(_config["fishing_x"] - _config["dock_entry_x"], DOCK_TOP - SHORE_TOP).length()
	var used := minf(delta, absf(target - dock_progress) * length / speed)
	var progress := move_toward(dock_progress, target, used * speed / length)
	_set_dock_progress(target if is_equal_approx(progress, target) else progress)
	return delta - used


## 先走到棧道入口，再走到前端。回傳到達後剩下的時間。
func _go_to_dock(delta: float) -> float:
	var speed: float = _config["to_dock_speed"]
	var entry_x: float = _config["dock_entry_x"]
	if dock_progress <= 0.0:
		var used := minf(delta, absf(entry_x - x) / speed)
		x = move_toward(x, entry_x, used * speed)
		delta -= used
		if not is_equal_approx(x, entry_x):
			return delta
	_face_dock()
	delta = _walk_dock(1.0, speed, delta)
	if dock_progress >= 1.0:
		_cast()
	return delta


func _cast() -> void:
	state = State.FISHING
	is_moving = false
	facing = 1


func _walk(delta: float) -> void:
	var speed: float = _config["walk_speed"]
	while delta > 0.0:
		if not is_moving:
			var waited := minf(delta, _pause_left)
			_pause_left -= waited
			delta -= waited
			if _pause_left > 0.0:
				return
			if dock_progress <= 0.0:
				_pick_target()
		if dock_progress > 0.0:
			# 釣完魚先沿著棧道走回岸上，再決定要去哪裡
			is_moving = true
			facing = -1 if _config["dock_entry_x"] < x else 1
			delta = _walk_dock(0.0, speed, delta)
			if dock_progress > 0.0:
				return
			_pick_target()
		var walked := minf(delta, absf(_target_x - x) / speed)
		x = move_toward(x, _target_x, walked * speed)
		delta -= walked
		if is_equal_approx(x, _target_x):
			x = _target_x
			_begin_pause()


func _begin_pause() -> void:
	is_moving = false
	_pause_left = _rng.randf_range(_config["pause_min_seconds"], _config["pause_max_seconds"])


func _pick_target() -> void:
	var low: float = _config["walk_min_x"]
	var high: float = _config["walk_max_x"]
	var distance: float = _config["min_walk_distance"]
	_target_x = _rng.randf_range(low, high)
	# 太近的目標改成往空間大的一側走
	if absf(_target_x - x) < distance:
		_target_x = x + distance if high - x > x - low else x - distance
	facing = 1 if _target_x > x else -1
	is_moving = true
