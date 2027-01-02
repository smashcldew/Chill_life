class_name GameState
extends RefCounted
## 整個遊戲的狀態。畫面只讀取它，並透過它的方法改變遊戲。

signal xp_gained(amount: int, at: Vector2)
signal leveled_up(level: int)
signal coins_gained(amount: int, at: Vector2)
signal equipment_unlocked(item: Dictionary)
signal net_caught(fish: Fish)
signal achievement_done(item: Dictionary)
## 飼料吃完或網子破掉
signal supply_empty(id: String)
## 自動補充花了多少金幣
signal supply_bought(id: String, cost: int)
## 等級到了，可以花金幣解鎖下一個場景
signal scene_ready(item: Dictionary)
signal scene_changed

## 撈到的魚游去的位置，也是經驗值小字出現的位置
## 撈網的網子中間，泡在水面下
const NET_POS := Vector2(400, 202)
## 升級表的範圍 1 格等於畫面上幾個像素
const RANGE_PIXELS := 2.0
const FIRST_SCENE := "lake"
## 縮短休息時間的升級，解鎖自動釣魚後才能升
const AUTO_REST := "auto_rest"
## 小木屋圖片的左上角
const HOUSE_POS := Vector2(14, 40)

var hero: HeroLogic
## 目前場景的魚
var pond: FishPond:
	get:
		return _ponds[current_scene]
var junk: JunkField
var progress: PlayerProgress
var upgrades: Upgrades
var net: AutoNet
var supplies: Supplies
var collection: Collection
var achievements: Achievements
var wardrobe: Wardrobe
var looks: Looks
var coins := 0
## 買了之後，人物休息完才會自己去釣魚
var has_auto_fishing := false
var auto_fishing_price := 0
## 累計釣魚的秒數，成就會用到
var fishing_seconds := 0.0
## 場景資料，順序就是解鎖的順序
var scenes: Array
var unlocked_scenes: Array[String] = [FIRST_SCENE]
var current_scene := FIRST_SCENE

var _ponds := {}
var _base_spawn_seconds := 0.0


func _init(rng: RandomNumberGenerator) -> void:
	var hero_config := GameData.load_file("hero.json")
	hero = HeroLogic.new(hero_config, rng)
	auto_fishing_price = int(hero_config["auto_fish_price"])
	var fish_config := GameData.load_file("fish.json")
	var junk_config := GameData.load_file("junk.json")
	scenes = GameData.load_file("scenes.json")["scenes"]
	for item: Dictionary in scenes:
		_ponds[item["id"]] = FishPond.new(fish_config, item["id"], rng)
	junk = JunkField.new(junk_config, current_scene, rng)
	junk.toss_to = hero.overhead()
	hero.sink_height = junk.water_height(hero.magnet_center())
	hero.sink_speed = junk.reel_speed()
	collection = Collection.new(fish_config["kinds"], junk_config["kinds"])
	achievements = Achievements.new(GameData.load_file("achievements.json"))
	wardrobe = Wardrobe.new(GameData.load_file("skins.json"))
	looks = Looks.new(GameData.load_file("looks.json"))
	junk.collected.connect(_on_junk_collected)
	progress = PlayerProgress.new(GameData.load_file("levels.json"))
	upgrades = Upgrades.new(GameData.load_file("upgrades.json"))
	net = AutoNet.new(rng)
	supplies = Supplies.new(GameData.load_file("supplies.json"))
	_base_spawn_seconds = pond.spawn_seconds
	_apply_upgrades()


