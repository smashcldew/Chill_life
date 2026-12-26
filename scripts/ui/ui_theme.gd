class_name UiTheme
extends RefCounted
## 介面面板共用的外觀：奶油色底、深紫外框。中文用 Windows 內建字型。

const INK := Color8(42, 27, 45)
const CREAM := Color8(252, 239, 199)
const CREAM_DARK := Color8(233, 214, 166)
const PINK := Color8(232, 90, 122)
const PINK_LIGHT := Color8(250, 140, 160)
const GRAY := Color8(176, 170, 160)
const GRAY_TEXT := Color8(110, 100, 104)
const FONT_SIZE := 16


static func create() -> Theme:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Microsoft JhengHei", "Microsoft JhengHei UI", "Microsoft YaHei", "Noto Sans CJK TC"])
	font.font_weight = 700
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = FONT_SIZE
	theme.set_color("font_color", "Label", INK)
	theme.set_constant("line_spacing", "Label", 0)
	theme.set_stylebox("panel", "Panel", box(CREAM))
	theme.set_stylebox("normal", "Button", box(PINK))
	theme.set_stylebox("hover", "Button", box(PINK_LIGHT))
	theme.set_stylebox("pressed", "Button", box(CREAM_DARK))
	theme.set_stylebox("disabled", "Button", box(GRAY))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(state, "Button", CREAM)
	for state: String in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, "Button", INK)
	theme.set_color("font_disabled_color", "Button", GRAY_TEXT)
	return theme


static func box(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = INK
	style.set_border_width_all(2)
	style.anti_aliasing = false
	return style
