extends Node2D
## 遊戲進入點：建立場景、推進遊戲時間、處理點擊。

const HOUSE_POS := GameState.HOUSE_POS
## 單次最多推進的秒數。電腦睡眠後醒來時，才不會一次補上整段時間。
const MAX_STEP_SECONDS := 1.0

## 滑鼠離磁鐵中心這麼近時，顯示吸引範圍
const MAGNET_HOVER_DISTANCE := 18.0
const AUTOSAVE_SECONDS := 30.0
const COIN_COLOR := Color8(248, 206, 80)
## 換場景時，新的畫面花幾秒亮起來
const SCENE_FADE_SECONDS := 0.7

var _state: GameState
var _hero: Hero
var _backdrop: Backdrop
var _backdrop_seconds := 0.0
var _water: WaterSurface
## 倒影裡的那一份
var _mirror_backdrop: Backdrop
var _mirror_hero: Hero
var _mirror_house: Sprite2D
var _mirror_equipment: EquipmentLayer
var _mirror_seconds := 0.0
var _fish_layer: FishLayer
var _junk_layer: JunkLayer
var _equipment: EquipmentLayer
var _feed: FeedLayer
var _supply_tags := SupplyTags.new()
var _house: Sprite2D
var _dock: Dock
## 目前場景的資料
var _scene: Dictionary
## 換場景時蓋住畫面，慢慢變透明
var _curtain := ColorRect.new()
var _hud: Hud
var _orbs: XpOrbLayer
var _leaves: LeafLayer
var _splashes: SplashLayer
var _coins: CoinLayer
var _new_badge: NewBadge
var _menu: HouseMenu
var _toast: Toast
var _float_texts: FloatTextLayer
var _level_up := LevelUpLayer.new()
var _last_ticks := 0
## 休息處的躺椅和它的倒影
var _chair: LoungeChair
var _mirror_chair: LoungeChair
var _mouse := Vector2(-100, -100)
## 只有截圖模式會加快，正常遊戲固定是 1
var _speed := 1
var _window_control := WindowControl.new()
var _window_buttons := WindowButtons.new()
## 按下滑鼠時點到的東西要做的事，放開才執行；中間變成拖曳視窗就取消
var _pressed_action := Callable()
## 空字串代表不存檔
var _save_folder := ""
var _can_save := true
## 換存檔會重新開始場景，要顯示的訊息先放在這裡
static var _message_after_reload := ""
## 開新遊戲時捏好的長相，重新開始場景後再套用
static var _looks_after_reload := {}
var _until_autosave := AUTOSAVE_SECONDS


func _ready() -> void:
	_state = GameState.new(RandomNumberGenerator.new())
	_build_scene()
	_state.xp_gained.connect(_on_xp_gained)
	_state.coins_gained.connect(_on_coins_gained)
	_state.equipment_unlocked.connect(_on_equipment_unlocked)
	_state.achievement_done.connect(_on_achievement_done)
	_state.net_caught.connect(func(fish: Fish) -> void: _fish_layer.fly_to(fish, GameState.NET_POS))
	_state.junk.surfaced.connect(_on_junk_surfaced)
	_state.supply_empty.connect(_on_supply_empty)
	_state.supply_bought.connect(_on_supply_bought)
	_state.scene_ready.connect(func(item: Dictionary) -> void: _toast.show_text("可以去%s了！點房屋看地圖" % item["name"]))
	_state.scene_changed.connect(_on_scene_changed)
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
		if not _state.find_scene(options.scene).is_empty():
			_state.unlocked_scenes.append(options.scene)
			_state.travel_to(options.scene)
			_curtain.color.a = 0.0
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
	_hero.magnet_texture = SkinArt.equipment("magnet", _state.upgrades.stage(magnet))
	_hero.wear(_state.wardrobe, _state.looks)
	_hero.update_view(elapsed)
	_house.texture = SkinArt.house(_state.wardrobe.using("house"), _scene["has_snow"])
	_fish_layer.pond = _state.pond
	_curtain.color.a = maxf(0.0, _curtain.color.a - elapsed / SCENE_FADE_SECONDS)
	_chair.visible = _state.has_auto_fishing
	_fish_layer.update_view(elapsed)
	_backdrop_seconds += elapsed
	_backdrop.update_view(_backdrop_seconds)
	_menu.upgrade_page.backdrop_seconds = _backdrop_seconds
	_leaves.update_view(elapsed, _backdrop_seconds)
	_equipment.update_view(elapsed)
	_feed.update_view(elapsed)
	_supply_tags.mouse = _mouse
	_supply_tags.update_view()
	_update_water(elapsed)
	# 滑鼠移到小木屋上會變亮，看得出來可以點
	_house.modulate = _dock.modulate * (Color(1.15, 1.15, 1.15) if _house_rect().has_point(_mouse) else Color.WHITE)
	_junk_layer.magnet_center = _state.hero.magnet_center()
	_junk_layer.show_range = _state.hero.is_magnet_ready() and _state.hero.lift <= 0.0 \
			and _mouse.distance_to(_state.hero.magnet_center()) <= MAGNET_HOVER_DISTANCE
	_junk_layer.update_view()
	_splashes.update_view(elapsed, _state.junk.tossed_at(), _state.hero.top() + 2.0)
	_coins.target = _hud.coin_center()
	_coins.update_view(elapsed)
	_hud.coins_on_way = _coins.pending()
	_orbs.target = _hud.bar_tip()
	_orbs.update_view(elapsed)
	_hud.update_view(elapsed, _orbs.is_flying())
	_float_texts.update_view(elapsed)
	_level_up.update_view(elapsed)
	_new_badge.update_view(elapsed, _state.collection.has_new)
	_menu.update_view()
	# 選單右上角有自己的 X，兩邊不要同時出現
	_window_buttons.visible = get_viewport_rect().has_point(_mouse) and (not _menu.visible or _menu.creator.visible)
	_toast.update_view(elapsed, _menu.visible)
	_until_autosave -= elapsed
	if _until_autosave <= 0.0 and _save_folder != "" and _save_game() != "已存檔":
		_toast.show_text("自動存檔失敗")


