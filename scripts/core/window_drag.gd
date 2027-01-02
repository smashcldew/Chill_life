class_name WindowDrag
extends RefCounted
## 按住畫面拖曳視窗的判斷。滑鼠移動超過一點點才算拖曳，不然就是一般的點擊。位置都是螢幕座標。

const START_DISTANCE := 6.0

var is_pressed := false
var is_dragging := false

var _mouse_from := Vector2i.ZERO
var _window_from := Vector2i.ZERO


func press(mouse: Vector2i, window: Vector2i) -> void:
	is_pressed = true
	is_dragging = false
	_mouse_from = mouse
	_window_from = window


## 回傳 true 代表從這一刻開始算拖曳。
func move(mouse: Vector2i) -> bool:
	if not is_pressed or is_dragging or Vector2(mouse - _mouse_from).length() < START_DISTANCE:
		return false
	is_dragging = true
	return true


## 視窗現在應該在哪裡。
func window_position(mouse: Vector2i) -> Vector2i:
	return _window_from + mouse - _mouse_from


func release() -> void:
	is_pressed = false
	is_dragging = false
