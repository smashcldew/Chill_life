class_name NewBadge
extends Node2D
## 小木屋上的 NEW 標記：圖鑑有新解鎖時出現，上下輕輕跳動。

const BOUNCE_SECONDS := 1.0
const PADDING := Vector2(3, 2)

var _time := 0.0
var _origin := Vector2.ZERO


## center_top 是標記上緣的中間點。
func place(center_top: Vector2) -> void:
	_origin = center_top - Vector2(floorf(PixelText.width("NEW") / 2.0), 0)


func update_view(delta: float, is_shown: bool) -> void:
	visible = is_shown
	_time = fposmod(_time + delta, BOUNCE_SECONDS)
	position = _origin + Vector2(0, -1 if _time < BOUNCE_SECONDS / 2.0 else 0)
	queue_redraw()


func _draw() -> void:
	var box := Rect2(-PADDING, Vector2(PixelText.width("NEW"), PixelText.HEIGHT) + PADDING * 2.0)
	draw_rect(box, PixelText.OUTLINE)
	draw_rect(box.grow(-1), UiTheme.PINK)
	PixelText.draw_plain(self, Vector2.ZERO, "NEW")
