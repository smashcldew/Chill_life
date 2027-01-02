class_name Hud
extends Node2D
## 畫面上方的等級、經驗條和金幣。

const TEXT_POS := Vector2(8, 8)
const BAR := Rect2(60, 6, 222, 14)
## 右邊留給縮小和關閉的按鈕
const COIN_POS := Vector2(340, 4)
const COIN_TEXT_POS := Vector2(362, 8)
const BAR_EMPTY := Color8(31, 63, 95)
const BAR_FILL := Color8(232, 90, 122)
const BAR_SHINE := Color8(250, 140, 160)
const BAR_TIP := Color8(255, 226, 120)
## 每次增加經驗，經驗條花這麼久慢慢長到定位
const FILL_SECONDS := 0.8

## 畫面上的經驗條滿了，顯示的等級剛變成 level
signal level_shown(level: int)

var state: GameState
## 還在飛的金幣，到了才加進畫面上的數字
var coins_on_way := 0

var _coin: Texture2D = preload("res://assets/sprites/coin.png")
## 等級加上經驗比例，例如 12.8 是 Lv.12 的八成。_shown 是畫面上的，_goal 是要長到的
var _shown := -1.0
var _goal := 0.0
var _speed := 0.0


## holding 為 true 時光球還在飛，經驗條先不長到新的位置。
func update_view(delta: float, holding: bool) -> void:
	if _shown < 0.0:
		_shown = _progress()
		_goal = _shown
	elif not holding:
		receive_xp()
	if _shown < _goal:
		var before := _shown_level()
		_shown = minf(_goal, _shown + _speed * delta)
		if _shown_level() > before:
			level_shown.emit(_shown_level())
	queue_redraw()


## 光球飛到了，經驗條開始往新的位置長。
func receive_xp() -> void:
	var goal := _progress()
	if goal != _goal:
		_goal = goal
		_speed = (_goal - _shown) / FILL_SECONDS


## 金幣圖示的中心，金幣往這裡飛。
func coin_center() -> Vector2:
	return COIN_POS + _coin.get_size() / 2.0


## 經驗條目前最右端的位置，光球往這裡飛。
func bar_tip() -> Vector2:
	var inner := BAR.grow(-2)
	return inner.position + Vector2(inner.size.x * _shown_ratio(), inner.size.y / 2.0)


func _progress() -> float:
	return state.progress.level + state.progress.xp_ratio()


func _shown_level() -> int:
	return clampi(floori(_shown), 1, state.progress.level)


func _shown_ratio() -> float:
	return clampf(_shown - _shown_level(), 0.0, 1.0)


func _draw() -> void:
	PixelText.draw(self, TEXT_POS, "Lv.%d" % _shown_level())
	draw_rect(BAR, PixelText.OUTLINE)
	var inner := BAR.grow(-2)
	draw_rect(inner, BAR_EMPTY)
	var filled := floorf(inner.size.x * _shown_ratio())
	draw_rect(Rect2(inner.position, Vector2(filled, inner.size.y)), BAR_FILL)
	draw_rect(Rect2(inner.position, Vector2(filled, 2)), BAR_SHINE)
	# 正在增加時，最前端是亮的
	if _shown < _goal:
		var tip := minf(4.0, filled)
		draw_rect(Rect2(inner.position + Vector2(filled - tip, 0), Vector2(tip, inner.size.y)), BAR_TIP)
	draw_texture(_coin, COIN_POS)
	PixelText.draw(self, COIN_TEXT_POS, "%06d" % maxi(0, state.coins - coins_on_way))
