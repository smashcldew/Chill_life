class_name AutoNet
extends RefCounted
## 自動撈網的計時。時間到了但水裡沒有魚時會等著，一有魚就抓。

var seconds := 0.0

var _rng: RandomNumberGenerator
var _time := 0.0


func _init(rng: RandomNumberGenerator) -> void:
	_rng = rng


## 回傳這次要抓的魚，沒有就回傳 null。
func advance(delta: float, pond: FishPond) -> Fish:
	_time += delta
	if _time < seconds:
		return null
	# 還沒游進畫面的魚不抓
	var candidates := pond.fishes.filter(pond.is_on_screen)
	if candidates.is_empty():
		_time = seconds
		return null
	_time = minf(_time - seconds, delta)
	return candidates[_rng.randi_range(0, candidates.size() - 1)]
