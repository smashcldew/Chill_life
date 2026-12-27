class_name SplashLayer
extends Node2D
## 垃圾被拉出水面時的水花。
## 先翻起一圈薄薄的水冠，邊緣散成大小不一的水滴，照重力落下，落回水面時有小漣漪。
## 垃圾離開水面後還會滴水。每次的形狀都不一樣。

const GRAVITY := 420.0
## 水面是斜斜看過去的，圓圈的前後要壓扁
const FLATTEN := 0.28
## 水冠：幾秒後散掉、一開始的半徑、每秒往外幾個像素
const CROWN_SECONDS := 0.36
const CROWN_RADIUS := 6.0
const CROWN_SPREAD := 30.0
## 凹下的地方和突起的地方，往上噴的速度（各有一個範圍）
const CROWN_LOW := Vector2(58, 78)
const CROWN_HIGH := Vector2(94, 134)
const CROWN_POINTS := 96
## 一圈有幾個突起的地方
const CROWN_TIPS := 7
## 從水冠邊緣甩出去的水滴、被垃圾從中間帶起來的水滴
const RIM_DROPS := 14
const LIFTED_DROPS := 7
const RIPPLE_SECONDS := 0.4
## 垃圾離開水面後，滴水滴多久、隔多久一滴
const DRIP_SECONDS := 0.42
const DRIP_GAP := 0.055
## 顏色取自水面和浪線，亮的地方也帶一點水色
const LIGHT := Color8(206, 244, 230)
const MIDDLE := Color8(122, 206, 190)
const SHADE := Color8(58, 156, 154)

## 水面的高度，水滴落到這裡就變成漣漪
var water_y := 168.0

var _crowns: Array[Dictionary] = []
var _drops: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _drip_time := 0.0
var _until_drip := 0.0


func splash(x: float) -> void:
	var center := Vector2(x, water_y - 3.0)
	var tips: Array[float] = []
	for i in CROWN_TIPS:
		tips.append(randf_range(CROWN_LOW.x, CROWN_LOW.y))
		tips.append(randf_range(CROWN_HIGH.x, CROWN_HIGH.y))
	_crowns.append({"at": center, "tips": tips, "turn": randf() * TAU, "age": 0.0})
	for i in RIM_DROPS:
		var angle := randf() * TAU
		var speed := randf_range(16.0, 58.0)
		var ring := Vector2(cos(angle), sin(angle) * FLATTEN)
		_add_drop(center + ring * CROWN_RADIUS, Vector2(ring.x * speed, -randf_range(62.0, 138.0)),
				center.y + ring.y * (CROWN_RADIUS + speed * 0.4), _drop_size(), randf_range(0.0, 0.09))
	for i in LIFTED_DROPS:
		_add_drop(center + Vector2(randf_range(-3.0, 3.0), 0), Vector2(randf_range(-12.0, 9.0), -randf_range(80.0, 178.0)),
				center.y + randf_range(-1.0, 2.0), _drop_size(), randf_range(0.0, 0.05))
	_drip_time = DRIP_SECONDS
	_until_drip = 0.0


## junk_at 是剛拉出水面的垃圾的中心，沒有時給 null。land_y 是垃圾下方接住水滴的高度（人物頭頂）。
func update_view(delta: float, junk_at: Variant = null, land_y := 0.0) -> void:
	if junk_at != null:
		_drip_from(junk_at, land_y, delta)
	if is_calm():
		return
	for crown in _crowns:
		crown["age"] += delta
	for ripple in _ripples:
		ripple["age"] += delta
	for drop in _drops:
		_move_drop(drop, delta)
	_crowns = _crowns.filter(func(crown: Dictionary) -> bool: return crown["age"] < CROWN_SECONDS)
	_ripples = _ripples.filter(func(ripple: Dictionary) -> bool: return ripple["age"] < RIPPLE_SECONDS)
	_drops = _drops.filter(func(drop: Dictionary) -> bool: return not drop["landed"])
	queue_redraw()


## 畫面上已經沒有水花。
func is_calm() -> bool:
	return _crowns.is_empty() and _drops.is_empty() and _ripples.is_empty()


## 小水滴多，大水滴少。
static func _drop_size() -> int:
	var roll := randf()
	return 1 if roll < 0.3 else 2 if roll < 0.72 else 3


func _add_drop(at: Vector2, speed: Vector2, land_y: float, size: int, wait := 0.0) -> void:
	# 水面下的部分是側面看進去的，漣漪只能在水面上
	_drops.append({"at": at, "speed": speed, "land_y": minf(land_y, water_y - 2.0), "size": size, "wait": wait, "landed": false})


func _move_drop(drop: Dictionary, delta: float) -> void:
	if drop["wait"] > 0.0:
		drop["wait"] -= delta
		return
	drop["speed"] += Vector2(0, GRAVITY * delta)
	drop["at"] += drop["speed"] * delta
	if drop["speed"].y > 0.0 and drop["at"].y >= drop["land_y"]:
		drop["landed"] = true
		# 落在人物身上的不會有漣漪
		if drop["land_y"] > water_y - 12.0:
			_ripples.append({"at": Vector2(drop["at"].x, drop["land_y"]), "size": drop["size"], "age": 0.0})


