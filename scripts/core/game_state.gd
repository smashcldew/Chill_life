class_name GameState
extends RefCounted
## 整個遊戲的狀態。畫面只讀取它，並透過它的方法改變遊戲。

signal xp_gained(amount: int, at: Vector2)
signal leveled_up(level: int)
signal coins_gained(amount: int, at: Vector2)
signal equipment_unlocked(item: Dictionary)
signal net_caught(fish: Fish)

## 撈到的魚游去的位置，也是經驗值小字出現的位置
const NET_POS := Vector2(196, 84)

var hero: HeroLogic
var pond: FishPond
var junk: JunkField
var progress: PlayerProgress
var upgrades: Upgrades
var net: AutoNet
var coins := 0

var _base_spawn_seconds := 0.0


func _init(rng: RandomNumberGenerator) -> void:
	hero = HeroLogic.new(GameData.load_file("hero.json"), rng)
	pond = FishPond.new(GameData.load_file("fish.json"), rng)
	junk = JunkField.new(GameData.load_file("junk.json"), rng)
	junk.collected.connect(_on_junk_collected)
	progress = PlayerProgress.new(GameData.load_file("levels.json"))
	upgrades = Upgrades.new(GameData.load_file("upgrades.json"))
	net = AutoNet.new(rng)
	_base_spawn_seconds = pond.spawn_seconds
	_apply_upgrades()


func advance(delta: float) -> void:
	hero.advance(delta)
	pond.advance(delta)
	junk.advance(delta, hero.is_magnet_ready(), hero.magnet_center())
	hero.line_busy = junk.is_catching()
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
	if progress.level > old_level:
		_apply_upgrades()
		leveled_up.emit(progress.level)
		for item: Dictionary in upgrades.equipment:
			if item["unlock_level"] > old_level and item["unlock_level"] <= progress.level:
				equipment_unlocked.emit(item)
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
	return true


## 直接指定等級和金幣。
func set_progress(level: int, new_coins: int) -> void:
	progress.level = level
	progress.xp = 0
	coins = new_coins
	_apply_upgrades()


func _apply_upgrades() -> void:
	junk.magnet_range = upgrades.value("range")
	net.seconds = upgrades.value("net_speed")
	pond.spawn_seconds = _base_spawn_seconds
	if is_unlocked("feeder"):
		pond.spawn_seconds *= upgrades.value("feed") / 100.0


func _on_junk_collected(kind: Dictionary, at: Vector2) -> void:
	var amount := int(kind["coins"])
	coins += amount
	coins_gained.emit(amount, at)
