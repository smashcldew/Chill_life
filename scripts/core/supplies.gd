class_name Supplies
extends RefCounted
## 飼料量和撈網的耐久：會慢慢用完，花金幣補滿，也可以買「自動補充」。金幣和解鎖的判斷在 GameState。

## 飼料槽的樣子
enum Fill { EMPTY, LOW, HALF, FULL }

## 剩下的比例高於這個數字時，看起來是全滿、半滿
const FULL_ABOVE := 0.66
const HALF_ABOVE := 0.25
## 用掉不到這麼多時還不能補
const MIN_USED := 0.01

## 順序就是資料檔的順序
var items: Array
## 用完後過了幾秒才自動補，破網的動畫才看得到
var replace_seconds: float
## 容量升到幾級才能買自動補充
var auto_level: int

## 全滿時可以用幾秒，由升級決定
var _capacity := {}
## 剩下的比例，1 是全滿，0 是用完
var _amounts := {}
var _auto := {}
## 用完之後過了幾秒
var _empty_time := {}


func _init(config: Dictionary) -> void:
	items = config["items"]
	replace_seconds = config["replace_seconds"]
	auto_level = int(config["auto_level"])
	for item: Dictionary in items:
		_amounts[item["id"]] = 1.0
		_auto[item["id"]] = false
		_empty_time[item["id"]] = 0.0


## 套用容量的升級。
func set_capacity(id: String, seconds: float) -> void:
	_capacity[id] = seconds


func find(id: String) -> Dictionary:
	for item: Dictionary in items:
		if item["id"] == id:
			return item
	return {}


func amount(id: String) -> float:
	return _amounts[id]


func is_empty(id: String) -> bool:
	return _amounts[id] <= 0.0


func empty_seconds(id: String) -> float:
	return _empty_time[id]


func is_auto(id: String) -> bool:
	return _auto[id]


func enable_auto(id: String) -> void:
	_auto[id] = true


## 用掉 seconds 秒的份量。剛好在這次用完時回傳 true。
func use(id: String, seconds: float) -> bool:
	if is_empty(id):
		return false
	_amounts[id] = maxf(0.0, _amounts[id] - seconds / total_seconds(id))
	_empty_time[id] = 0.0
	return is_empty(id)


func advance(delta: float) -> void:
	for id: String in _amounts:
		if is_empty(id):
			_empty_time[id] += delta


## 該自動補了：已經用完，而且過了一下子。
func is_due(id: String) -> bool:
	return is_auto(id) and is_empty(id) and _empty_time[id] >= replace_seconds


func refill(id: String) -> void:
	_amounts[id] = 1.0
	_empty_time[id] = 0.0


func total_seconds(id: String) -> float:
	return _capacity[id]


func seconds_left(id: String) -> float:
	return amount(id) * total_seconds(id)


func needs_refill(id: String) -> bool:
	return 1.0 - amount(id) >= MIN_USED


## 補滿的花費：用掉多少付多少，至少 1 金幣。
func price(id: String) -> int:
	return maxi(1, ceili(float(find(id)["price"]) * (1.0 - amount(id)) - 0.001))


func fill(id: String) -> Fill:
	var now := amount(id)
	if now <= 0.0:
		return Fill.EMPTY
	if now > FULL_ABOVE:
		return Fill.FULL
	return Fill.HALF if now > HALF_ABOVE else Fill.LOW


func to_save() -> Dictionary:
	return {"amounts": _amounts.duplicate(), "auto": _auto.keys().filter(is_auto)}


## 舊存檔沒有這個欄位時是全滿。
func apply_save(data: Dictionary) -> void:
	var amounts := SaveReader.dictionary(data, "amounts")
	var auto := SaveReader.strings(data, "auto")
	for id: String in _amounts:
		var saved: Variant = amounts.get(id)
		var is_number := (saved is float or saved is int) and not is_nan(saved)
		_amounts[id] = clampf(saved, 0.0, 1.0) if is_number else 1.0
		# 讀檔時就是用完的，不用再播一次動畫
		_empty_time[id] = replace_seconds
		_auto[id] = id in auto


## 剩下的時間，例如「1時20分」、「8分」、「45秒」。
static func time_text(seconds: float) -> String:
	if seconds < 60.0:
		return "%d秒" % ceili(seconds)
	var minutes := ceili(seconds / 60.0)
	if minutes < 60:
		return "%d分" % minutes
	return "%d時%d分" % [minutes / 60, minutes % 60]
