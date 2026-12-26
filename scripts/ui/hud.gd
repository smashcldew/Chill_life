class_name Hud
extends Node2D
## 畫面上方的等級和經驗條。金幣在 P3 加入。

const TEXT_POS := Vector2(4, 4)
const BAR := Rect2(30, 3, 111, 7)
const BAR_EMPTY := Color8(31, 63, 95)
const BAR_FILL := Color8(232, 90, 122)
const BAR_SHINE := Color8(250, 140, 160)

var progress: PlayerProgress


func update_view() -> void:
	queue_redraw()


func _draw() -> void:
	PixelText.draw(self, TEXT_POS, "Lv.%d" % progress.level)
	draw_rect(BAR, PixelText.OUTLINE)
	var inner := BAR.grow(-1)
	draw_rect(inner, BAR_EMPTY)
	var filled := floorf(inner.size.x * progress.xp_ratio())
	draw_rect(Rect2(inner.position, Vector2(filled, inner.size.y)), BAR_FILL)
	draw_rect(Rect2(inner.position, Vector2(filled, 1)), BAR_SHINE)