func _update_water(elapsed: float) -> void:
	_mirror_seconds += elapsed
	if get_window().mode == Window.MODE_MINIMIZED or not _water.advance(elapsed):
		return
	_mirror_backdrop.update_view(_backdrop_seconds)
	_mirror_hero.magnet_texture = _hero.magnet_texture
	_mirror_hero.wear(_state.wardrobe, _state.looks)
	_mirror_hero.update_view(_mirror_seconds)
	_mirror_house.modulate = _dock.modulate
	# 走上棧道後，倒影被木板擋住
	_mirror_hero.modulate.a = maxf(0.0, 1.0 - _state.hero.dock_progress * 2.0)
	_mirror_house.texture = _house.texture
	_mirror_chair.visible = _chair.visible
	_mirror_equipment.update_view(0.0)
	_mirror_seconds = 0.0


## 滑鼠在面板上時也要記錄位置，所以不能放在 _unhandled_input。
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_menu.go_back()
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_pressed_action = _action_at(click.position)
		return
	var action := _pressed_action
	_pressed_action = Callable()
	if action.is_valid() and not _window_control.is_dragging():
		action.call()


func _action_at(point: Vector2) -> Callable:
	var supply := _supply_tags.button_at(point)
	if supply != "":
		return _refill_supply.bind(supply)
	var fish := _fish_layer.fish_at(point)
	if fish != null:
		return _catch_fish.bind(fish)
	if _hero.contains_point(point):
		return _state.start_fishing
	if _house_rect().has_point(point):
		return _menu.open
	return Callable()


## 點了設備上方的補充按鈕。按住的時候有可能已經自動補好了，就不用再補。
func _refill_supply(id: String) -> void:
	if not SupplyTags.needs_button(_state, id):
		return
	var cost := _state.supplies.price(id)
	if _state.refill(id):
		_on_supply_bought(id, cost)
	else:
		_toast.show_once("金幣不夠，還不能補充")


## 按住的時候，魚有可能已經被撈網抓走。
func _catch_fish(fish: Fish) -> void:
	if fish in _state.pond.fishes:
		_state.catch_fish(fish, _fish_layer.center_of(fish))


func _on_xp_gained(amount: int, at: Vector2) -> void:
	# 撈網抓的魚要先飛進網子裡
	_orbs.launch(at, FishLayer.FLY_SECONDS if at == GameState.NET_POS else 0.0)
	_float_texts.show_text("+%d" % amount, at)


func _on_junk_surfaced(x: float) -> void:
	_splashes.splash(x)
	_water.ripple(x)


func _on_coins_gained(amount: int, at: Vector2) -> void:
	_coins.launch(amount, at)
	_float_texts.show_text("+%d" % amount, at + Vector2(-36, 14), COIN_COLOR)


