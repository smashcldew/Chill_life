class_name ProgressStrip
extends Control
## 選單裡的進度條。

var ratio := 0.0:
	set(value):
		ratio = clampf(value, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.INK)
	var inner := Rect2(Vector2(2, 2), size - Vector2(4, 4))
	draw_rect(inner, UiTheme.CREAM)
	draw_rect(Rect2(inner.position, Vector2(floorf(inner.size.x * ratio), inner.size.y)), UiTheme.PINK)


static func add_to(parent: Control, rect: Rect2) -> ProgressStrip:
	var bar := ProgressStrip.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bar)
	bar.position = rect.position
	bar.size = rect.size
	return bar
