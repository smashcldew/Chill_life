class_name FloatTextLayer
extends Node2D
## 往上飄然後消失的小字，例如 +6、升級時的 Lv.2。

const RISE_PIXELS := 24.0
const SCREEN := Vector2(480, 320)
## 文字外框的寬度，靠邊時才不會被切掉
const MARGIN := Vector2(2, 2)

var _items: Array[Dictionary] = []


## center 是文字一開始的中心位置。
func show_text(text: String, center: Vector2, color: Color = PixelText.CREAM, seconds: float = 1.0) -> void:
	var size := Vector2(PixelText.width(text), PixelText.HEIGHT)
	var top_left := (center - size / 2.0).clamp(MARGIN, SCREEN - size - MARGIN)
	_items.append({"text": text, "position": top_left, "color": color, "age": 0.0, "seconds": seconds})


func update_view(delta: float) -> void:
	if _items.is_empty():
		return
	for item in _items:
		item["age"] += delta
	_items = _items.filter(func(item: Dictionary) -> bool: return item["age"] < item["seconds"])
	queue_redraw()


func _draw() -> void:
	for item in _items:
		var rise := roundf(RISE_PIXELS * item["age"] / item["seconds"])
		PixelText.draw(self, item["position"].round() - Vector2(0, rise), item["text"], item["color"])
