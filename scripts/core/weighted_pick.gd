class_name WeightedPick
extends RefCounted
## 依每筆資料的 weight 隨機挑一筆。魚和垃圾共用。


static func pick(kinds: Array, rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for kind: Dictionary in kinds:
		total += kind["weight"]
	var roll := rng.randf() * total
	for kind: Dictionary in kinds:
		roll -= kind["weight"]
		if roll < 0.0:
			return kind
	return kinds[-1]
