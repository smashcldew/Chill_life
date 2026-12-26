class_name JunkLayer
extends Node2D
## 畫出水裡和正在拉上岸的垃圾，以及磁鐵的吸引範圍圓圈。

const RANGE_LINE := Color(0.99, 0.95, 0.84, 0.55)
const RANGE_FILL := Color(0.99, 0.95, 0.84, 0.10)

var field: JunkField
var magnet_center := Vector2.ZERO
var show_range := false

var _textures := {}


func update_view() -> void:
	queue_redraw()


func _draw() -> void:
	if show_range:
		_draw_range()
	for junk in field.junks:
		var texture := _texture_of(junk)
		draw_texture(texture, (field.position_of(junk) - texture.get_size() / 2.0).round())


## 一格一格畫，才會和其他像素圖一致。
func _draw_range() -> void:
	var radius := field.magnet_range
	var reach := ceili(radius)
	for y in range(-reach, reach + 1):
		if absf(y) > radius:
			continue
		var half := floori(sqrt(radius * radius - y * y))
		draw_rect(Rect2(magnet_center + Vector2(-half, y), Vector2(half * 2 + 1, 1)), RANGE_FILL)
		for x in range(-half, half + 1):
			var is_edge := absi(x) == half or Vector2(x, absi(y) + 1).length() > radius
			if is_edge:
				draw_rect(Rect2(magnet_center + Vector2(x, y), Vector2.ONE), RANGE_LINE)


func _texture_of(junk: Junk) -> Texture2D:
	var file_name: String = junk.kind["sprite"]
	if not _textures.has(file_name):
		_textures[file_name] = load("res://assets/sprites".path_join(file_name))
	return _textures[file_name]