func advance(delta: float) -> void:
	if hero.state == HeroLogic.State.FISHING:
		var minutes := int(fishing_seconds / 60.0)
		fishing_seconds += minf(delta, hero.focus_left)
		if int(fishing_seconds / 60.0) > minutes:
			_check_achievements()
	_send_hero()
	hero.advance(delta)
	_use_feed(delta)
	pond.advance(delta)
	junk.is_slow = hero.is_auto
	junk.advance(delta, hero.is_magnet_ready(), hero.magnet_center())
	hero.line_busy = junk.is_catching()
	hero.is_hauling = junk.is_reeling()
	hero.toss_time = junk.toss_time
	if hero.state != HeroLogic.State.FISHING and not hero.line_busy and junk.lift > 0.0:
		hero.keep_reeling_from(junk.lift)
		junk.lift = 0.0
	hero.lift = junk.lift
	if is_unlocked("net") and not supplies.is_empty("net"):
		var fish := net.advance(delta, pond)
		if fish != null:
			net_caught.emit(fish)
			catch_fish(fish, NET_POS)
			# 有撈到魚才會磨損
			if supplies.use("net", net.seconds):
				supply_empty.emit("net")
	_refill_automatically(delta)


## 玩家點人物去釣魚。人物自己在釣時再點，會改成玩家叫他釣的，時間也重新算。
func start_fishing() -> bool:
	return hero.start_fishing(upgrades.value("focus"))


## 休息夠久就自己去釣魚，還沒到就輪流休息和散步。
func _send_hero() -> void:
	hero.house_x = HOUSE_POS.x + float(wardrobe.find_item("house", wardrobe.using("house"))["door_x"]) - HeroLogic.WIDTH / 2.0
	hero.has_chair = has_auto_fishing
	hero.set_break_seconds(upgrades.value(AUTO_REST) if has_auto_fishing else INF)
	if hero.wants_to_fish():
		hero.start_fishing(upgrades.value("focus"), true)
	elif hero.wants_to_rest():
		hero.rest_again()


func can_buy_auto_fishing() -> bool:
	return not has_auto_fishing and coins >= auto_fishing_price


## 解鎖自動釣魚，只要買一次。條件不足時不做事，回傳 false。
func buy_auto_fishing() -> bool:
	if not can_buy_auto_fishing():
		return false
	coins -= auto_fishing_price
	has_auto_fishing = true
	return true


func _use_feed(delta: float) -> void:
	if is_unlocked("feeder") and supplies.use("feeder", delta):
		_apply_upgrades()
		supply_empty.emit("feeder")


## 金幣不夠就等，存夠了再買。
func _refill_automatically(delta: float) -> void:
	supplies.advance(delta)
	for item: Dictionary in supplies.items:
		var id: String = item["id"]
		if not supplies.is_due(id) or not is_auto_open(id):
			continue
		var cost := supplies.price(id)
		if refill(id):
			supply_bought.emit(id, cost)


func can_refill(id: String) -> bool:
	return is_unlocked(id) and supplies.needs_refill(id) and coins >= supplies.price(id)


## 花金幣補滿飼料或換新網。條件不足時不做事，回傳 false。
func refill(id: String) -> bool:
	if not can_refill(id):
		return false
	coins -= supplies.price(id)
	supplies.refill(id)
	_apply_upgrades()
	return true


## 容量太小時一直要補，自動買會把掛機賺的錢全花掉，所以容量升到幾級才開放。
## 之前已經買過的會保留，升到那一級再開始自動補。
func is_auto_open(id: String) -> bool:
	return upgrades.level(supplies.find(id)["param"]) >= supplies.auto_level


func can_buy_auto(id: String) -> bool:
	return is_unlocked(id) and is_auto_open(id) and not supplies.is_auto(id) and coins >= int(supplies.find(id)["auto_price"])


## 買「自動補充」，只要買一次。
func buy_auto(id: String) -> bool:
	if not can_buy_auto(id):
		return false
	coins -= int(supplies.find(id)["auto_price"])
	supplies.enable_auto(id)
	return true


## 抓一條魚換成經驗值。at 是經驗值小字出現的位置。
func catch_fish(fish: Fish, at: Vector2) -> bool:
	if not pond.remove(fish):
		return false
	var amount := int(fish.kind["xp"])
	var old_level := progress.level
	progress.add_xp(amount)
	xp_gained.emit(amount, at)
	collection.record(Collection.FISH, fish.kind["id"])
	if progress.level > old_level:
		_apply_upgrades()
		leveled_up.emit(progress.level)
		for item: Dictionary in upgrades.equipment:
			if item["unlock_level"] > old_level and item["unlock_level"] <= progress.level:
				equipment_unlocked.emit(item)
		var next := next_scene()
		if not next.is_empty() and next["unlock_level"] > old_level and next["unlock_level"] <= progress.level:
			scene_ready.emit(next)
	_check_achievements()
	return true


