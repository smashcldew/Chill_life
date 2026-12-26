class_name Pager
extends Control
## 換頁按鈕：< 1/3 >。只有一頁時不顯示。

const WIDTH := 152.0

var page := 0
var page_count := 1

var _label: Label
var _previous: Button
var _next: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_previous = MenuPage.add_button(self, Rect2(0, 0, 36, 32), _turn.bind(-1), "<")
	_label = MenuPage.add_label(self, Rect2(40, 0, 72, 32), 20, HORIZONTAL_ALIGNMENT_CENTER)
	_next = MenuPage.add_button(self, Rect2(116, 0, 36, 32), _turn.bind(1), ">")


func update_view(new_page_count: int) -> void:
	page_count = maxi(1, new_page_count)
	page = clampi(page, 0, page_count - 1)
	visible = page_count > 1
	_label.text = "%d/%d" % [page + 1, page_count]
	_previous.disabled = page == 0
	_next.disabled = page == page_count - 1


func _turn(step: int) -> void:
	page = clampi(page + step, 0, page_count - 1)
