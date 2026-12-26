extends Node2D
## 遊戲進入點：建立場景、推進遊戲時間、處理點擊。

const HOUSE_POS := Vector2(18, 20)
const DOCK_POS := Vector2(110, 53)
const DOCK_WIDTH := 51.0
## 單次最多推進的秒數。電腦睡眠後醒來時，才不會一次補上整段時間。
const MAX_STEP_SECONDS := 1.0

const LEVEL_UP_COLOR := Color8(248, 206, 80)

var _state: GameState
var _hero: Hero
var _fish_layer: FishLayer
var _hud: Hud
var _float_texts: FloatTextLayer
var _last_ticks := 0


func _ready() -> void:
	_state = GameState.new(RandomNumberGenerator.new())
	_build_scene()
	_state.xp_gained.connect(_on_xp_gained)
	_state.leveled_up.connect(_on_leveled_up)
	_last_ticks = Time.get_ticks_usec()
	_reapply_always_on_top()

	var options := LaunchOptions.parse(OS.get_cmdline_user_args())
	if options.screenshot_requested:
		var screenshot_mode := ScreenshotMode.new()
		screenshot_mode.options = options
		screenshot_mode.find_target = _find_click_target
		add_child(screenshot_mode)


## 自己計算經過時間：畫面更新很慢時（例如在背景），Godot 給的 delta 會被截短，倒數會變慢。
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var elapsed := minf((now - _last_ticks) / 1000000.0, MAX_STEP_SECONDS)
	_last_ticks = now
	_state.advance(elapsed)
	_hero.update_view(elapsed)
	_fish_layer.update_view()
	_hud.update_view()
	_float_texts.update_view(elapsed)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var fish := _fish_layer.fish_at(click.position)
	if fish != null:
		_state.catch_fish(fish, _fish_layer.center_of(fish))
	elif _hero.contains_point(click.position):
		_state.start_fishing()


func _on_xp_gained(amount: int, at: Vector2) -> void:
	_float_texts.show_text("+%d" % amount, at)


func _on_leveled_up(level: int) -> void:
	var above_hero := _hero.position + Vector2(Hero.SIZE.x / 2.0, -10.0)
	_float_texts.show_text("Lv.%d" % level, above_hero, LEVEL_UP_COLOR, 2.0)


## 給截圖模式的 --click 使用。找不到目標時回傳 null。
func _find_click_target(target: String) -> Variant:
	if target == "hero":
		return _hero.position + Hero.SIZE / 2.0
	if target == "fish" and not _state.pond.fishes.is_empty():
		return _fish_layer.center_of(_state.pond.fishes[0])
	return null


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

	_fish_layer = FishLayer.new()
	_fish_layer.pond = _state.pond
	add_child(_fish_layer)

	_hero = Hero.new()
	_hero.logic = _state.hero
	_hero.magnet_y = GameData.load_file("hero.json")["magnet_y"]
	_hero.dock_left = DOCK_POS.x
	_hero.dock_right = DOCK_POS.x + DOCK_WIDTH
	add_child(_hero)
	_hero.update_view(0.0)

	_hud = Hud.new()
	_hud.progress = _state.progress
	add_child(_hud)
	_float_texts = FloatTextLayer.new()
	add_child(_float_texts)


func _add_sprite(path: String, top_left: Vector2) -> void:
	var node := Sprite2D.new()
	node.texture = load(path)
	node.centered = false
	node.position = top_left
	add_child(node)
