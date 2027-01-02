class_name LevelUpLayer
extends Node2D
## 升級時鋪滿整個畫面的 LEVEL UP!：光芒散開、大字一個一個跳出來、星星往上飄（2027-01-02 使用者決定）。
## 只是畫面效果，不擋點擊，人物照常釣魚。字放在水面下，不會蓋住人物。

const SECONDS := 2.8
const FADE_IN := 0.25
const FADE_OUT := 0.6
const SCREEN := Vector2(480, 320)
const TEXT := "LEVEL UP!"
## 大字的每一點多大、字的上緣
const DOT := 9
const TEXT_TOP := 148.0
## 每個字晚一點點跳出來，從下面彈上來
const LETTER_GAP := 0.05
const LETTER_SECONDS := 0.3
const LETTER_JUMP := 26.0
## 下面的等級數字，放大幾倍、離大字多遠
const LEVEL_SCALE := 2.0
const LEVEL_GAP := 14.0
const TURN_SPEED := 0.16
const STARS := 26
const GLYPHS := {
	"L": ["1100", "1100", "1100", "1100", "1100", "1111"],
	"E": ["1111", "1100", "1110", "1100", "1100", "1111"],
	"V": ["11011", "11011", "11011", "11011", "01110", "00100"],
	"U": ["11011", "11011", "11011", "11011", "11011", "01110"],
	"P": ["1110", "1101", "1101", "1110", "1100", "1100"],
	"!": ["11", "11", "11", "11", "00", "11"],
	" ": ["00", "00", "00", "00", "00", "00"],
}
const INK := Color8(42, 27, 45)
## 字由上到下的顏色
const LIGHT := Color8(255, 244, 190)
const MIDDLE := Color8(252, 208, 84)
const DARK := Color8(240, 150, 62)
const STAR_COLORS: Array[Color] = [Color8(255, 250, 226), Color8(252, 214, 104), Color8(250, 150, 168)]

var _level := 0
var _age := SECONDS
var _light := ColorRect.new()
var _stars: Array[Dictionary] = []
## 大字先在這裡疊成一張再一起淡掉，外框重疊的地方才不會髒髒的
var _group := CanvasGroup.new()
var _words := Node2D.new()


func _init() -> void:
	var rays := ShaderMaterial.new()
	rays.shader = preload("res://assets/shaders/level_up.gdshader")
	rays.set_shader_parameter("center", Vector2(SCREEN.x / 2.0, TEXT_TOP + DOT * 3.0))
	_light.material = rays
	_light.size = SCREEN
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.show_behind_parent = true
	add_child(_light)
	_group.fit_margin = 20.0
	add_child(_group)
	_words.draw.connect(_draw_words)
	_group.add_child(_words)
	visible = false


## 連升好幾級時只重新播放，顯示最新的等級。
func play(level: int) -> void:
	_level = level
	_age = 0.0
	_stars.clear()
	for i in STARS:
		_stars.append({"at": Vector2(randf_range(8, SCREEN.x - 8), randf_range(60, SCREEN.y + 40)), "speed": randf_range(26, 62),
				"blink": randf() * TAU, "size": randi_range(1, 3), "color": STAR_COLORS[i % STAR_COLORS.size()]})


func update_view(delta: float) -> void:
	_age = minf(_age + delta, SECONDS)
	visible = _age < SECONDS
	if not visible:
		return
	var material_of_light := _light.material as ShaderMaterial
	material_of_light.set_shader_parameter("power", strength(_age))
	_group.self_modulate.a = clampf((SECONDS - _age) / FADE_OUT, 0.0, 1.0)
	material_of_light.set_shader_parameter("turn", _age * TURN_SPEED)
	self_modulate.a = strength(_age)
	queue_redraw()
	_words.queue_redraw()


## 光芒和字現在多明顯：很快出現，最後慢慢淡掉。
static func strength(age: float) -> float:
	return clampf(minf(age / FADE_IN, (SECONDS - age) / FADE_OUT), 0.0, 1.0)


static func text_width() -> int:
	var dots := -1
	for letter in TEXT:
		dots += (GLYPHS[letter][0] as String).length() + 1
	return dots * DOT


func _draw() -> void:
	for star in _stars:
		_draw_star(star)


func _draw_words() -> void:
	var x := roundf((SCREEN.x - text_width()) / 2.0)
	# 先畫全部的外框再上色，旁邊的字才不會被外框蓋到
	for is_outline: bool in [true, false]:
		var left := x
		for i in TEXT.length():
			var rows: Array = GLYPHS[TEXT[i]]
			_draw_letter(rows, Vector2(left, TEXT_TOP), _age - i * LETTER_GAP, is_outline)
			left += ((rows[0] as String).length() + 1) * DOT
	if _age < TEXT.length() * LETTER_GAP + LETTER_SECONDS / 2.0:
		return
	var text := "Lv.%d" % _level
	var at := Vector2((SCREEN.x - PixelText.width(text) * LEVEL_SCALE) / 2.0, TEXT_TOP + DOT * 6 + LEVEL_GAP).round()
	_words.draw_set_transform(at, 0.0, Vector2(LEVEL_SCALE, LEVEL_SCALE))
	PixelText.draw(_words, Vector2.ZERO, text, PixelText.CREAM)
	_words.draw_set_transform(Vector2.ZERO)


func _draw_letter(rows: Array, top_left: Vector2, age: float, is_outline: bool) -> void:
	if age <= 0.0:
		return
	# 衝過頭一點點再落回來
	var step := minf(age / LETTER_SECONDS, 1.0) - 1.0
	var risen := 1.0 + step * step * (2.7 * step + 1.7)
	var from := top_left + Vector2(0, roundf(LETTER_JUMP * (1.0 - risen)))
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] != "1":
				continue
			var dot := Rect2(from + Vector2(x, y) * DOT, Vector2(DOT, DOT))
			if is_outline:
				dot = dot.grow(3)
				dot.size.y += 3
				_words.draw_rect(dot, INK)
			else:
				_words.draw_rect(dot, LIGHT if y < 1 else MIDDLE if y < 4 else DARK)


func _draw_star(star: Dictionary) -> void:
	var at: Vector2 = (star["at"] - Vector2(0, star["speed"] * _age)).round()
	var reach: int = star["size"]
	var color := Color(star["color"], (0.55 + 0.45 * sin(_age * 7.0 + star["blink"])))
	draw_rect(Rect2(at - Vector2(reach, 0), Vector2(reach * 2 + 1, 1)), color)
	draw_rect(Rect2(at - Vector2(0, reach), Vector2(1, reach * 2 + 1)), color)
