class_name LoungeChair
extends Sprite2D
## 岸上休息處的躺椅，解鎖自動釣魚後才出現。圖由 art/make_chair.py 產生。

const POS := Vector2(123, 84)
const PICTURE: Texture2D = preload("res://assets/sprites/lounge_chair.png")
## 水面倒影用的，線條比較粗，壓扁後才看得清楚
const MIRROR_POS := Vector2(122, 85)
const MIRROR: Texture2D = preload("res://assets/sprites/lounge_chair_mirror.png")


func _init(is_mirror := false) -> void:
	texture = MIRROR if is_mirror else PICTURE
	centered = false
	position = MIRROR_POS if is_mirror else POS
