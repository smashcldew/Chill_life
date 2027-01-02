class_name MenuPage
extends Control
## 小木屋選單裡一頁的基底。放共用的做法：加文字、按鈕、格子、進度條、圖片和換頁。

const PAGE_SIZE := Vector2(480, 320)

var state: GameState


func _ready() -> void:
	size = PAGE_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


## 建立這一頁的元件，由各分頁實作。
func _build() -> void:
	pass


## 剛打開這一頁時。
func on_shown() -> void:
	pass


## 更新內容，由各分頁實作。只有正在看的分頁會呼叫。
func update_view() -> void:
	pass


## 這一頁裡面還有上一層可以回去時，回去並回傳 true。
func go_back() -> bool:
	return false


static func add_label(parent: Control, rect: Rect2, font_size := 20,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label


static func add_button(parent: Control, rect: Rect2, action: Callable, text := "", font_size := 20) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = true
	button.add_theme_font_size_override("font_size", font_size)
	button.pressed.connect(action)
	parent.add_child(button)
	button.position = rect.position
	button.size = rect.size
	return button


static func add_box(parent: Control, rect: Rect2, color := UiTheme.CREAM_DARK) -> Panel:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box(color))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	return panel


## 圖片會放在 rect 正中間。scale_factor 用整數，像素才會清楚。
static func add_picture(parent: Control, rect: Rect2, scale_factor := 1) -> TextureRect:
	var picture := TextureRect.new()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	picture.position = rect.position
	picture.size = rect.size / scale_factor
	picture.scale = Vector2(scale_factor, scale_factor)
	return picture


## 一排只能選一個的按鈕。
static func select_tab(tabs: Array[Button], index: int) -> void:
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == index)
