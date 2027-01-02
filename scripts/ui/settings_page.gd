class_name SettingsPage
extends MenuPage
## 設定：置頂、視窗大小、存檔和離開。改了馬上生效。「管理存檔」會換成存檔清單。

signal save_requested
signal minimize_requested
signal quit_requested

const SCALE_NAMES: Array[String] = ["小", "中", "大"]
const MESSAGE_SECONDS := 2.0

var window_control: WindowControl
var saves_panel := SavesPanel.new()

var _main := Control.new()
var _slot_label: Label
var _top_buttons: Array[Button] = []
var _scale_buttons: Array[Button] = []
var _save_button: Button
var _message_until := 0


func _build() -> void:
	_main.size = PAGE_SIZE
	_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_main)
	saves_panel.state = state
	saves_panel.window_control = window_control
	add_child(saves_panel)
	var titles: Array[String] = ["視窗置頂", "視窗大小", ""]
	for i in titles.size():
		var box := add_box(_main, Rect2(12, 50 + i * 56, 456, 52))
		_slot_label = add_label(box, Rect2(16, 10, 160, 32), 22)
		_slot_label.text = titles[i]
	for i in 2:
		var button := add_button(_main, Rect2(300 + i * 80, 60, 76, 32), _set_on_top.bind(i == 0), ["開", "關"][i])
		button.toggle_mode = true
		_top_buttons.append(button)
	for i in SCALE_NAMES.size():
		var button := add_button(_main, Rect2(280 + i * 60, 116, 56, 32), _set_scale.bind(i + 1), SCALE_NAMES[i])
		button.toggle_mode = true
		_scale_buttons.append(button)
	add_button(_main, Rect2(332, 172, 124, 32), _show_saves, "管理存檔")
	var hint := add_label(_main, Rect2(12, 214, 456, 28), 18, HORIZONTAL_ALIGNMENT_CENTER)
	hint.text = "每 30 秒自動存檔，離開時也會存"
	hint.add_theme_color_override("font_color", UiTheme.GRAY_TEXT)
	_save_button = add_button(_main, Rect2(12, 244, 148, 48), save_requested.emit, "立即存檔", 22)
	add_button(_main, Rect2(166, 244, 148, 48), minimize_requested.emit, "縮小視窗", 22)
	add_button(_main, Rect2(320, 244, 148, 48), quit_requested.emit, "離開遊戲", 22)


## 回到設定的第一層。
func show_main() -> void:
	saves_panel.hide()
	_main.show()


func go_back() -> bool:
	var was_in_saves := saves_panel.visible
	show_main()
	return was_in_saves


func _show_saves() -> void:
	_main.hide()
	saves_panel.open()


func update_view() -> void:
	saves_panel.update_view()
	_slot_label.text = "存檔 %d" % window_control.settings.save_slot
	select_tab(_top_buttons, 0 if window_control.settings.always_on_top else 1)
	select_tab(_scale_buttons, window_control.window_scale() - 1)
	if Time.get_ticks_msec() >= _message_until:
		_save_button.text = "立即存檔"


func show_save_result(message: String) -> void:
	_save_button.text = message
	_message_until = Time.get_ticks_msec() + int(MESSAGE_SECONDS * 1000)


func _set_on_top(enabled: bool) -> void:
	window_control.set_always_on_top(enabled)
	update_view()


func _set_scale(factor: int) -> void:
	window_control.set_window_scale(factor)
	update_view()
