class_name Toast
extends PanelContainer
## 水底短暫出現的提示，例如「餵食器解鎖了」。放在水底才不會擋到人物、魚和小木屋的 NEW。
## 只有白字，沒有底色，才不會佔畫面（2027-01-02 使用者決定）。

const SHOW_SECONDS := 4.0
const TOP := 290.0
const FONT_SIZE := 18
const OUTLINE := 5
const SCREEN_WIDTH := 480.0

var _label := Label.new()
var _queue: Array[String] = []
var _left := 0.0


func _ready() -> void:
	theme = UiTheme.create()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	# 白字加深色描邊，淺色的冰湖和深色的深海都看得清楚
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", UiTheme.INK)
	_label.add_theme_constant_override("outline_size", OUTLINE)
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	visible = false


func show_text(text: String) -> void:
	_queue.append(text)


## 連續點很多次時，同一句話不會排隊一直跳出來。
func show_once(text: String) -> void:
	if text not in _queue and not (visible and _label.text == text):
		show_text(text)


## 選單打開時先不顯示，免得蓋住按鈕；關掉選單後再接著顯示。
func update_view(delta: float, menu_open: bool) -> void:
	if menu_open:
		visible = false
		return
	_left -= delta
	if _left > 0.0:
		visible = true
		return
	visible = not _queue.is_empty()
	if visible:
		_label.text = _queue.pop_front()
		_left = SHOW_SECONDS
		size = get_combined_minimum_size()
		position = Vector2(roundf((SCREEN_WIDTH - size.x) / 2.0), TOP)
