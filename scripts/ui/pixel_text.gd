class_name PixelText
extends RefCounted
## 3x5 的小字型，每一點放大成 2x2 才看得清楚。只有介面用得到的字。字形和 art/make_art.py 的 FONT 相同，另外加上「+」。NEW 用比較寬的字，在 NewBadge。

## 每一點的邊長
const DOT := 2
const ADVANCE := 4 * DOT
const HEIGHT := 5 * DOT
const OUTLINE := Color8(42, 27, 45)
const CREAM := Color8(252, 242, 214)
const GLYPHS := {
	"0": ["111", "101", "101", "101", "111"],
	"1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"],
	"3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"],
	"5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"],
	"7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"],
	"9": ["111", "101", "111", "001", "111"],
	"L": ["100", "100", "100", "100", "111"],
	"v": ["000", "101", "101", "101", "010"],
	".": ["000", "000", "000", "000", "010"],
	"+": ["000", "010", "111", "010", "000"],
	"-": ["000", "000", "111", "000", "000"],
}


static func width(text: String) -> int:
	return text.length() * ADVANCE - DOT


## 在 _draw() 裡呼叫。top_left 是文字左上角，外框會再往外多一點（DOT）。
static func draw(canvas: CanvasItem, top_left: Vector2, text: String, color: Color = CREAM, has_outline := true) -> void:
	var dots := _dots(top_left, text)
	if has_outline:
		for dot in dots:
			canvas.draw_rect(Rect2(dot, Vector2(DOT, DOT)).grow(DOT), OUTLINE)
	for dot in dots:
		canvas.draw_rect(Rect2(dot, Vector2(DOT, DOT)), color)


static func _dots(top_left: Vector2, text: String) -> Array[Vector2]:
	var dots: Array[Vector2] = []
	for i in text.length():
		var rows: Array = GLYPHS[text[i]]
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "1":
					dots.append(top_left + Vector2(i * ADVANCE + x * DOT, y * DOT))
	return dots
