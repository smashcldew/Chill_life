extends Node2D
## 遊戲進入點：建立場景、推進遊戲時間、處理點擊。

const HOUSE_POS := Vector2(18, 20)
const DOCK_POS := Vector2(110, 53)
const DOCK_WIDTH := 51.0
## 單次最多推進的秒數。電腦睡眠後醒來時，才不會一次補上整段時間。
const MAX_STEP_SECONDS := 1.0

## 滑鼠離磁鐵中心這麼近時，顯示吸引範圍
const MAGNET_HOVER_DISTANCE := 9.0
const AUTOSAVE_SECONDS := 30.0
const COIN_COLOR := Color8(248, 206, 80)
const LEVEL_UP_COLOR := Color8(248, 206, 80)

var _state: GameState
var _hero: Hero
var _fish_layer: FishLayer
var _junk_layer: JunkLayer
var _equipment: EquipmentLayer
var _house: Sprite2D
var _hud: Hud
var _new_badge: NewBadge
var _menu: HouseMenu
var _toast: Toast
var _float_texts: FloatTextLayer
var _last_ticks := 0
var _mouse := Vector2(-100, -100)
## 只有截圖模式會加快，正常遊戲固定是 1
var _speed := 1
var _window_control := WindowControl.new()
## 空字串代表不存檔
var _save_folder := ""
var _can_save := true
## 換存檔會重新開始場景，要顯示的訊息先放在這裡
static var _message_after_reload := ""
var _until_autosave := AUTOSAVE_SECONDS


func _ready() -> void:
	_state = GameState.new(RandomNumberGenerator.new())
	_build_scene()
	_state.xp_gained.connect(_on_xp_gained)
	_state.leveled_up.connect(_on_leveled_up)
	_state.coins_gained.connect(_on_coins_gained)
	_state.equipment_unlocked.connect(_on_equipment_unlocked)
	_state.achievement_done.connect(_on_achievement_done)
	_state.net_caught.connect(func(fish: Fish) -> void: _fish_layer.fly_to(fish, GameState.NET_POS))
	get_window().mouse_exited.connect(func() -> void: _mouse = Vector2(-100, -100))
	_last_ticks = Time.get_ticks_usec()

	var options := LaunchOptions.parse(OS.get_cmdline_user_args())
	_load_game(options.save_folder)
	_window_control.restore_position = options.save_folder != ""
	add_child(_window_control)
	if options.screenshot_requested:
		_speed = options.speed
		if options.progress_given:
			_state.set_progress(options.level, options.coins)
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
	var magnet := _state.upgrades.find_equipment("magnet")
	_hero.magnet_texture = EquipmentLayer.texture_of("magnet", _state.upgrades.stage(magnet))
	_hero.update_view(elapsed)
	_fish_layer.update_view(elapsed)
	_equipment.update_view()
	# 滑鼠移到小木屋上會變亮，看得出來可以點
	_house.modulate = Color(1.15, 1.15, 1.15) if _house_rect().has_point(_mouse) else Color.WHITE
	_junk_layer.magnet_center = _state.hero.magnet_center()
	_junk_layer.show_range = _state.hero.is_magnet_ready() \
			and _mouse.distance_to(_state.hero.magnet_center()) <= MAGNET_HOVER_DISTANCE
	_junk_layer.update_view()
	_hud.update_view()
	_float_texts.update_view(elapsed)
	_new_badge.update_view(elapsed, _state.collection.has_new)
	_menu.update_view()
	_toast.update_view(elapsed, _menu.visible)
	_until_autosave -= elapsed
	if _until_autosave <= 0.0 and _save_folder != "" and _save_game() != "已存檔":
		_toast.show_text("自動存檔失敗")


## 滑鼠在面板上時也要記錄位置，所以不能放在 _unhandled_input。
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_menu.hide()
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var fish := _fish_layer.fish_at(click.position)
	if fish != null:
		_state.catch_fish(fish, _fish_layer.center_of(fish))
	elif _hero.contains_point(click.position):
		_state.start_fishing()
	elif _house_rect().has_point(click.position):
		_menu.open()


func _on_xp_gained(amount: int, at: Vector2) -> void:
	_float_texts.show_text("+%d" % amount, at)


func _on_coins_gained(amount: int, at: Vector2) -> void:
	_float_texts.show_text("+%d" % amount, at, COIN_COLOR)


func _on_leveled_up(level: int) -> void:
	var above_hero := _hero.position + Vector2(Hero.SIZE.x / 2.0, -10.0)
	_float_texts.show_text("Lv.%d" % level, above_hero, LEVEL_UP_COLOR, 2.0)


func _on_equipment_unlocked(item: Dictionary) -> void:
	_toast.show_text("%s解鎖了！點小木屋升級" % item["name"])


func _on_achievement_done(item: Dictionary) -> void:
	_toast.show_text("成就達成：%s　+%d 金幣" % [item["name"], item["reward"]])


