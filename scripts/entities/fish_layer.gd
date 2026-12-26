class_name FishLayer
extends Node2D
## 畫出水裡所有的魚，並判斷點到哪一條。

## 魚很小，點擊範圍比圖片大一點
const CLICK_MARGIN := 3.0

var pond: FishPond

var _textures := {}


func update_view() -> void:
	queue_redraw()


## 回傳點到的魚；重疊時選中心離滑鼠最近的，沒點到回傳 null。
func fish_at(point: Vector2) -> Fish:
	var nearest: Fish = null
	var nearest_distance := INF
	for fish in pond.fishes:
		var rect := _rect_of(fish)
		var distance := rect.get_center().distance_to(point)
		if rect.grow(CLICK_MARGIN).has_point(point) and distance < nearest_distance:
			nearest = fish
			nearest_distance = distance
	return nearest


func center_of(fish: Fish) -> Vector2:
	return _rect_of(fish).get_center()


func _rect_of(fish: Fish) -> Rect2:
	return Rect2(pond.position_of(fish).round(), _texture_of(fish).get_size())


func _texture_of(fish: Fish) -> Texture2D:
	var file_name: String = fish.kind["sprite"]
	if not _textures.has(file_name):
		_textures[file_name] = load("res://assets/sprites".path_join(file_name))
	return _textures[file_name]


func _draw() -> void:
	for fish in pond.fishes:
		var rect := _rect_of(fish)
		# 圖片畫的是面向左；寬度為負值時 Godot 會水平翻轉
		if fish.direction > 0:
			rect.size.x = -rect.size.x
		draw_texture_rect(_texture_of(fish), rect, false)
