extends Node2D
## 遊戲進入點：建立場景、推進遊戲時間、處理點擊。

const HOUSE_POS := Vector2(18, 20)
const DOCK_POS := Vector2(110, 53)
const DOCK_WIDTH := 51.0
## 單次最多推進的秒數。電腦睡眠後醒來時，才不會一次補上整段時間。
const MAX_STEP_SECONDS := 1.0

## 滑鼠離磁鐵中心這麼近時，顯示吸引範圍
const MAGNET_HOVER_DISTANCE := 9.0
const COIN_COLOR := Color8(248, 206, 80)
const LEVEL_UP_COLOR := Color8(248, 206, 80)

var _state: GameState
var _hero: Hero
var _fish_layer: FishLayer
var _junk_layer: JunkLayer
var _hud: Hud
var _float_texts: FloatTextLayer
var _last_ticks := 0
var _mouse := Vector2(-100, -100)
## 只有截圖模式會加快，正常遊戲固定是 1
var _speed := 1


func _ready() -> void:
	_state = GameState.new(RandomNumberGenerator.new())
	_build_scene()
	_state.xp_gained.connect(_on_xp_gained)
	_state.leveled_up.connect(_on_leveled_up)
	_state.coins_gained.connect(_on_coins_gained)
	get_window().mouse_exited.connect(func() -> void: _mouse = Vector2(-100, -100))
	_last_ticks = Time.get_ticks_usec()
	_reapply_always_on_top()

	var options := LaunchOptions.parse(OS.get_cmdline_user_args())
	if options.screenshot_requested:
		_speed = options.speed
		var screenshot_mode := ScreenshotMode.new()
		screenshot_mode.options = options
		screenshot_mode.find_target = _find_click_target
		add_child(screenshot_mode)


## 自己計算經過時間：畫面更新很慢時（例如在背景），Godot 給的 delta 會被截短，倒數會變慢。
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var elapsed := minf((now - _last_ticks) / 1000000.0, MAX_STEP_SECONDS)
	_last_ticks = now
	for i in _speed:
		_state.advance(elapsed)
	_hero.update_view(elapsed)
	_fish_layer.update_view()
	_junk_layer.magnet_center = _state.hero.magnet_center()
	_junk_layer.show_range = _state.hero.is_magnet_ready() \
			and _mouse.distance_to(_state.hero.magnet_center()) <= MAGNET_HOVER_DISTANCE
	_junk_layer.update_view()
	_hud.update_view()
	_float_texts.update_view(elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position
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


func _on_coins_gained(amount: int, at: Vector2) -> void:
	_float_texts.show_text("+%d" % amount, at, COIN_COLOR)


func _on_leveled_up(level: int) -> void:
	var above_hero := _hero.position + Vector2(Hero.SIZE.x / 2.0, -10.0)
	_float_texts.show_text("Lv.%d" % level, above_hero, LEVEL_UP_COLOR, 2.0)


## 給截圖模式的 --click 使用。找不到目標時回傳 null。
func _find_click_target(target: String) -> Variant:
	if target == "hero":
		return _hero.position + Hero.SIZE / 2.0
	if target == "magnet" and _state.hero.is_magnet_ready():
		return _state.hero.magnet_center()
	if target == "fish" and not _state.pond.fishes.is_empty():
		return _fish_layer.center_of(_state.pond.fishes[0])
	return null


## 啟動時置頂有時不會真的生效（Godot 仍回報為開啟），而且直接再設一次置頂也沒有作用，
## 必須先取消再重新設定。過程中暫時設為不可取得焦點，避免搶走使用者的焦點。
func _reapply_always_on_top() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var window := get_window()
	if window.always_on_top:
		window.unfocusable = true
		window.always_on_top = false
		window.always_on_top = true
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

	# 疊在人物之後，垃圾拉上岸時才會在釣線前面
	_junk_layer = JunkLayer.new()
	_junk_layer.field = _state.junk
	add_child(_junk_layer)

	_hud = Hud.new()
	_hud.state = _state
	add_child(_hud)
	_float_texts = FloatTextLayer.new()
	add_child(_float_texts)


func _add_sprite(path: String, top_left: Vector2) -> void:
	var node := Sprite2D.new()
	node.texture = load(path)
	node.centered = false
	node.position = top_left
	add_child(node)