func _house_rect() -> Rect2:
	return Rect2(HOUSE_POS, _house.texture.get_size())


## 給截圖模式的 --click 使用。找不到目標時回傳 null。
func _find_click_target(target: String) -> Variant:
	if target == "hero":
		return _hero.position + Hero.SIZE / 2.0
	if target == "house":
		return _house_rect().get_center()
	if target == "magnet" and _state.hero.is_magnet_ready():
		return _state.hero.magnet_center()
	if target == "fish" and not _state.pond.fishes.is_empty():
		return _fish_layer.center_of(_state.pond.fishes[0])
	return null


func _load_game(folder: String) -> void:
	_save_folder = folder
	_menu.settings_page.saves_panel.folder = folder
	if folder == "":
		return
	_window_control.settings = GameSettings.read(folder)
	var slot := _window_control.settings.save_slot
	var file := SaveFile.read(folder, slot)
	match file.status:
		SaveFile.Status.OK:
			_state.apply_save(file.data)
		SaveFile.Status.BROKEN:
			_toast.show_text("存檔壞掉了，已備份並重新開始")
		SaveFile.Status.UNREADABLE:
			_can_save = false
			_toast.show_text("存檔讀不到，這次不會存檔")
	if _message_after_reload != "":
		_toast.show_text(_message_after_reload)
		_message_after_reload = ""


## 回傳要給使用者看的結果。
func _save_game() -> String:
	_until_autosave = AUTOSAVE_SECONDS
	if _save_folder == "":
		return "試玩不會存檔"
	var settings_saved := _window_control.settings.write(_save_folder)
	if _can_save and SaveFile.write(_save_folder, _window_control.settings.save_slot, _state.to_save()) and settings_saved:
		return "已存檔"
	return "存檔失敗"


## 按視窗的 X 關閉時也要存檔。
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()


## 換到另一個存檔：先存好現在的，再重新開始場景。空的位置就是新遊戲。
func _load_slot(slot: int) -> void:
	if _save_folder == "":
		return
	if _can_save and _save_game() != "已存檔":
		_menu.settings_page.saves_panel.show_message("現在的進度存不進去，沒有切換")
		return
	var is_new := SaveFile.peek(_save_folder, slot).status == SaveFile.Status.NEW_GAME
	_restart_with(slot, ("存檔 %d：開始新遊戲" if is_new else "已載入存檔 %d") % slot)


## 刪掉正在用的存檔時，會在同一個位置從頭開始。
func _delete_slot(slot: int) -> void:
	if _save_folder == "":
		return
	if not SaveFile.delete(_save_folder, slot):
		_menu.settings_page.saves_panel.show_message("刪除失敗")
	elif slot == _window_control.settings.save_slot:
		_restart_with(slot, "存檔 %d 已刪除，從頭開始" % slot)
	_menu.settings_page.saves_panel.refresh()


func _restart_with(slot: int, message: String) -> void:
	var settings := _window_control.settings
	var old_slot := settings.save_slot
	settings.save_slot = slot
	if not settings.write(_save_folder):
		settings.save_slot = old_slot
		_menu.settings_page.saves_panel.show_message("設定存不進去，沒有切換")
		return
	_message_after_reload = message
	# 場景換掉之前不可以再存檔，不然舊進度會寫進新的位置
	_save_folder = ""
	get_tree().reload_current_scene()


func _quit() -> void:
	_save_game()
	get_tree().quit()


func _build_scene() -> void:
	_add_sprite("res://assets/sprites/background.png", Vector2.ZERO)
	_house = _add_sprite("res://assets/sprites/house.png", HOUSE_POS)
	_add_sprite("res://assets/sprites/dock.png", DOCK_POS)

	_fish_layer = FishLayer.new()
	_fish_layer.pond = _state.pond
	add_child(_fish_layer)

	_equipment = EquipmentLayer.new()
	_equipment.state = _state
	add_child(_equipment)

	_hero = Hero.new()
	_hero.logic = _state.hero
	_hero.magnet_texture = EquipmentLayer.texture_of("magnet", 1)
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
	_new_badge = NewBadge.new()
	_new_badge.place(HOUSE_POS + Vector2(_house.texture.get_size().x / 2.0, -4))
	add_child(_new_badge)
	_menu = HouseMenu.new()
	_menu.state = _state
	_menu.settings_page.window_control = _window_control
	_menu.settings_page.save_requested.connect(func() -> void: _menu.settings_page.show_save_result(_save_game()))
	_menu.settings_page.quit_requested.connect(_quit)
	_menu.settings_page.saves_panel.load_requested.connect(_load_slot)
	_menu.settings_page.saves_panel.delete_requested.connect(_delete_slot)
	add_child(_menu)
	_toast = Toast.new()
	add_child(_toast)


func _add_sprite(path: String, top_left: Vector2) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture = load(path)
	node.centered = false
	node.position = top_left
	add_child(node)
	return node
