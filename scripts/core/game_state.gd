class_name GameState
extends RefCounted
## 整個遊戲的狀態。畫面只讀取它，並透過它的方法改變遊戲。

signal xp_gained(amount: int, at: Vector2)
signal leveled_up(level: int)
signal coins_gained(amount: int, at: Vector2)
signal equipment_unlocked(item: Dictionary)
signal net_caught(fish: Fish)
signal achievement_done(item: Dictionary)

## 撈到的魚游去的位置，也是經驗值小字出現的位置
## 撈網的網子中間，泡在水面下
const NET_POS := Vector2(400, 202)
## 升級表的範圍 1 格等於畫面上幾個像素
const RANGE_PIXELS := 2.0
const FIRST_SCENE := "lake"

var hero: HeroLogic
var pond: FishPond
var junk: JunkField
var progress: PlayerProgress
var upgrades: Upgrades
var net: AutoNet
var collection: Collection
var achievements: Achievements
var wardrobe: Wardrobe
var looks: Looks
var coins := 0
## 累計釣魚的秒數，成就會用到
var fishing_seconds := 0.0
## 場景（P8）還沒做，先存著，之後舊存檔才能直接用
var unlocked_scenes: Array[String] = [FIRST_SCENE]
var current_scene := FIRST_SCENE

var _base_spawn_seconds := 0.0


func _init(rng: RandomNumberGenerator) -> void:
	hero = HeroLogic.new(GameData.load_file("hero.json"), rng)
	var fish_config := GameData.load_file("fish.json")
	var junk_config := GameData.load_file("junk.json")
	pond = FishPond.new(fish_config, rng)
	junk = JunkField.new(junk_config, rng)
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
	_base_spawn_seconds = pond.spawn_seconds
	_apply_upgrades()


func advance(delta: float) -> void:
	if hero.state == HeroLogic.State.FISHING:
		var minutes := int(fishing_seconds / 60.0)
		fishing_seconds += minf(delta, hero.focus_left)
		if int(fishing_seconds / 60.0) > minutes:
			_check_achievements()
	hero.advance(delta)
	pond.advance(delta)
	junk.advance(delta, hero.is_magnet_ready(), hero.magnet_center())
	hero.line_busy = junk.is_catching()
	hero.is_hauling = junk.is_reeling()
	hero.toss_time = junk.toss_time
	if hero.state != HeroLogic.State.FISHING and not hero.line_busy and junk.lift > 0.0:
		hero.keep_reeling_from(junk.lift)
		junk.lift = 0.0
	hero.lift = junk.lift
	if is_unlocked("net"):
		var fish := net.advance(delta, pond)
		if fish != null:
			net_caught.emit(fish)
			catch_fish(fish, NET_POS)


func start_fishing() -> bool:
	return hero.start_fishing(upgrades.value("focus"))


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
	_check_achievements()
	return true


func is_unlocked(equipment_id: String) -> bool:
	return progress.level >= upgrades.find_equipment(equipment_id)["unlock_level"]


func can_buy(param_id: String) -> bool:
	return is_unlocked(upgrades.equipment_of(param_id)["id"]) \
			and not upgrades.is_max(param_id) and coins >= upgrades.cost(param_id)


## 花金幣升一級，馬上生效。條件不足時不做事，回傳 false。
func buy_upgrade(param_id: String) -> bool:
	if not can_buy(param_id):
		return false
	coins -= upgrades.cost(param_id)
	var old_focus := upgrades.value("focus")
	upgrades.raise(param_id)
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
	return not item.is_empty() and progress.level >= skin_unlock_level(slot_id) \
			and not wardrobe.is_owned(slot_id, item_id) and coins >= int(item["price"])


## 花金幣買外觀，買了直接換上。條件不足時不做事，回傳 false。
func buy_skin(slot_id: String, item_id: String) -> bool:
	if not can_buy_skin(slot_id, item_id):
		return false
	coins -= int(wardrobe.find_item(slot_id, item_id)["price"])
	wardrobe.add(slot_id, item_id)
	return wardrobe.use(slot_id, item_id)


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
		"collection": collection.to_save(),
		"has_new": collection.has_new,
		"achievements": achievements.done_ids(),
		"fishing_seconds": fishing_seconds,
		"scenes": {"unlocked": unlocked_scenes, "current": current_scene},
		"skins": wardrobe.to_save(),
		"looks": looks.to_save(),
	}


func apply_save(data: Dictionary) -> void:
	progress.level = SaveReader.integer(data, "level", 1, SaveReader.MAX_LEVEL)
	progress.xp = SaveReader.integer(data, "xp", 0, progress.xp_needed(progress.level) - 1)
	coins = SaveReader.integer(data, "coins", 0, SaveReader.MAX_COUNT)
	upgrades.set_levels(SaveReader.dictionary(data, "upgrades"))
	collection.apply_save(SaveReader.dictionary(data, "collection"), data.get("has_new") is bool and data["has_new"])
	achievements.set_done(SaveReader.strings(data, "achievements"))
	fishing_seconds = SaveReader.number(data, "fishing_seconds", 0.0, SaveReader.MAX_COUNT)
	var scenes := SaveReader.dictionary(data, "scenes")
	unlocked_scenes = _with_first(SaveReader.strings(scenes, "unlocked"), FIRST_SCENE)
	current_scene = _pick_owned(scenes.get("current"), unlocked_scenes)
	var skins := SaveReader.dictionary(data, "skins")
	wardrobe.apply_save(skins)
	coins = mini(coins + wardrobe.refund_for(skins), SaveReader.MAX_COUNT)
	looks.apply_save(SaveReader.dictionary(data, "looks"))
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
	pond.spawn_seconds = _base_spawn_seconds
	if is_unlocked("feeder"):
		pond.spawn_seconds *= upgrades.value("feed") / 100.0


func _on_junk_collected(kind: Dictionary, at: Vector2) -> void:
	var amount := int(kind["coins"])
	coins += amount
	coins_gained.emit(amount, at)
	collection.record(Collection.JUNK, kind["id"])
	_check_achievements()
