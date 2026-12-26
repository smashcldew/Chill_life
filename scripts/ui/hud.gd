class_name Hud
extends Node2D
## 畫面上方的等級、經驗條和金幣。

const TEXT_POS := Vector2(4, 4)
const BAR := Rect2(30, 3, 111, 7)
const COIN_POS := Vector2(192, 2)
const COIN_TEXT_POS := Vector2(203, 4)
const BAR_EMPTY := Color8(31, 63, 95)
const BAR_FILL := Color8(232, 90, 122)
const BAR_SHINE := Color8(250, 140, 160)

var state: GameState

var _coin: Texture2D = preload("res://assets/sprites/coin.png")


func update_view() -> void:
	queue_redraw()


func _draw() -> void:
	PixelText.draw(self, TEXT_POS, "Lv.%d" % state.progress.level)
	draw_rect(BAR, PixelText.OUTLINE)
	var inner := BAR.grow(-1)
	draw_rect(inner, BAR_EMPTY)
	var filled := floorf(inner.size.x * state.progress.xp_ratio())
	draw_rect(Rect2(inner.position, Vector2(filled, inner.size.y)), BAR_FILL)
	draw_rect(Rect2(inner.position, Vector2(filled, 1)), BAR_SHINE)
	draw_texture(_coin, COIN_POS)
	PixelText.draw(self, COIN_TEXT_POS, "%06d" % state.coins)
