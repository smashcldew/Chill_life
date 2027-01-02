class_name Achievements
extends RefCounted
## 成就的進度和達成紀錄。獎勵由 GameState 發。

## 成就資料，順序就是介面上的順序
var items: Array

var _done := {}


func _init(config: Dictionary) -> void:
	items = config["items"]


func is_done(id: String) -> bool:
	return _done.has(id)


func done_ids() -> Array:
	return _done.keys()


func set_done(ids: Array[String]) -> void:
	_done = {}
	for id in ids:
		_done[id] = true


## 找出這次剛達成的成就並記錄下來，每個只會回傳一次。
func collect_new(state: GameState) -> Array:
	var reached := items.filter(func(item: Dictionary) -> bool:
		return not is_done(item["id"]) and current(item, state) >= target(item, state))
	for item: Dictionary in reached:
		_done[item["id"]] = true
	return reached


## 目前的進度，最多顯示到目標。
func current(item: Dictionary, state: GameState) -> int:
	return mini(_amount(item, state), target(item, state))


## 沒寫 target 的成就，目標是「全部」。
func target(item: Dictionary, state: GameState) -> int:
	if item.has("target"):
		return int(item["target"])
	match item["type"]:
		"fish_kinds":
			return state.collection.kinds_in(Collection.FISH, item.get("scene", "")).size()
		"junk_kinds":
			return state.collection.kinds_in(Collection.JUNK, item.get("scene", "")).size()
	return state.upgrades.param_count()


func _amount(item: Dictionary, state: GameState) -> int:
	match item["type"]:
		"fish":
			return state.collection.total(Collection.FISH)
		"junk":
			return state.collection.total(Collection.JUNK)
		"fish_kinds":
			return state.collection.unlocked_kinds(Collection.FISH, item.get("scene", ""))
		"junk_kinds":
			return state.collection.unlocked_kinds(Collection.JUNK, item.get("scene", ""))
		"level":
			return state.progress.level
		"max_params":
			return state.upgrades.maxed_count()
		"fishing_minutes":
			return int(state.fishing_seconds / 60.0)
	push_error("不認識的成就類型：%s" % item["type"])
	return 0
