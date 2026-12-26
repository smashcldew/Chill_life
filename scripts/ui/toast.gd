class_name Toast
extends PanelContainer
## 畫面上方短暫出現的提示，例如「餵食器解鎖了」。

const SHOW_SECONDS := 4.0
const TOP := 13.0
const SCREEN_WIDTH := 240.0

var _label := Label.new()
var _queue: Array[String] = []
var _left := 0.0


func _ready() -> void:
	theme = UiTheme.create()
	var style := UiTheme.box(UiTheme.CREAM)
	style.content_margin_left = 5
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	add_theme_stylebox_override("panel", style)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	visible = false


func show_text(text: String) -> void:
	_queue.append(text)


func update_view(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	visible = not _queue.is_empty()
	if visible:
		_label.text = _queue.pop_front()
		_left = SHOW_SECONDS
		size = get_combined_minimum_size()
		position = Vector2(roundf((SCREEN_WIDTH - size.x) / 2.0), TOP)
