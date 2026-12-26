class_name WindowControl
extends Node
## 管理視窗：置頂、大小、位置，以及在背景時降低畫面更新次數。

const FOCUSED_FPS := 60
const BACKGROUND_FPS := 30
const MINIMIZED_FPS := 10

var settings := GameSettings.new()
## 截圖模式不記位置，也不套用上次的位置
var restore_position := true


func _ready() -> void:
	var window := get_window()
	window.min_size = GameSettings.BASE_SIZE
	if window.size != settings.window_size:
		window.size = settings.window_size
	if restore_position and settings.has_position \
			and GameSettings.is_reachable(settings.window_position, settings.window_size, _screens()):
		window.position = settings.window_position
	# 等視窗真的出現，不然設定可能沒有作用
	await get_tree().process_frame
	await get_tree().process_frame
	set_always_on_top(settings.always_on_top)
	if restore_position and settings.size_changed:
		_move_inside_screen()


func _process(_delta: float) -> void:
	var window := get_window()
	if window.mode == Window.MODE_MINIMIZED:
		Engine.max_fps = MINIMIZED_FPS
		return
	Engine.max_fps = FOCUSED_FPS if window.has_focus() else BACKGROUND_FPS
	# 縮到最小時 Windows 回報的位置是假的，所以只在一般狀態下記錄
	if window.mode == Window.MODE_WINDOWED:
		settings.window_position = window.position
		settings.window_size = window.size
		settings.has_position = true


## 啟動時置頂有時不會真的生效（Godot 仍回報為開啟），而且直接再設一次置頂也沒有作用，
## 必須先取消再重新設定。過程中暫時設為不可取得焦點，避免搶走使用者的焦點。
func set_always_on_top(enabled: bool) -> void:
	settings.always_on_top = enabled
	var window := get_window()
	window.unfocusable = true
	window.always_on_top = false
	window.always_on_top = enabled
	window.unfocusable = false


func set_window_scale(factor: int) -> void:
	var window := get_window()
	if window.mode != Window.MODE_WINDOWED:
		window.mode = Window.MODE_WINDOWED
	window.size = GameSettings.BASE_SIZE * factor
	# 等大小真的改好，再確認視窗沒有超出螢幕
	await get_tree().process_frame
	await get_tree().process_frame
	_move_inside_screen()


func _move_inside_screen() -> void:
	var window := get_window()
	var outer := Rect2i(window.get_position_with_decorations(), window.get_size_with_decorations())
	var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
	window.position += GameSettings.move_inside(outer, screen) - outer.position


## 目前是幾倍大小；使用者自己拉過視窗、不是整數倍時回傳 0。
func window_scale() -> int:
	var size := get_window().size
	var factor := size.x / GameSettings.BASE_SIZE.x
	return factor if size == GameSettings.BASE_SIZE * factor else 0


func _screens() -> Array[Rect2i]:
	var screens: Array[Rect2i] = []
	for i in DisplayServer.get_screen_count():
		screens.append(DisplayServer.screen_get_usable_rect(i))
	return screens
