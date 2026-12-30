class_name Wardrobe
extends RefCounted
## 換裝：每一類（人物、小木屋、設備）各自記得擁有哪些外觀、正在用哪一個。
## 外觀只影響畫面。金幣的判斷在 GameState。

const FIRST := "default"

## 每一類的資料，順序就是介面上的順序
var slots: Array

## 已經拿掉的外觀和當時的價格，舊存檔買過的要退錢
var _refunds: Dictionary
var _owned := {}
var _using := {}


func _init(config: Dictionary) -> void:
	slots = config["slots"]
	_refunds = config["refunds"]
	for slot: Dictionary in slots:
		_owned[slot["id"]] = [FIRST] as Array[String]
		_using[slot["id"]] = FIRST


## 找不到時回傳空的 Dictionary。
func find_slot(slot_id: String) -> Dictionary:
	for slot: Dictionary in slots:
		if slot["id"] == slot_id:
			return slot
	return {}


## 找不到時回傳空的 Dictionary。
func find_item(slot_id: String, item_id: String) -> Dictionary:
	for item: Dictionary in find_slot(slot_id).get("items", []):
		if item["id"] == item_id:
			return item
	return {}


func is_owned(slot_id: String, item_id: String) -> bool:
	return item_id in _owned[slot_id]


func using(slot_id: String) -> String:
	return _using[slot_id]


func add(slot_id: String, item_id: String) -> void:
	if not is_owned(slot_id, item_id):
		_owned[slot_id].append(item_id)


## 換上已擁有的外觀。沒擁有時不做事，回傳 false。
func use(slot_id: String, item_id: String) -> bool:
	if not is_owned(slot_id, item_id) or find_item(slot_id, item_id).is_empty():
		return false
	_using[slot_id] = item_id
	return true


func to_save() -> Dictionary:
	var result := {}
	for id: String in _owned:
		result[id] = {"owned": _owned[id].duplicate(), "using": _using[id]}
	return result


## 這份存檔買過、但現在已經拿掉的外觀，總共要退多少金幣。
## 存檔時不會再寫入這些外觀，所以只會退一次。
func refund_for(data: Dictionary) -> int:
	var total := 0
	for slot_id: String in _refunds:
		for item_id in SaveReader.strings(SaveReader.dictionary(data, slot_id), "owned"):
			total += int(_refunds[slot_id].get(item_id, 0))
	return total


## 不認得的外觀留在「已擁有」裡，但不能穿，換回預設的。
func apply_save(data: Dictionary) -> void:
	for id: String in _owned:
		var saved := SaveReader.dictionary(data, id)
		_owned[id] = [FIRST] as Array[String]
		for item_id in SaveReader.strings(saved, "owned"):
			add(id, item_id)
		_using[id] = FIRST
		if saved.get("using") is String:
			use(id, saved["using"])
