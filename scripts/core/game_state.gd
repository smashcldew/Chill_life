class_name GameState
extends RefCounted
## 整個遊戲的狀態。畫面只讀取它，並透過它的方法改變遊戲。

signal xp_gained(amount: int, at: Vector2)
signal leveled_up(level: int)
signal coins_gained(amount: int, at: Vector2)

var hero: HeroLogic
var pond: FishPond
var junk: JunkField
var progress: PlayerProgress
var coins := 0

var _focus_seconds: Array


func _init(rng: RandomNumberGenerator) -> void:
	var magnet: Dictionary = GameData.load_file("upgrades.json")["magnet"]
	_focus_seconds = magnet["focus_seconds"]
	hero = HeroLogic.new(GameData.load_file("hero.json"), rng)
	pond = FishPond.new(GameData.load_file("fish.json"), rng)
	junk = JunkField.new(GameData.load_file("junk.json"), rng)
	# 吸引範圍升級在 P4 做，目前固定用 Lv1
	junk.magnet_range = magnet["range_pixels"][0]
	junk.collected.connect(_on_junk_collected)
	progress = PlayerProgress.new(GameData.load_file("levels.json"))


func advance(delta: float) -> void:
	hero.advance(delta)
	pond.advance(delta)
	junk.advance(delta, hero.is_magnet_ready(), hero.magnet_center())
	hero.line_busy = junk.is_catching()


func start_fishing() -> bool:
	# 集中力升級在 P4 做，目前固定用 Lv1
	return hero.start_fishing(_focus_seconds[0])


## 抓一條魚換成經驗值。at 是經驗值小字出現的位置。
func catch_fish(fish: Fish, at: Vector2) -> bool:
	if not pond.remove(fish):
		return false
	var amount := int(fish.kind["xp"])
	var gained_levels := progress.add_xp(amount)
	xp_gained.emit(amount, at)
	if gained_levels > 0:
		leveled_up.emit(progress.level)
	return true


func _on_junk_collected(kind: Dictionary, at: Vector2) -> void:
	var amount := int(kind["coins"])
	coins += amount
	coins_gained.emit(amount, at)