func _drip_from(junk_at: Vector2, land_y: float, delta: float) -> void:
	_drip_time -= delta
	_until_drip -= delta
	if _drip_time <= 0.0 or _until_drip > 0.0:
		return
	# 越後面滴得越慢
	_until_drip = DRIP_GAP * (1.0 + 2.0 * (1.0 - _drip_time / DRIP_SECONDS))
	_add_drop(junk_at + Vector2(randf_range(-6.0, 6.0), 10.0), Vector2(randf_range(-6.0, 6.0), randf_range(0.0, 20.0)),
			land_y, 2 if randf() < 0.6 else 3)


func _draw() -> void:
	for ripple in _ripples:
		_draw_ripple(ripple)
	for crown in _crowns:
		_draw_crown(crown)
	for drop in _drops:
		if drop["wait"] <= 0.0:
			_draw_drop(drop)


## 同一個像素只畫一次，半透明才不會疊得一塊深一塊淺。
func _draw_crown(crown: Dictionary) -> void:
	var pixels := {}
	# 先畫後面那一半，再畫前面
	for half: int in [-1, 1]:
		for i in CROWN_POINTS:
			var angle := PI * (i + 0.5) / CROWN_POINTS * half
			_add_wall(pixels, crown, angle, half > 0)
	for pixel: Vector2i in pixels:
		draw_rect(Rect2(pixel, Vector2.ONE), pixels[pixel])


## 水冠在這個角度的一片水：從水面往上、往外斜，頂端最亮，越晚破洞越多。
func _add_wall(pixels: Dictionary, crown: Dictionary, angle: float, is_front: bool) -> void:
	var age: float = crown["age"]
	var fade := age / CROWN_SECONDS
	var ring := Vector2(cos(angle), sin(angle) * FLATTEN)
	var up := _crown_speed(crown, angle) * age - GRAVITY * age * age / 2.0
	if up < 1.0:
		return
	var base: Vector2 = crown["at"] + ring * (CROWN_RADIUS + CROWN_SPREAD * age * 0.45)
	var rim: Vector2 = crown["at"] + ring * (CROWN_RADIUS + CROWN_SPREAD * age * 1.4) - Vector2(0, up)
	var steps := maxi(1, int(ceilf(maxf(absf(rim.y - base.y), absf(rim.x - base.x)))))
	for i in steps + 1:
		var part := float(i) / steps
		var pixel := Vector2i(base.lerp(rim, part).round())
		# 水從下面開始變薄、破洞，邊緣最後才碎掉
		var holes := (fade - 0.3) * 1.7 - part * 0.3 if steps - i >= 2 else (fade - 0.45) * 1.7
		if _speckle(pixel) < holes:
			continue
		var color := MIDDLE.lerp(LIGHT, part * 0.45) if is_front else SHADE.lerp(MIDDLE, part)
		color.a = (0.78 if is_front else 0.6) * (1.0 - fade * 0.45)
		if steps - i < 2:
			color = LIGHT if is_front else MIDDLE
			color.a = 1.0 - fade * 0.4
		pixels[pixel] = color


## 這個角度往上噴的速度。突起和凹下的地方中間平滑地接起來。
static func _crown_speed(crown: Dictionary, angle: float) -> float:
	var tips: Array = crown["tips"]
	var place := fposmod(angle + crown["turn"], TAU) / TAU * tips.size()
	var index := int(place)
	return lerpf(tips[index % tips.size()], tips[(index + 1) % tips.size()], smoothstep(0.0, 1.0, place - index))


## 每個像素固定的亂數，0 到 1。
static func _speckle(pixel: Vector2i) -> float:
	return fposmod(sin(pixel.x * 12.9898 + pixel.y * 78.233) * 43758.5453, 1.0)


## 飛得快的水滴拉長一點，大的右邊和下面有暗邊。
func _draw_drop(drop: Dictionary) -> void:
	var size: int = drop["size"]
	var at := Vector2(drop["at"].round())
	var tall := size + (1 if absf(drop["speed"].y) > 70.0 else 0)
	if size == 1:
		draw_rect(Rect2(at, Vector2(1, tall)), Color(LIGHT, 0.85))
		return
	draw_rect(Rect2(at, Vector2(size, tall)), Color(LIGHT, 0.92))
	draw_rect(Rect2(at + Vector2(size - 1, 1), Vector2(1, tall - 1)), MIDDLE)
	draw_rect(Rect2(at + Vector2(0, tall - 1), Vector2(size, 1)), MIDDLE)


## 扁扁的一小圈，往外擴大，越來越淡。
func _draw_ripple(ripple: Dictionary) -> void:
	var fade: float = ripple["age"] / RIPPLE_SECONDS
	var half := roundf(1.0 + (2.0 + ripple["size"] * 1.5) * fade)
	var at := Vector2(ripple["at"].round())
	var color := Color(LIGHT, 0.75 * (1.0 - fade))
	if half < 3.0:
		draw_rect(Rect2(at.x - half, at.y, half * 2 + 1, 1), color)
		return
	draw_rect(Rect2(at.x - half + 2, at.y - 1, half * 2 - 3, 1), Color(color, color.a * 0.7))
	draw_rect(Rect2(at.x - half, at.y, 2, 1), color)
	draw_rect(Rect2(at.x + half - 1, at.y, 2, 1), color)
	draw_rect(Rect2(at.x - half + 2, at.y + 1, half * 2 - 3, 1), color)
