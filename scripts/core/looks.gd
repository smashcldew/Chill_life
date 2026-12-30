class_name Looks
extends RefCounted
## 人物的長相：臉型、膚色、眼睛、瞳色、眉毛、嘴巴、臉部、髮型、髮色，還有要不要戴衣服附的帽子。
## 全部免費，只影響畫面。每個存檔各自記住。

## 只能從清單裡選的項目
const PARTS: Array[String] = ["head", "skin_color", "eyes", "eye_color", "brows", "mouth", "face", "hair", "hair_color"]
const COLOR_PARTS: Array[String] = ["hair_color", "skin_color", "eye_color"]

## 圖層順序、選項和換色表
var config: Dictionary
var show_hat := true

var _chosen := {}


func _init(new_config: Dictionary) -> void:
	config = new_config
	reset()


func reset() -> void:
	apply_save({})


func items(part: String) -> Array:
	return config[part]["items"] if part in COLOR_PARTS else config[part]


func chosen(part: String) -> String:
	return _chosen[part]


func chosen_index(part: String) -> int:
	return _index_of(part, _chosen[part])


func choose(part: String, index: int) -> void:
	_chosen[part] = items(part)[index]["id"]


## 換成下一個（step 是 1）或上一個（-1），到底了就繞回另一頭。
func step(part: String, amount: int) -> void:
	choose(part, posmod(chosen_index(part) + amount, items(part).size()))


## 長相全部隨機，帽子開關不變。
func shuffle(rng: RandomNumberGenerator) -> void:
	for part in PARTS:
		choose(part, rng.randi_range(0, items(part).size() - 1))


## 長相一樣時文字就一樣，用來判斷圖要不要重畫。
func key() -> String:
	return "%s %s" % ["/".join(_chosen.values()), show_hat]


func to_save() -> Dictionary:
	var result := _chosen.duplicate()
	result["show_hat"] = show_hat
	return result


## 沒有或不認得的項目用預設的。
func apply_save(data: Dictionary) -> void:
	for part in PARTS:
		var id: Variant = data.get(part)
		_chosen[part] = id if id is String and _index_of(part, id) >= 0 else config["default"][part]
	var hat: Variant = data.get("show_hat")
	show_hat = hat if hat is bool else config["default"]["show_hat"]


func _index_of(part: String, id: String) -> int:
	var list := items(part)
	for i in list.size():
		if list[i]["id"] == id:
			return i
	return -1
