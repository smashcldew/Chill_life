class_name SceneryBox
extends Control
## 選單裡的一小塊場景，會跟著動。用整數倍放大，像素才會清楚。

## 從場景的哪個位置開始看
var from := Vector2.ZERO
var zoom := 1

var _backdrop := Backdrop.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.scale = Vector2(zoom, zoom)
	_backdrop.position = -from * zoom
	add_child(_backdrop)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_backdrop.update_view(Time.get_ticks_msec() / 1000.0)


func show_scene(scene_id: String) -> void:
	_backdrop.show_scene(scene_id)


static func add_to(parent: Control, rect: Rect2, view_from: Vector2, view_zoom := 1) -> SceneryBox:
	var box := SceneryBox.new()
	box.from = view_from
	box.zoom = view_zoom
	parent.add_child(box)
	box.position = rect.position
	box.size = rect.size
	return box