## 等經驗條長滿才跳出來，和畫面上的等級一致。
func _on_level_shown(level: int) -> void:
	_level_up.play(level)


func _on_equipment_unlocked(item: Dictionary) -> void:
	_toast.show_text("%s解鎖了！點小木屋升級" % item["name"])


func _on_achievement_done(item: Dictionary) -> void:
	_toast.show_text("成就達成：%s　+%d 金幣" % [item["name"], item["reward"]])


## 有自動補充時會自己買，不用通知。金幣不夠時還是要說。
func _on_supply_empty(id: String) -> void:
	if _state.supplies.is_auto(id) and _state.coins >= _state.supplies.price(id):
		return
	_toast.show_text("飼料吃完了，點餵食器上面的按鈕補充" if id == "feeder" else "撈網破了，點撈網上面的按鈕換新網")


func _on_supply_bought(id: String, cost: int) -> void:
	# 從剩餘量條的上方飄起來，才不會蓋住
	var bar := _supply_tags.bar_rect(id)
	_float_texts.show_text("-%d" % cost, Vector2(bar.get_center().x, bar.position.y - 8.0), COIN_COLOR)


func _house_rect() -> Rect2:
	return Rect2(HOUSE_POS, _house.texture.get_size())


## 給截圖模式的 --click 使用。找不到目標時回傳 null。
func _find_click_target(target: String) -> Variant:
	if target == "hero":
		return _hero.position + Hero.AREA.get_center()
	if target in SupplyTags.IDS:
		return _supply_tags.button_rect(target).get_center()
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
			_show_scene()
		SaveFile.Status.NEW_GAME when _looks_after_reload:
			_start_new_game(slot, _looks_after_reload)
		SaveFile.Status.NEW_GAME:
			_menu.open_creator(slot, false)
		SaveFile.Status.BROKEN:
			_toast.show_text("存檔壞掉了，已備份並重新開始")
		SaveFile.Status.UNREADABLE:
			_can_save = false
			_toast.show_text("存檔讀不到，這次不會存檔")
	_looks_after_reload = {}
	if _message_after_reload != "":
		_toast.show_text(_message_after_reload)
		_message_after_reload = ""


func _on_scene_changed() -> void:
	_show_scene()
	_curtain.color.a = 1.0
	_toast.show_text(_scene["name"])


## 換上目前場景的背景、水色和棧道。夜晚和陰天的場景，岸上的東西也跟著暗一點。
func _show_scene() -> void:
	_scene = _state.find_scene(_state.current_scene)
	_backdrop.show_scene(_scene["id"])
	_mirror_backdrop.show_scene(_scene["id"])
	_water.set_background(_backdrop.background, Color(_scene["foam"]))
	_dock.show_picture(_scene["dock"])
	_leaves.visible = _scene["id"] == GameState.FIRST_SCENE
	var shade := Color(_scene["shade"])
	for node: CanvasItem in [_dock, _chair, _mirror_chair, _equipment, _mirror_equipment]:
		node.modulate = shade
	# 人物是主角，只暗一半
	_hero.modulate = Color.WHITE.lerp(shade, 0.5)


## 回傳要給使用者看的結果。
func _save_game() -> String:
	_until_autosave = AUTOSAVE_SECONDS
	if _save_folder == "":
		return "試玩不會存檔"
	var settings_saved := _window_control.settings.write(_save_folder)
	# 還在捏角，按「開始遊戲」才建立存檔
	if _menu.creator.is_required():
		return "已存檔" if settings_saved else "存檔失敗"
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
	if SaveFile.peek(_save_folder, slot).status == SaveFile.Status.NEW_GAME:
		_menu.open_creator(slot, true)
	else:
		_restart_with(slot, "已載入存檔 %d" % slot)


