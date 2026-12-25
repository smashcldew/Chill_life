class_name ScreenshotMode
extends Node
## 截圖模式：等指定秒數，把遊戲畫面存成 PNG 後關閉。結束代碼 0 = 成功，1 = 失敗。
## 存的是 240x160 的原始畫面；為了方便檢視，會照視窗目前的整數倍率放大。

var options: LaunchOptions
## 回傳人物中心位置，給 --click=秒,hero 使用
var hero_position: Callable


func _ready() -> void:
	if options.error != "":
		_fail(options.error)
		return
	if DisplayServer.get_name() == "headless":
		_fail("截圖需要畫面，不能加 --headless")
		return
	for click in options.clicks:
		_click_later(click)
	await get_tree().create_timer(options.screenshot_seconds).timeout
	await RenderingServer.frame_post_draw
	_save()


func _click_later(click: Vector3) -> void:
	await get_tree().create_timer(click.x).timeout
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = hero_position.call() if click.y < 0.0 else Vector2(click.y, click.z)
	event.pressed = true
	get_viewport().push_input(event, true)


func _save() -> void:
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		_fail("拿不到畫面")
		return
	var window_size := get_window().size
	var factor := maxi(1, mini(window_size.x / image.get_width(), window_size.y / image.get_height()))
	image.resize(image.get_width() * factor, image.get_height() * factor, Image.INTERPOLATE_NEAREST)

	var path := options.screenshot_path
	if path.is_relative_path():
		path = ProjectSettings.globalize_path("res://").path_join(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var result := image.save_png(path)
	if result != OK:
		_fail("存檔失敗（%s）：%s" % [error_string(result), path])
		return
	print("截圖已存到：%s（%d x %d）" % [path, image.get_width(), image.get_height()])
	get_tree().quit(0)


func _fail(message: String) -> void:
	printerr("截圖失敗：%s" % message)
	get_tree().quit(1)
