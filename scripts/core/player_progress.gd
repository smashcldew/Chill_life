class_name PlayerProgress
extends RefCounted
## 等級和經驗值。等級沒有上限。

var level := 1
## 目前等級已累積的經驗值
var xp := 0

var _config: Dictionary


func _init(config: Dictionary) -> void:
	_config = config


func xp_needed(for_level: int) -> int:
	var step: float = _config["xp_round_to"]
	return roundi(_config["xp_base"] * pow(for_level, _config["xp_exponent"]) / step) * int(step)


func xp_ratio() -> float:
	return float(xp) / xp_needed(level)


## 回傳這次升了幾級。
func add_xp(amount: int) -> int:
	var before := level
	xp += amount
	while xp >= xp_needed(level):
		xp -= xp_needed(level)
		level += 1
	return level - before