## 捏好角色，按下「開始遊戲」。
func _start_new_game(slot: int, looks: Dictionary) -> void:
	if slot != _window_control.settings.save_slot:
		if _can_save and _save_game() != "已存檔":
			_menu.settings_page.saves_panel.show_message("現在的進度存不進去，沒有切換")
			return
		_looks_after_reload = looks
		_restart_with(slot, "存檔 %d：開始新遊戲" % slot)
		return
	_state.looks.apply_save(looks)
	_menu.hide()
	if _save_game() != "已存檔":
		_toast.show_text("存檔失敗")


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
		_looks_after_reload = {}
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
	_backdrop = Backdrop.new()
	add_child(_backdrop)
	_water = WaterSurface.new()
	add_child(_water)
	_build_reflection(_water.shore)
	_add_sprite(_water.near, Dock.MIRROR, Vector2.ZERO)
	_house = _add_sprite(self, SkinArt.house(Wardrobe.FIRST), HOUSE_POS)
	_dock = Dock.new()
	add_child(_dock)
	_chair = LoungeChair.new()
	add_child(_chair)

	# 飼料在魚的後面
	_feed = FeedLayer.new()
	_feed.state = _state
	add_child(_feed)
	_fish_layer = FishLayer.new()
	_fish_layer.pond = _state.pond
	add_child(_fish_layer)

	_equipment = _add_equipment(self)
	_hero = _add_hero(self)
	_leaves = LeafLayer.new()
	add_child(_leaves)

	# 疊在人物之後，垃圾拉上岸時才會在釣線前面
	_splashes = SplashLayer.new()
	_splashes.water_y = EquipmentLayer.WATER_LINE
	add_child(_splashes)
	_junk_layer = JunkLayer.new()
	_junk_layer.field = _state.junk
	add_child(_junk_layer)

	_supply_tags.state = _state
	add_child(_supply_tags)
	_coins = CoinLayer.new()
	add_child(_coins)
	_hud = Hud.new()
	_hud.state = _state
	_hud.level_shown.connect(_on_level_shown)
	add_child(_hud)
	_orbs = XpOrbLayer.new()
	_orbs.arrived.connect(_hud.receive_xp)
	add_child(_orbs)
	_float_texts = FloatTextLayer.new()
	add_child(_float_texts)
	add_child(_level_up)
	_new_badge = NewBadge.new()
	# 放在經驗條和屋頂之間，不蓋到煙囪、鹿角和塔尖
	_new_badge.place(HOUSE_POS + Vector2(_house.texture.get_size().x / 2.0, -14))
	add_child(_new_badge)
	_menu = HouseMenu.new()
	_menu.state = _state
	_menu.upgrade_page.water = _water
	_menu.settings_page.window_control = _window_control
	_menu.settings_page.save_requested.connect(func() -> void: _menu.settings_page.show_save_result(_save_game()))
	_menu.settings_page.quit_requested.connect(_quit)
	_menu.settings_page.minimize_requested.connect(_window_control.minimize)
	_menu.settings_page.saves_panel.load_requested.connect(_load_slot)
	_menu.settings_page.saves_panel.delete_requested.connect(_delete_slot)
	_menu.creator.started.connect(_start_new_game)
	add_child(_menu)
	_window_buttons.minimize_requested.connect(_window_control.minimize)
	_window_buttons.close_requested.connect(_quit)
	add_child(_window_buttons)
	_toast = Toast.new()
	add_child(_toast)
	_curtain.color = Color(UiTheme.INK, 0.0)
	_curtain.size = MenuPage.PAGE_SIZE
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_curtain)
	move_child(_curtain, _hud.get_index())
	_show_scene()


## 岸上的景物再放一份，水面倒影用。順序和場景相同。
## 棧道離岸比較遠，倒影看到的是木板底面，所以是另外一張圖，蓋在最前面。
func _build_reflection(shore: Node2D) -> void:
	_mirror_backdrop = Backdrop.new()
	shore.add_child(_mirror_backdrop)
	_mirror_house = _add_sprite(shore, SkinArt.house(Wardrobe.FIRST), HOUSE_POS)
	_mirror_chair = LoungeChair.new(true)
	shore.add_child(_mirror_chair)
	_mirror_equipment = _add_equipment(shore)
	_mirror_hero = _add_hero(shore)
	_mirror_hero.show_focus_bar = false


func _add_equipment(parent: Node) -> EquipmentLayer:
	var layer := EquipmentLayer.new()
	layer.state = _state
	parent.add_child(layer)
	return layer


func _add_hero(parent: Node) -> Hero:
	var hero := Hero.new()
	hero.logic = _state.hero
	hero.wear(_state.wardrobe, _state.looks)
	hero.magnet_texture = SkinArt.equipment("magnet", 1)
	hero.magnet_y = GameData.load_file("hero.json")["magnet_y"]
	parent.add_child(hero)
	hero.update_view(0.0)
	return hero


func _add_sprite(parent: Node, texture: Texture2D, top_left: Vector2) -> Sprite2D:
	var node := Sprite2D.new()
	node.texture = texture
	node.centered = false
	node.position = top_left
	parent.add_child(node)
	return node
