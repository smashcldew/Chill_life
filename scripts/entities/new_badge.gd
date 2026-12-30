class_name NewBadge
extends Node2D
## 小木屋上的 NEW 標記：圖鑑有新解鎖時出現，上下輕輕跳動。

const BOUNCE_SECONDS := 1.0
const PADDING := Vector2(6, 3)
const DOT := PixelText.DOT
## N 和 W 有斜線，3 點寬會擠成一團，所以自己畫 5 點寬的字，字和字之間空 2 點
const ROWS: Array[String] = [
	"10001..1111..10001",
	"11001..1.....10001",
	"10101..111...10101",
	"10011..1.....11011",
	"10001..1111..10001",
]
const TEXT_SIZE := Vector2(18, 5) * DOT

var _time := 0.0
var _origin := Vector2.ZERO


## center_top 是標記上緣的中間點。
func place(center_top: Vector2) -> void:
	_origin = center_top - Vector2(TEXT_SIZE.x / 2.0, 0)


func update_view(delta: float, is_shown: bool) -> void:
	visible = is_shown
	_time = fposmod(_time + delta, BOUNCE_SECONDS)
	position = _origin + Vector2(0, -2 if _time < BOUNCE_SECONDS / 2.0 else 0)
	queue_redraw()


func _draw() -> void:
	var box := Rect2(-PADDING, TEXT_SIZE + PADDING * 2.0)
	draw_rect(box, PixelText.OUTLINE)
	draw_rect(box.grow(-2), UiTheme.PINK)
	for y in ROWS.size():
		for x in ROWS[y].length():
			if ROWS[y][x] == "1":
				draw_rect(Rect2(x * DOT, y * DOT, DOT, DOT), PixelText.CREAM)
