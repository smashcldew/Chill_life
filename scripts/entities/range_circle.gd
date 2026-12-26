class_name RangeCircle
extends RefCounted
## 磁鐵吸引範圍的圓圈。一格一格畫，才會和其他像素圖一致。

const LINE := Color(0.99, 0.95, 0.84, 0.55)
const FILL := Color(0.99, 0.95, 0.84, 0.10)
const DASHES := 16


## 在 _draw() 裡呼叫。
static func draw(canvas: CanvasItem, center: Vector2, radius: float,
		line: Color = LINE, fill: Color = FILL, dashed := false) -> void:
	var reach := ceili(radius)
	for y in range(-reach, reach + 1):
		if absf(y) > radius:
			continue
		var half := floori(sqrt(radius * radius - y * y))
		if fill.a > 0.0:
			canvas.draw_rect(Rect2(center + Vector2(-half, y), Vector2(half * 2 + 1, 1)), fill)
		for x in range(-half, half + 1):
			var is_edge := absi(x) == half or Vector2(x, absi(y) + 1).length() > radius
			if is_edge and not (dashed and _is_gap(x, y)):
				canvas.draw_rect(Rect2(center + Vector2(x, y), Vector2.ONE), line)


static func _is_gap(x: int, y: int) -> bool:
	return fposmod(Vector2(x, y).angle() / TAU * DASHES, 1.0) >= 0.5
