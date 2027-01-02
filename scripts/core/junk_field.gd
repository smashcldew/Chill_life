class_name JunkField
extends RefCounted
## 垃圾的刷新、漂流，以及被磁鐵吸走。純邏輯，不依賴節點和畫面。

signal collected(kind: Dictionary, at: Vector2)
## 垃圾剛被拉出水面，x 是釣線的位置
signal surfaced(x: float)

const SCREEN_WIDTH := 480.0
## 中心離畫面邊緣這麼遠時，整個垃圾都在畫面外
const OUTSIDE := 16.0
const MOVE_STEP := 0.05
## 被吸住的垃圾掛在磁鐵中心下面這麼遠
const HANG := Vector2(0, 10)
## 從水面飛到人物頭上的秒數
const TOSS_FLY_SECONDS := 0.1

var junks: Array[Junk] = []
var magnet_range := 0.0
## 收竿時磁鐵被拉高多少；0 = 在定位
var lift := 0.0
## 垃圾拉出水面後過了幾秒；0 = 沒有在拉
var toss_time := 0.0
## 垃圾拉出水面後停在這裡（人物頭上）
var toss_to := Vector2.ZERO
## 人物自己去釣魚時，垃圾來得比較慢
var is_slow := false

## 所有場景的垃圾，和目前場景會出現的
var _all_kinds: Array
var _kinds: Array
var _spawn: Dictionary
var _drift: Dictionary
var _catch: Dictionary
var _rng: RandomNumberGenerator
var _spawn_time := 0.0
var _hold_time := 0.0


func _init(config: Dictionary, scene: String, rng: RandomNumberGenerator) -> void:
	_all_kinds = config["kinds"]
	use_kinds_of(scene)
	_spawn = config["spawn"]
	_drift = config["drift"]
	_catch = config["catch"]
	_rng = rng


## magnet_ready 為 true 時（釣魚中，而且磁鐵已垂到定位）才會吸新的垃圾。
## 一次只吸一個，其他的就算在範圍內也照常漂流。
## 已經被吸住的垃圾一定會拉上岸。磁鐵收上來再放回去的這段時間，不會吸新的。
func advance(delta: float, magnet_ready: bool, magnet: Vector2) -> void:
	while delta > 0.0:
		var step := minf(delta, MOVE_STEP)
		delta -= step
		_advance_spawning(step)
		for junk in junks.duplicate():
			_advance_junk(junk, step, magnet_ready and lift <= 0.0, magnet)
		_advance_lift(step, magnet)


## 換場景：還在漂的垃圾消失，已經吸住的直接算拿到。
func move_to(scene: String) -> void:
	use_kinds_of(scene)
	var caught := junks.filter(func(junk: Junk) -> bool: return junk.state != Junk.State.DRIFTING)
	junks.clear()
	toss_time = 0.0
	_hold_time = 0.0
	_spawn_time = 0.0
	for junk: Junk in caught:
		collected.emit(junk.kind, toss_to)


## 之後只出現這個場景的垃圾。
func use_kinds_of(scene: String) -> void:
	_kinds = _all_kinds.filter(func(kind: Dictionary) -> bool: return kind["scene"] == scene)


## 有垃圾正在被吸或拉上岸。
func is_catching() -> bool:
	return junks.any(func(junk: Junk) -> bool: return junk.state != Junk.State.DRIFTING)


## 磁鐵從定位拉到水面有多高。
func water_height(magnet: Vector2) -> float:
	return magnet.y - _catch["surface_y"]


## 磁鐵在水裡上下的速度，每秒幾個像素。
func reel_speed() -> float:
	return _catch["reel_speed"]


## 正在收竿，磁鐵上掛著垃圾。
func is_reeling() -> bool:
	return junks.any(func(junk: Junk) -> bool: return junk.state == Junk.State.REELING)


## 剛拉出水面的垃圾的中心位置，沒有時回傳 null。
func tossed_at() -> Variant:
	for junk in junks:
		if junk.state == Junk.State.TOSSED:
			return Vector2(junk.x, junk.y)
	return null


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
	if _spawn_time >= _spawn["slow_seconds" if is_slow else "seconds"] - 0.0001:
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
			if magnet_ready and not is_catching() and at.distance_to(magnet) <= magnet_range:
				junk.y = at.y
				junk.state = Junk.State.PULLED
			elif junk.x < -OUTSIDE or junk.x > SCREEN_WIDTH + OUTSIDE:
				junks.erase(junk)
		Junk.State.PULLED:
			var moved := Vector2(junk.x, junk.y).move_toward(magnet + HANG, _catch["pull_speed"] * step)
			junk.x = moved.x
			junk.y = moved.y
			if moved.is_equal_approx(magnet + HANG):
				junk.state = Junk.State.REELING


## 有垃圾掛著就慢慢往上收，到水面停一下，再一下子拉到人物頭上。
## 垃圾在頭上變成金幣後，磁鐵從竿尖重新放回水裡。
func _advance_lift(step: float, magnet: Vector2) -> void:
	if toss_time > 0.0:
		_advance_toss(step, magnet)
		return
	if not is_reeling():
		# 在空中很快掉下去，碰到水面後和收線一樣慢慢沉
		var in_water := water_height(magnet)
		if lift > in_water:
			lift = maxf(in_water, lift - _catch["drop_speed"] * step)
		else:
			lift = maxf(0.0, lift - _catch["reel_speed"] * step)
		return
	var top := water_height(magnet)
	lift = minf(top, lift + _catch["reel_speed"] * step)
	for junk in junks:
		if junk.state == Junk.State.REELING:
			junk.y = magnet.y + HANG.y - lift
	if lift < top:
		return
	_hold_time += step
	if _hold_time < _catch["hold_seconds"]:
		return
	_hold_time = 0.0
	toss_time = step
	for junk in junks:
		if junk.state == Junk.State.REELING:
			junk.state = Junk.State.TOSSED
	surfaced.emit(magnet.x)


func _advance_toss(step: float, magnet: Vector2) -> void:
	toss_time += step
	var start := Vector2(magnet.x, _catch["surface_y"] + HANG.y)
	var at := start.lerp(toss_to, minf(1.0, toss_time / TOSS_FLY_SECONDS))
	var is_over: bool = toss_time >= _catch["toss_seconds"]
	for junk in junks.duplicate():
		if junk.state != Junk.State.TOSSED:
			continue
		junk.x = at.x
		junk.y = at.y
		if is_over:
			junks.erase(junk)
			collected.emit(junk.kind, toss_to)
	if is_over:
		toss_time = 0.0
		lift = magnet.y - _catch["recast_y"]
