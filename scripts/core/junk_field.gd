class_name JunkField
extends RefCounted
## 垃圾的刷新、漂流，以及被磁鐵吸走。純邏輯，不依賴節點和畫面。

signal collected(kind: Dictionary, at: Vector2)

const SCREEN_WIDTH := 240.0
## 中心離畫面邊緣這麼遠時，整個垃圾都在畫面外
const OUTSIDE := 8.0
const MOVE_STEP := 0.05

var junks: Array[Junk] = []
var magnet_range := 0.0

var _kinds: Array
var _spawn: Dictionary
var _drift: Dictionary
var _catch: Dictionary
var _rng: RandomNumberGenerator
var _spawn_time := 0.0


func _init(config: Dictionary, rng: RandomNumberGenerator) -> void:
	_kinds = config["kinds"]
	_spawn = config["spawn"]
	_drift = config["drift"]
	_catch = config["catch"]
	_rng = rng


## magnet_ready 為 true 時（釣魚中，而且磁鐵已垂到定位）才會吸新的垃圾。
## 已經被吸住的垃圾一定會拉上岸。
func advance(delta: float, magnet_ready: bool, magnet: Vector2) -> void:
	while delta > 0.0:
		var step := minf(delta, MOVE_STEP)
		delta -= step
		_advance_spawning(step)
		for junk in junks.duplicate():
			_advance_junk(junk, step, magnet_ready, magnet)


## 有垃圾正在被吸或拉上岸。
func is_catching() -> bool:
	return junks.any(func(junk: Junk) -> bool: return junk.state != Junk.State.DRIFTING)


## 包含上下浮動的中心位置。
func position_of(junk: Junk) -> Vector2:
	if junk.state != Junk.State.DRIFTING:
		return Vector2(junk.x, junk.y)
	var bob: float = sin(junk.bob_time * TAU / _drift["bob_seconds"]) * _drift["bob_pixels"]
	return Vector2(junk.x, junk.y + bob)


## 水裡滿了就不計時，有空位才從頭開始算。
func _advance_spawning(step: float) -> void:
	if junks.size() >= int(_spawn["capacity"]):
		_spawn_time = 0.0
		return
	_spawn_time += step
	# 容許極小的誤差，避免浮點數累加後晚一步才刷新
	if _spawn_time >= _spawn["seconds"] - 0.0001:
		_spawn_time = 0.0
		_add_junk()


func _add_junk() -> void:
	var junk := Junk.new()
	junk.kind = WeightedPick.pick(_kinds, _rng)
	junk.direction = 1 if _rng.randf() < 0.5 else -1
	junk.x = -OUTSIDE if junk.direction > 0 else SCREEN_WIDTH + OUTSIDE
	junk.y = _rng.randf_range(_drift["min_y"], _drift["max_y"])
	junk.bob_time = _rng.randf_range(0.0, _drift["bob_seconds"])
	junks.append(junk)


func _advance_junk(junk: Junk, step: float, magnet_ready: bool, magnet: Vector2) -> void:
	match junk.state:
		Junk.State.DRIFTING:
			junk.bob_time += step
			junk.x += junk.direction * (SCREEN_WIDTH + OUTSIDE * 2.0) / _drift["cross_seconds"] * step
			var at := position_of(junk)
			if magnet_ready and at.distance_to(magnet) <= magnet_range:
				junk.y = at.y
				junk.state = Junk.State.PULLED
			elif junk.x < -OUTSIDE or junk.x > SCREEN_WIDTH + OUTSIDE:
				junks.erase(junk)
		Junk.State.PULLED:
			var moved := Vector2(junk.x, junk.y).move_toward(magnet, _catch["pull_speed"] * step)
			junk.x = moved.x
			junk.y = moved.y
			if moved.is_equal_approx(magnet):
				junk.state = Junk.State.REELING
		Junk.State.REELING:
			junk.y -= _catch["reel_speed"] * step
			if junk.y <= _catch["reel_top_y"]:
				junks.erase(junk)
				collected.emit(junk.kind, Vector2(junk.x, junk.y))
