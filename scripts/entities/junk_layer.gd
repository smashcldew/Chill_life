class_name JunkLayer
extends Node2D
## 畫出水裡和正在拉上岸的垃圾，以及磁鐵的吸引範圍圓圈。

var field: JunkField
var magnet_center := Vector2.ZERO
var show_range := false

var _textures := {}


func update_view() -> void:
	queue_redraw()


func _draw() -> void:
	if show_range:
		RangeCircle.draw(self, magnet_center, field.magnet_range)
	for junk in field.junks:
		var texture := _texture_of(junk.kind)
		draw_texture(texture, (field.position_of(junk) - texture.get_size() / 2.0).round())


func _texture_of(kind: Dictionary) -> Texture2D:
	var file_name: String = kind["sprite"]
	if not _textures.has(file_name):
		_textures[file_name] = load("res://assets/sprites".path_join(file_name))
	return _textures[file_name]