func is_unlocked(equipment_id: String) -> bool:
	return progress.level >= upgrades.find_equipment(equipment_id)["unlock_level"]


func can_buy(param_id: String) -> bool:
	return is_unlocked(upgrades.equipment_of(param_id)["id"]) and (param_id != AUTO_REST or has_auto_fishing) \
			and not upgrades.is_max(param_id) and coins >= upgrades.cost(param_id)


## 花金幣升一級，馬上生效。條件不足時不做事，回傳 false。
func buy_upgrade(param_id: String) -> bool:
	if not can_buy(param_id):
		return false
	coins -= upgrades.cost(param_id)
	var old_focus := upgrades.value("focus")
	upgrades.raise(param_id)
	# 換上更大的容量時直接是滿的
	for item: Dictionary in supplies.items:
		if item["param"] == param_id:
			supplies.refill(item["id"])
	# 正在釣魚時升級集中力，這一次也會變長
	hero.extend_focus(upgrades.value("focus") - old_focus)
	_apply_upgrades()
	_check_achievements()
	return true


## 設備的外觀要等設備解鎖才能買，其他的一開始就能買。
func skin_unlock_level(slot_id: String) -> int:
	for item: Dictionary in upgrades.equipment:
		if item["id"] == slot_id:
			return int(item["unlock_level"])
	return 1


func can_buy_skin(slot_id: String, item_id: String) -> bool:
	var item := wardrobe.find_item(slot_id, item_id)
	return not item.is_empty() and not item.has("scene") and progress.level >= skin_unlock_level(slot_id) \
			and not wardrobe.is_owned(slot_id, item_id) and coins >= int(item["price"])


## 花金幣買外觀，買了直接換上。條件不足時不做事，回傳 false。
func buy_skin(slot_id: String, item_id: String) -> bool:
	if not can_buy_skin(slot_id, item_id):
		return false
	coins -= int(wardrobe.find_item(slot_id, item_id)["price"])
	wardrobe.add(slot_id, item_id)
	return wardrobe.use(slot_id, item_id)


func find_scene(id: String) -> Dictionary:
	for item: Dictionary in scenes:
		if item["id"] == id:
			return item
	return {}


## 下一個可以解鎖的場景，要照順序。全部解鎖時回傳空的 Dictionary。
func next_scene() -> Dictionary:
	for item: Dictionary in scenes:
		if item["id"] not in unlocked_scenes:
			return item
	return {}


func can_unlock_scene(id: String) -> bool:
	var next := next_scene()
	return not next.is_empty() and next["id"] == id and progress.level >= int(next["unlock_level"]) \
			and coins >= int(next["unlock_cost"])


## 花金幣解鎖場景，送一套衣服，並直接過去。條件不足時不做事，回傳 false。
func unlock_scene(id: String) -> bool:
	if not can_unlock_scene(id):
		return false
	coins -= int(find_scene(id)["unlock_cost"])
	unlocked_scenes.append(id)
	_give_scene_outfits()
	return travel_to(id)


## 去已解鎖的場景，免費。魚各留在自己的場景，正在釣魚的話會繼續釣。
func travel_to(id: String) -> bool:
	if id not in unlocked_scenes or id == current_scene:
		return false
	current_scene = id
	junk.move_to(id)
	scene_changed.emit()
	return true


func _give_scene_outfits() -> void:
	for id in unlocked_scenes:
		var gift: String = find_scene(id)["gift"]
		if gift != "":
			wardrobe.add("hero", gift)


## 直接指定等級和金幣。
func set_progress(level: int, new_coins: int) -> void:
	progress.level = level
	progress.xp = 0
	coins = new_coins
	_apply_upgrades()


