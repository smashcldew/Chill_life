class_name Upgrades
extends RefCounted
## 設備參數的等級、數值和花費。金幣和解鎖的判斷在 GameState。

const STAGES := 4
## 以前的存檔沒有記上限，那時最高是 10 級
const OLD_MAX_LEVEL := 10

## 設備資料，順序就是介面上的順序
var equipment: Array

var _costs: Array
var _params := {}
var _levels := {}


func _init(config: Dictionary) -> void:
	equipment = config["equipment"]
	_costs = config["costs"]
	for item: Dictionary in equipment:
		for param: Dictionary in item["params"]:
			_params[param["id"]] = param
			_levels[param["id"]] = 1


func level(param_id: String) -> int:
	return _levels[param_id]


func max_level(param_id: String) -> int:
	return _params[param_id]["values"].size()


func is_max(param_id: String) -> bool:
	return level(param_id) >= max_level(param_id)


func value(param_id: String) -> float:
	return _params[param_id]["values"][level(param_id) - 1]


## 下一級的數值。已滿級時不可呼叫。
func next_value(param_id: String) -> float:
	return _params[param_id]["values"][level(param_id)]


## 升下一級的花費。已滿級時不可呼叫。
func cost(param_id: String) -> int:
	return int(_costs[level(param_id) - 1])


func param_count() -> int:
	return _params.size()


## 有幾項升級已經滿級。
func maxed_count() -> int:
	return _params.keys().filter(is_max).size()


func levels() -> Dictionary:
	return _levels.duplicate()


func set_levels(saved: Dictionary) -> void:
	for id: String in _levels:
		_levels[id] = SaveReader.integer(saved, id, 1, max_level(id))


## 讀舊存檔：上限 10 級時存的等級，換成現在效果一樣或更好的等級。
func set_old_levels(saved: Dictionary) -> void:
	for id: String in _levels:
		var old := SaveReader.integer(saved, id, 1, OLD_MAX_LEVEL)
		_levels[id] = ceili((old - 1) * float(max_level(id) - 1) / (OLD_MAX_LEVEL - 1)) + 1


func raise(param_id: String) -> void:
	if not is_max(param_id):
		_levels[param_id] += 1


## 外觀階段 1 到 4：Lv1、Lv8、Lv14、Lv20 各換一次。看設備的第一個參數。
func stage(item: Dictionary) -> int:
	var first: Dictionary = item["params"][0]
	return (level(first["id"]) - 1) * (STAGES - 1) / (max_level(first["id"]) - 1) + 1


func find_equipment(id: String) -> Dictionary:
	for item: Dictionary in equipment:
		if item["id"] == id:
			return item
	return {}


func find_param(param_id: String) -> Dictionary:
	return _params[param_id]


func equipment_of(param_id: String) -> Dictionary:
	for item: Dictionary in equipment:
		for param: Dictionary in item["params"]:
			if param["id"] == param_id:
				return item
	return {}


static func format_value(amount: float, format: String) -> String:
	match format:
		"percent":
			return "%d%%" % roundi(amount)
		"time":
			var seconds := roundi(amount)
			if seconds < 60:
				return "%d秒" % seconds
			if seconds % 60 == 0:
				return "%d分" % (seconds / 60)
			return "%d分%d秒" % [seconds / 60, seconds % 60]
	return "%d" % roundi(amount)
