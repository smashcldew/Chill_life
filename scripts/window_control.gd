class_name WindowControl
extends Node
## 管理視窗：置頂、大小、位置、按住畫面拖曳，以及在背景時降低畫面更新次數。

const FOCUSED_FPS := 60
const BACKGROUND_FPS := 30
const MINIMIZED_FPS := 10

var settings := GameSettings.new()
## 截圖模式不記位置，也不套用上次的位置
var restore_position := true
## 滑鼠在螢幕上的位置。測試時可以換成假的
var mouse_position: Callable = DisplayServer.mouse_get_position

## 畫面一個點等於螢幕幾個像素。Mac 的 Retina 螢幕是 2，不乘上去視窗會只有一半大；Windows 一律是 1
var pixel_ratio := 1

var _is_mac := OS.get_name() == "macOS"
var _mac_minimize := MacMinimize.new()
## 縮小前的位置和大小，打開後要放回去
var _rect_before_minimize := Rect2i()
var _drag := WindowDrag.new()
var _is_cancelling := false


func _ready() -> void:
	var window := get_window()
	if _is_mac:
		pixel_ratio = maxi(1, roundi(DisplayServer.screen_get_max_scale()))
	var start_size := settings.window_size * pixel_ratio
	window.min_size = GameSettings.BASE_SIZE * pixel_ratio
	if window.size != start_size:
		window.size = start_size
	if restore_position and settings.has_position \
			and GameSettings.is_reachable(settings.window_position, start_size, _screens()):
		window.position = settings.window_position
	# 等視窗真的出現，不然設定可能沒有作用
	await get_tree().process_frame
	await get_tree().process_frame
	set_always_on_top(settings.always_on_top)
	if restore_position and settings.size_changed:
		_move_inside_screen()


func _process(delta: float) -> void:
	var window := get_window()
	if _mac_minimize.is_active:
		if _mac_minimize.update(window.mode == Window.MODE_MINIMIZED, delta):
			_remove_mac_border()
		else:
			Engine.max_fps = MINIMIZED_FPS if window.mode == Window.MODE_MINIMIZED else FOCUSED_FPS
			return
	if window.mode == Window.MODE_MINIMIZED:
		Engine.max_fps = MINIMIZED_FPS
		return
	Engine.max_fps = FOCUSED_FPS if window.has_focus() else BACKGROUND_FPS
	# 縮到最小時 Windows 回報的位置是假的，所以只在一般狀態下記錄
	if window.mode == Window.MODE_WINDOWED:
		settings.window_position = window.position
		settings.window_size = window.size / pixel_ratio
		settings.has_position = true


## 按住畫面任何地方都能拖動視窗。沒有移動就放開，才是一般的點擊。
func _input(event: InputEvent) -> void:
	if _is_cancelling:
		return
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			if get_window().mode == Window.MODE_WINDOWED:
				_drag.press(mouse_position.call(), get_window().position)
			return
		if _drag.is_dragging:
			get_viewport().set_input_as_handled()
		_drag.release()
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _drag.is_pressed:
		return
	# 放開滑鼠的訊息有可能沒收到，例如拖到一半切換視窗
	if not motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag.release()
		return
	var mouse: Vector2i = mouse_position.call()
	if _drag.move(mouse):
		_cancel_click()
	if _drag.is_dragging:
		get_window().position = _drag.window_position(mouse)
		get_viewport().set_input_as_handled()


func is_dragging() -> bool:
	return _drag.is_dragging


## 開始拖曳時，讓剛才按下的按鈕以為滑鼠已經移到外面才放開，就不會被按到。
func _cancel_click() -> void:
	_is_cancelling = true
	var outside := Vector2(-1000, -1000)
	var move := InputEventMouseMotion.new()
	move.position = outside
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(move, true)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.position = outside
	get_viewport().push_input(release, true)
	_is_cancelling = false


## Mac 不准沒有邊框的視窗縮小（只會發出提示音），所以先把邊框加回來再縮小，打開後再拿掉。
func minimize() -> void:
	var window := get_window()
	if _is_mac and not _mac_minimize.is_active:
		_rect_before_minimize = Rect2i(window.position, window.size)
		_mac_minimize.start()
		window.borderless = false
	window.mode = Window.MODE_MINIMIZED


func _remove_mac_border() -> void:
	var window := get_window()
	window.borderless = true
	window.size = _rect_before_minimize.size
	window.position = _rect_before_minimize.position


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
	window.size = GameSettings.BASE_SIZE * pixel_ratio * factor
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
	var base := GameSettings.BASE_SIZE * pixel_ratio
	var factor := size.x / base.x
	return factor if size == base * factor else 0


func _screens() -> Array[Rect2i]:
	var screens: Array[Rect2i] = []
	for i in DisplayServer.get_screen_count():
		screens.append(DisplayServer.screen_get_usable_rect(i))
	return screens