## 水裡的魚和垃圾、釣魚剩餘時間不存，重開時人物從散步開始。
func to_save() -> Dictionary:
	return {
		"level": progress.level,
		"xp": progress.xp,
		"coins": coins,
		"upgrades": upgrades.levels(),
		"upgrade_max": upgrades.max_level("range"),
		"collection": collection.to_save(),
		"has_new": collection.has_new,
		"achievements": achievements.done_ids(),
		"fishing_seconds": fishing_seconds,
		"scenes": {"unlocked": unlocked_scenes, "current": current_scene},
		"skins": wardrobe.to_save(),
		"looks": looks.to_save(),
		"supplies": supplies.to_save(),
		"auto_fishing": has_auto_fishing,
	}


func apply_save(data: Dictionary) -> void:
	progress.level = SaveReader.integer(data, "level", 1, SaveReader.MAX_LEVEL)
	progress.xp = SaveReader.integer(data, "xp", 0, progress.xp_needed(progress.level) - 1)
	coins = SaveReader.integer(data, "coins", 0, SaveReader.MAX_COUNT)
	var saved_levels := SaveReader.dictionary(data, "upgrades")
	if data.has("upgrade_max"):
		upgrades.set_levels(saved_levels)
	else:
		upgrades.set_old_levels(saved_levels)
	collection.apply_save(SaveReader.dictionary(data, "collection"), data.get("has_new") is bool and data["has_new"])
	achievements.set_done(SaveReader.strings(data, "achievements"))
	fishing_seconds = SaveReader.number(data, "fishing_seconds", 0.0, SaveReader.MAX_COUNT)
	var saved_scenes := SaveReader.dictionary(data, "scenes")
	unlocked_scenes = _with_first(SaveReader.strings(saved_scenes, "unlocked").filter(
			func(id: String) -> bool: return not find_scene(id).is_empty()), FIRST_SCENE)
	current_scene = _pick_owned(saved_scenes.get("current"), unlocked_scenes)
	junk.use_kinds_of(current_scene)
	var skins := SaveReader.dictionary(data, "skins")
	wardrobe.apply_save(skins)
	_give_scene_outfits()
	# 讀檔前還沒有送的衣服，正在穿的要再換一次
	wardrobe.use("hero", str(SaveReader.dictionary(skins, "hero").get("using")))
	coins = mini(coins + wardrobe.refund_for(skins), SaveReader.MAX_COUNT)
	looks.apply_save(SaveReader.dictionary(data, "looks"))
	supplies.apply_save(SaveReader.dictionary(data, "supplies"))
	has_auto_fishing = data.get("auto_fishing") is bool and data["auto_fishing"]
	_apply_upgrades()


## 一開始就有的那個一定要在，而且排第一。
static func _with_first(ids: Array[String], first: String) -> Array[String]:
	ids.erase(first)
	ids.push_front(first)
	return ids


## 正在用的必須是已擁有的，否則換回第一個。
static func _pick_owned(id: Variant, owned: Array[String]) -> String:
	return id if id is String and id in owned else owned[0]


func _check_achievements() -> void:
	for item: Dictionary in achievements.collect_new(self):
		coins += int(item["reward"])
		achievement_done.emit(item)


func _apply_upgrades() -> void:
	junk.magnet_range = upgrades.value("range") * RANGE_PIXELS
	net.seconds = upgrades.value("net_speed")
	for item: Dictionary in supplies.items:
		supplies.set_capacity(item["id"], upgrades.value(item["param"]))
	var spawn_seconds := _base_spawn_seconds
	# 沒飼料時回到沒有餵食器的速度
	if is_unlocked("feeder") and not supplies.is_empty("feeder"):
		spawn_seconds *= upgrades.value("feed") / 100.0
	for each: FishPond in _ponds.values():
		each.spawn_seconds = spawn_seconds


func _on_junk_collected(kind: Dictionary, at: Vector2) -> void:
	var amount := int(kind["coins"])
	coins += amount
	coins_gained.emit(amount, at)
	collection.record(Collection.JUNK, kind["id"])
	_check_achievements()
