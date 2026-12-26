class_name Toast
extends PanelContainer
## 水底短暫出現的提示，例如「餵食器解鎖了」。放在水底才不會擋到人物、魚和小木屋的 NEW。

const SHOW_SECONDS := 4.0
const TOP := 286.0
const FONT_SIZE := 20
const SCREEN_WIDTH := 480.0

var _label := Label.new()
var _queue: Array[String] = []
var _left := 0.0


func _ready() -> void:
	theme = UiTheme.create()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	var style := UiTheme.box(UiTheme.CREAM)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	visible = false


func show_text(text: String) -> void:
	_queue.append(text)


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
