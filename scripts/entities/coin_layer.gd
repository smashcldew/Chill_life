class_name CoinLayer
extends Node2D
## 垃圾變成的金幣：往上噴、掉在人物兩旁，再一枚一枚飛到右上角。只是畫面效果，金幣在變出來的當下就算好了。

## 落地花的秒數，以及剛噴出來時往上的速度
const FALL_SECONDS := 0.85
const JUMP_SPEED := 130.0
## 落地後彈一小下
const BOUNCE_SECONDS := 0.2
const BOUNCE_HEIGHT := 5.0
## 第一枚開始飛走的時間，之後每枚間隔這麼久
const LEAVE_SECONDS := 1.3
const LEAVE_GAP := 0.12
const FLY_SECONDS := 0.45
const SPINS_PER_SECOND := 1.6
## 地上的金幣中心高度
const FLOOR_Y := 100.0
## 掉在人物左邊和右邊多遠；右邊是碼頭邊緣，不能太遠
const LEFT := Vector2(20, 52)
const RIGHT := Vector2(16, 24)
const MOST := 12

## 金幣要飛去的位置（圖的中心）
var target := Vector2.ZERO

var _coins: Array[Dictionary] = []
var _texture: Texture2D = preload("res://assets/sprites/coin.png")


## 值很多金幣的垃圾最多噴出 MOST 枚，每一枚代表好幾個金幣，不然要飛很久。
func launch(amount: int, from: Vector2) -> void:
	var shown := mini(amount, MOST)
	for i in shown:
		var side := randf_range(RIGHT.x, RIGHT.y) if i % 2 == 1 else -randf_range(LEFT.x, LEFT.y)
		_coins.append({"from": from, "land_x": from.x + side, "jump": JUMP_SPEED * randf_range(0.7, 1.0),
				"leave": LEAVE_SECONDS + i * LEAVE_GAP, "age": 0.0,
				"worth": amount * (i + 1) / shown - amount * i / shown})


## 還沒飛到右上角的金幣總值，畫面上的數字要先扣掉。
func pending() -> int:
	var sum := 0
	for coin in _coins:
		sum += coin["worth"]
	return sum


func update_view(delta: float) -> void:
	if _coins.is_empty():
		return
	for coin in _coins:
		coin["age"] += delta
	_coins = _coins.filter(func(coin: Dictionary) -> bool: return coin["age"] < coin["leave"] + FLY_SECONDS)
	queue_redraw()


func _draw() -> void:
	var size := _texture.get_size()
	for coin in _coins:
		var age: float = coin["age"]
		var is_resting: bool = age >= FALL_SECONDS + BOUNCE_SECONDS and age < coin["leave"]
		# 轉動：寬度在 1、0.6、0.2 倍之間跳
		var turn := 1.0 if is_resting else snappedf(absf(cos(age * PI * SPINS_PER_SECOND)), 0.4)
		var width := maxf(roundf(size.x * minf(turn + 0.2, 1.0)), 4.0)
		var corner := _center_of(coin) - Vector2(width, size.y) / 2.0
		draw_texture_rect(_texture, Rect2(corner.round(), Vector2(width, size.y)), false)


func _center_of(coin: Dictionary) -> Vector2:
	var age: float = coin["age"]
	var from: Vector2 = coin["from"]
	var landed := Vector2(coin["land_x"], FLOOR_Y)
	if age < FALL_SECONDS:
		var jump: float = coin["jump"]
		var fall := 2.0 * (FLOOR_Y - from.y + jump * FALL_SECONDS) / (FALL_SECONDS * FALL_SECONDS)
		return Vector2(lerpf(from.x, landed.x, age / FALL_SECONDS), from.y - jump * age + fall * age * age / 2.0)
	if age < coin["leave"]:
		var bounce := clampf((age - FALL_SECONDS) / BOUNCE_SECONDS, 0.0, 1.0)
		return landed - Vector2(0, sin(bounce * PI) * BOUNCE_HEIGHT)
	var ratio: float = (age - coin["leave"]) / FLY_SECONDS
	return landed.lerp(target, ratio * ratio)
