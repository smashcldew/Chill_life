class_name LoungeChair
extends Sprite2D
## 岸上休息處的躺椅，解鎖自動釣魚後才出現。圖由 art/make_chair.py 產生。

const POS := Vector2(112, 66)
const PICTURE: Texture2D = preload("res://assets/sprites/lounge_chair.png")


func _init() -> void:
	texture = PICTURE
	centered = false
	position = POS
