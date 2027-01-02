extends Node
## 在真的視窗上檢查大小、置頂、移動和縮小。給雲端的 Mac 用，Windows 也能跑。
## 結束代碼 0 = 全部正確，1 = 有問題。

var _failed := 0


func _ready() -> void:
	var control := WindowControl.new()
	control.restore_position = false
	add_child(control)
	await _wait(1.0)
	var window := get_window()
	print("系統 %s，顯示方式 %s，螢幕倍率 %s，視窗 %s" % [
			OS.get_name(), RenderingServer.get_video_adapter_name(), DisplayServer.screen_get_max_scale(), window.size])
	_check(window.size == GameSettings.BASE_SIZE * control.pixel_ratio, "一開始的大小")
	_check(control.window_scale() == 1, "設定頁顯示「小」")
	_check(control.settings.window_size == GameSettings.BASE_SIZE, "存檔記的大小和螢幕倍率無關")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS), "沒有邊框")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP), "置頂")
	control.set_always_on_top(false)
	_check(not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP), "取消置頂")
	control.set_always_on_top(true)

	var screen := DisplayServer.screen_get_usable_rect(window.current_screen)
	var target := screen.position + Vector2i(60, 40)
	window.position = target
	await _wait(0.5)
	_check(window.position == target, "移動視窗（預期 %s，實際 %s）" % [target, window.position])

	var size_before := window.size
	control.minimize()
	await _wait(2.0)
	_check(window.mode == Window.MODE_MINIMIZED, "縮小")
	window.mode = Window.MODE_WINDOWED
	await _wait(2.0)
	_check(window.mode == Window.MODE_WINDOWED, "重新打開")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS), "打開後沒有邊框")
	_check(DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP), "打開後還是置頂")
	_check(window.size == size_before, "打開後大小不變（預期 %s，實際 %s）" % [size_before, window.size])
	_check(window.position == target, "打開後位置不變（預期 %s，實際 %s）" % [target, window.position])

	await control.set_window_scale(2)
	await _wait(0.5)
	_check(control.window_scale() == 2, "改成「中」（實際 %s）" % window.size)
	print("視窗檢查：%d 個問題" % _failed)
	get_tree().quit(0 if _failed == 0 else 1)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(condition: bool, message: String) -> void:
	print("[%s] %s" % ["通過" if condition else "失敗", message])
	if not condition:
		_failed += 1
