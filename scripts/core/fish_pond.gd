class_name FishPond
extends RefCounted
## 魚的刷新、上限和游動。純邏輯，不依賴節點和畫面。

const SCREEN_WIDTH := 480.0
const FISH_WIDTH := 32.0
## 游到離畫面邊緣這麼近就回頭
const EDGE := 8.0
const MOVE_STEP := 0.1
## 平均每隔幾秒隨意回頭一次
const TURN_SECONDS := 12.0

var fishes: Array[Fish] = []
var spawn_seconds := 0.0
var capacity := 0

var _kinds: Array
var _swim: Dictionary
var _rng: RandomNumberGenerator
var _spawn_time := 0.0


func _init(config: Dictionary, rng: RandomNumberGenerator) -> void:
	_kinds = config["kinds"]
	_swim = config["swim"]
	_rng = rng
	var base: Dictionary = config["base_spawn"]
	spawn_seconds = base["seconds"]
	capacity = int(base["capacity"])


func advance(delta: float) -> void:
	_advance_swimming(delta)
	_advance_spawning(delta)


## 把魚從水裡拿走。魚已經不在水裡時回傳 false，避免同一條魚算兩次。
func remove(fish: Fish) -> bool:
	var index := fishes.find(fish)
	if index < 0:
		return false
	fishes.remove_at(index)
	return true


func is_on_screen(fish: Fish) -> bool:
	return fish.x >= 0.0 and fish.x <= SCREEN_WIDTH - FISH_WIDTH


## 包含上下浮動的位置。
func position_of(fish: Fish) -> Vector2:
	var bob: float = sin(fish.bob_time * TAU / _swim["bob_seconds"]) * _swim["bob_pixels"]
	return Vector2(fish.x, fish.y + bob)


## 水裡滿了就不計時，有空位才從頭開始算。
func _advance_spawning(delta: float) -> void:
	while fishes.size() < capacity:
		var used := minf(delta, maxf(0.0, spawn_seconds - _spawn_time))
		_spawn_time += used
		delta -= used
		if _spawn_time < spawn_seconds:
			return
		_spawn_time = 0.0
		# 新的魚從畫面外游進來
		_add_fish(-FISH_WIDTH if _rng.randf() < 0.5 else SCREEN_WIDTH)
	_spawn_time = 0.0


func _add_fish(start_x: float) -> void:
	var fish := Fish.new()
	fish.kind = WeightedPick.pick(_kinds, _rng)
	fish.x = start_x
	fish.y = _rng.randf_range(_swim["min_y"], _swim["max_y"])
	fish.speed = _rng.randf_range(_swim["min_speed"], _swim["max_speed"])
	fish.direction = 1 if _rng.randf() < 0.5 else -1
	fish.bob_time = _rng.randf_range(0.0, _swim["bob_seconds"])
	_turn_at_edge(fish)
	fishes.append(fish)


func _advance_swimming(delta: float) -> void:
	while delta > 0.0:
		var step := minf(delta, MOVE_STEP)
		delta -= step
		for fish in fishes:
			fish.x += fish.direction * fish.speed * step
			fish.bob_time += step
			if _rng.randf() < step / TURN_SECONDS:
				fish.direction = -fish.direction
			_turn_at_edge(fish)


func _turn_at_edge(fish: Fish) -> void:
	if fish.x < EDGE:
		fish.direction = 1
	elif fish.x > SCREEN_WIDTH - EDGE - FISH_WIDTH:
		fish.direction = -1
