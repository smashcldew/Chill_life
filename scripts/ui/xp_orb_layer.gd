class_name XpOrbLayer
extends Node2D
## 抓到魚時變成的光球，拖著光點飛到經驗條。只是畫面效果，經驗值在抓到的當下就算好了。

## 有光球飛到了，經驗條這時才開始變長
signal arrived

const FLY_SECONDS := 0.75
## 路線往旁邊彎出去多少
const CURVE := Vector2(-50, 20)
const TRAIL := 6
const TRAIL_GAP := 0.05
const CORE := Color8(255, 252, 236)
const GLOW := Color8(255, 226, 120)

## 光球要飛去的位置
var target := Vector2.ZERO

var _orbs: Array[Dictionary] = []


## delay 是等幾秒才出現，給撈網用：魚先進網子再變成光球。
func launch(from: Vector2, delay := 0.0) -> void:
	_orbs.append({"from": from, "age": -delay})


func is_flying() -> bool:
	return not _orbs.is_empty()


func update_view(delta: float) -> void:
	if _orbs.is_empty():
		return
	for orb in _orbs:
		orb["age"] += delta
	var before := _orbs.size()
	_orbs = _orbs.filter(func(orb: Dictionary) -> bool: return orb["age"] < FLY_SECONDS)
	if _orbs.size() < before:
		arrived.emit()
	queue_redraw()


func _draw() -> void:
	for orb in _orbs:
		var age: float = orb["age"]
		if age < 0.0:
			continue
		# 先畫尾巴，光球才會在最上面
		for i in range(TRAIL, 0, -1):
			var past := age - i * TRAIL_GAP
			if past > 0.0:
				var side := 5 - i / 2 * 2
				_draw_square(_point(orb["from"], past), maxi(1, side), Color(GLOW, 0.7 - i * 0.09))
		var at := _point(orb["from"], age)
		# 剛變成光球時先亮一下
		var grow := 3.0 * maxf(0.0, 1.0 - age / 0.15)
		_draw_ball(at, 9.0 + grow, Color(GLOW, 0.22))
		_draw_ball(at, 6.0 + grow, Color(GLOW, 0.55))
		_draw_ball(at, 3.5 + grow, CORE)


## 越飛越快的弧線。
func _point(from: Vector2, age: float) -> Vector2:
	var t := pow(clampf(age / FLY_SECONDS, 0.0, 1.0), 1.7)
	var middle := (from + target) / 2.0 + CURVE
	return from.lerp(middle, t).lerp(middle.lerp(target, t), t)


## 一排一排畫的圓，邊緣才會是像素。
func _draw_ball(center: Vector2, radius: float, color: Color) -> void:
	var at := center.round()
	var reach := floori(radius)
	for y in range(-reach, reach + 1):
		var half := floori(sqrt(radius * radius - y * y))
		draw_rect(Rect2(at + Vector2(-half, y), Vector2(half * 2 + 1, 1)), color)


func _draw_square(center: Vector2, side: int, color: Color) -> void:
	draw_rect(Rect2((center - Vector2(side, side) / 2.0).round(), Vector2(side, side)), color)
