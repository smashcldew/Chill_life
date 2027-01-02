class_name WindowButtons
extends Control
## 視窗沒有邊框，所以右上角自己放縮小和關閉。滑鼠移進視窗才出現。

signal minimize_requested
signal close_requested

const BUTTON_SIZE := Vector2(20, 20)
const MINIMIZE_POS := Vector2(434, 3)
const CLOSE_POS := Vector2(457, 3)


func _ready() -> void:
	size = MenuPage.PAGE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.create()
	visible = false
	var minimize := MenuPage.add_button(self, Rect2(MINIMIZE_POS, BUTTON_SIZE), minimize_requested.emit)
	minimize.draw.connect(func() -> void: minimize.draw_rect(Rect2(5, 12, 10, 2), UiTheme.CREAM))
	var close := MenuPage.add_button(self, Rect2(CLOSE_POS, BUTTON_SIZE), close_requested.emit)
	close.draw.connect(_draw_cross.bind(close))


func _draw_cross(button: Button) -> void:
	for i in 5:
		button.draw_rect(Rect2(5 + i * 2, 5 + i * 2, 2, 2), UiTheme.CREAM)
		button.draw_rect(Rect2(13 - i * 2, 5 + i * 2, 2, 2), UiTheme.CREAM)
