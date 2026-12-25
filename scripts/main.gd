extends Node2D
## 遊戲進入點：建立場景、推進遊戲時間、處理點擊。

const HOUSE_POS := Vector2(18, 20)
const DOCK_POS := Vector2(110, 53)
const DOCK_WIDTH := 51.0
## 單次最多推進的秒數。電腦睡眠後醒來時，才不會一次補上整段時間。
const MAX_STEP_SECONDS := 1.0

var _hero: Hero
var _hero_logic: HeroLogic
var _focus_seconds: Array
var _last_ticks := 0


func _ready() -> void:
	_focus_seconds = GameData.load_file("upgrades.json")["magnet"]["focus_seconds"]
	_build_scene()
	_last_ticks = Time.get_ticks_usec()
	_reapply_always_on_top()

	var options := LaunchOptions.parse(OS.get_cmdline_user_args())
	if options.screenshot_requested:
		var screenshot_mode := ScreenshotMode.new()
		screenshot_mode.options = options
		screenshot_mode.hero_position = func() -> Vector2: return _hero.position + Hero.SIZE / 2.0
		add_child(screenshot_mode)


## 自己計算經過時間：畫面更新很慢時（例如在背景），Godot 給的 delta 會被截短，倒數會變慢。
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var elapsed := minf((now - _last_ticks) / 1000000.0, MAX_STEP_SECONDS)
	_last_ticks = now
	_hero_logic.advance(elapsed)
	_hero.update_view(elapsed)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _hero.contains_point(click.position):
		# 集中力升級在 P4 做，目前固定用 Lv1
		_hero_logic.start_fishing(_focus_seconds[0])
		get_viewport().set_input_as_handled()


## Godot 設定置頂時會同時要求焦點；Windows 不給焦點時，置頂有時不會真的生效
## （Godot 仍回報為開啟）。暫時設為不可取得焦點，Godot 就會用不搶焦點的方式重設置頂。
func _reapply_always_on_top() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var window := get_window()
	if window.always_on_top:
		window.unfocusable = true
		window.unfocusable = false


func _build_scene() -> void:
	_add_sprite("res://assets/sprites/background.png", Vector2.ZERO)
	_add_sprite("res://assets/sprites/house.png", HOUSE_POS)
	_add_sprite("res://assets/sprites/dock.png", DOCK_POS)

	var config := GameData.load_file("hero.json")
	var rng := RandomNumberGenerator.new()
	_hero_logic = HeroLogic.new(config, rng)
	_hero = Hero.new()
	_hero.logic = _hero_logic
	_hero.magnet_y = config["magnet_y"]
	_hero.dock_left = DOCK_POS.x
	_hero.dock_right = DOCK_POS.x + DOCK_WIDTH
	add_child(_hero)
	_hero.update_view(0.0)


func _add_sprite(path: String, top_left: Vector2) -> void:
	var node := Sprite2D.new()
	node.texture = load(path)
	node.centered = false
	node.position = top_left
	add_child(node)
