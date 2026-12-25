extends Node2D
## 遊戲進入點。P0 只有暫時畫面，用來確認解析度和縮放；P1 會換成真正的場景。


func _ready() -> void:
	_build_placeholder()
	_reapply_always_on_top()

	var options := LaunchOptions.parse(OS.get_cmdline_user_args())
	if options.screenshot_requested:
		var screenshot_mode := ScreenshotMode.new()
		screenshot_mode.options = options
		add_child(screenshot_mode)


## Godot 設定置頂時會同時要求焦點；Windows 不給焦點時，置頂有時不會真的生效
## （Godot 仍回報為開啟）。暫時設為不可取得焦點，Godot 就會用不搶焦點的方式重設置頂。
func _reapply_always_on_top() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var window := get_window()
	if window.always_on_top:
		window.unfocusable = true
		window.unfocusable = false


func _build_placeholder() -> void:
	_add_rect(Rect2(0, 0, 240, 55), Color8(64, 190, 200))
	_add_rect(Rect2(0, 55, 240, 16), Color8(122, 74, 60))
	_add_rect(Rect2(0, 71, 240, 89), Color8(34, 120, 82))
	_add_sprite("res://assets/sprites/hero_idle.png", Vector2(112, 31))
	_add_sprite("res://assets/sprites/fish_orange.png", Vector2(60, 100))
	_add_sprite("res://assets/sprites/magnet.png", Vector2(150, 115))


func _add_rect(rect: Rect2, color: Color) -> void:
	var node := ColorRect.new()
	node.position = rect.position
	node.size = rect.size
	node.color = color
	add_child(node)


func _add_sprite(path: String, top_left: Vector2) -> void:
	var node := Sprite2D.new()
	node.texture = load(path)
	node.centered = false
	node.position = top_left
	add_child(node)
