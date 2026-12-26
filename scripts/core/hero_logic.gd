class_name HeroLogic
extends RefCounted
## 人物的狀態與移動。純邏輯，不依賴節點和畫面。
## x 是人物圖片左緣在 240x160 畫面上的位置。

## GOING_TO_DOCK：被點擊後走向碼頭，到了才拋竿並開始倒數
enum State { WALKING, GOING_TO_DOCK, FISHING }

## 釣竿尖端相對於人物左上角的位置
const ROD_TIP := Vector2(30, -4)
const MAGNET_SIZE := Vector2(12, 8)

var state := State.WALKING
var x := 0.0
## 1 = 面向右，-1 = 面向左
var facing := 1
var is_moving := false
var focus_total := 0.0
var focus_left := 0.0
## 0 = 磁鐵收起，1 = 垂到定位
var line_progress := 0.0
## 還有垃圾正在拉上岸時設為 true，倒數結束後會等它上岸才收線
var line_busy := false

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
	var dock_x: float = _config["fishing_x"]
	if is_equal_approx(x, dock_x):
		_cast()
	else:
		state = State.GOING_TO_DOCK
		is_moving = true
		facing = 1 if dock_x > x else -1
	return true


## 釣魚中或正走向碼頭時，延長這一次的時間。
func extend_focus(seconds: float) -> void:
	if state != State.WALKING:
		focus_total += seconds
		focus_left += seconds


func focus_ratio() -> float:
	return focus_left / focus_total if focus_total > 0.0 else 0.0


## 釣魚中，而且磁鐵已經垂到定位。
func is_magnet_ready() -> bool:
	return state == State.FISHING and line_progress >= 1.0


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
		line_progress = minf(1.0, line_progress + used / float(_config["cast_seconds"]))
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


## 回傳到達碼頭後剩下的時間。
func _go_to_dock(delta: float) -> float:
	var speed: float = _config["to_dock_speed"]
	var dock_x: float = _config["fishing_x"]
	var used := minf(delta, absf(dock_x - x) / speed)
	x = move_toward(x, dock_x, used * speed)
	if is_equal_approx(x, dock_x):
		x = dock_x
		_cast()
	return delta - used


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
