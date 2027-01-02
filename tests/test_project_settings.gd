extends TestCase
## 確認視窗設定符合 plan.md 第 4.1 和第 5 節。


func test_resolution_and_scaling() -> void:
	_check_setting("display/window/size/viewport_width", 480)
	_check_setting("display/window/size/viewport_height", 320)
	_check_setting("display/window/size/window_width_override", 480)
	_check_setting("display/window/size/window_height_override", 320)
	# 用 canvas_items，中文字才會用視窗的實際解析度顯示；整數倍率讓像素圖保持清楚
	_check_setting("display/window/stretch/mode", "canvas_items")
	_check_setting("display/window/stretch/scale_mode", "integer")
	_check_setting("rendering/textures/canvas_textures/default_texture_filter", 0)


func test_always_on_top() -> void:
	_check_setting("display/window/size/always_on_top", true)


func test_no_border() -> void:
	_check_setting("display/window/size/borderless", true)


func _check_setting(key: String, expected: Variant) -> void:
	check_equal(ProjectSettings.get_setting(key), expected, key)
