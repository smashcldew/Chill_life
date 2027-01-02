class_name Collection
extends RefCounted
## 圖鑑：每種魚和垃圾拿過幾個。拿到第一個就算解鎖。

const FISH := "fish"
const JUNK := "junk"

## 每一類的所有種類，順序就是圖鑑上的順序
var kinds := {}
## 有新解鎖，而且還沒打開圖鑑看過
var has_new := false

var _counts := {FISH: {}, JUNK: {}}


func _init(fish_kinds: Array, junk_kinds: Array) -> void:
	kinds = {FISH: fish_kinds, JUNK: junk_kinds}


func record(group: String, id: String) -> void:
	var counts: Dictionary = _counts[group]
	if not counts.has(id):
		has_new = true
	counts[id] = count(group, id) + 1


func count(group: String, id: String) -> int:
	return _counts[group].get(id, 0)


func total(group: String) -> int:
	var sum := 0
	for amount: int in _counts[group].values():
		sum += amount
	return sum


## 有給 scene 時只算那個場景的。
func unlocked_kinds(group: String, scene := "") -> int:
	var unlocked := 0
	for kind: Dictionary in kinds_in(group, scene):
		if count(group, kind["id"]) > 0:
			unlocked += 1
	return unlocked


func kinds_in(group: String, scene := "") -> Array:
	if scene == "":
		return kinds[group]
	return kinds[group].filter(func(kind: Dictionary) -> bool: return kind["scene"] == scene)


func to_save() -> Dictionary:
	return _counts.duplicate(true)


func apply_save(data: Dictionary, is_new: bool) -> void:
	has_new = is_new
	for group: String in _counts:
		_counts[group] = {}
		var saved := SaveReader.dictionary(data, group)
		for id: Variant in saved:
			var amount := SaveReader.integer(saved, id, 0, SaveReader.MAX_COUNT) if id is String else 0
			if amount > 0:
				_counts[group][id] = amount


func mark_seen() -> void:
	has_new = false
