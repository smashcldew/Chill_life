class_name Dock
extends Sprite2D
## 斜斜伸到水面的棧道。圖由 art/make_dock.py 產生，畫完會印出 POS。

const POS := Vector2(191, 108)
const PICTURE: Texture2D = preload("res://assets/sprites/dock.png")
## 棧道在水面的倒影，大小和 WaterSurface 一樣
const MIRROR: Texture2D = preload("res://assets/sprites/dock_mirror.png")


func _init() -> void:
	texture = PICTURE
	centered = false
	position = POS
