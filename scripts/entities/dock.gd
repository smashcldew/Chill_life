class_name Dock
extends Sprite2D
## 斜斜伸到水面的棧道。圖由 art/make_dock.py 產生，畫完會印出 POS。
## 湖的木樁長青苔，海邊的長藤壺，下雪的場景木板上有積雪。用哪一張寫在 data/scenes.json 的 dock。

const POS := Vector2(191, 107)
## 棧道在水面的倒影，大小和 WaterSurface 一樣
const MIRROR: Texture2D = preload("res://assets/sprites/dock_mirror.png")


func _init() -> void:
	centered = false
	position = POS
	show_picture("dock")


func show_picture(file: String) -> void:
	texture = load("res://assets/sprites/%s.png" % file)
