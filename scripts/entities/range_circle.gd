class_name RangeCircle
extends RefCounted
## 磁鐵吸引範圍的圓圈。一格一格畫，才會和其他像素圖一致。

const LINE := Color(0.99, 0.95, 0.84, 0.55)
const FILL := Color(0.99, 0.95, 0.84, 0.10)
const DASHES := 16


## 在 _draw() 裡呼叫。
static func draw(canvas: CanvasItem, center: Vector2, radius: float,
		line: Color = LINE, fill: Color = FILL, dashed := false) -> void:
	var reach := floori(radius)
	for y in range(-reach, reach + 1):
		var half := _half_width(radius, y)
		if fill.a > 0.0:
			canvas.draw_rect(Rect2(center + Vector2(-half, y), Vector2(half * 2 + 1, 1)), fill)
		# 比外側那一排多出來的部分就是邊線
		var start := mini(half, _half_width(radius, absi(y) + 1) + 1)
		for x in range(start, half + 1):
			for side: int in ([-x, x] if x > 0 else [0]):
				if not (dashed and _is_gap(side, y)):
					canvas.draw_rect(Rect2(center + Vector2(side, y), Vector2.ONE), line)


## 圓在這一排往左右各延伸幾格；這一排在圓外時是 -1。
static func _half_width(radius: float, y: int) -> int:
	return floori(sqrt(radius * radius - y * y)) if absi(y) <= radius else -1


static func _is_gap(x: int, y: int) -> bool:
	return fposmod(Vector2(x, y).angle() / TAU * DASHES, 1.0) >= 0.5
