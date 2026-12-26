class_name UpgradePage
extends MenuPage
## 升級：上排切換設備，左邊是預覽，右邊是各參數的升級按鈕。

const ROW_SIZE := Vector2(144, 54)
const COIN: Texture2D = preload("res://assets/sprites/coin.png")

var _selected := 0
var _tabs: Array[Button] = []
var _coins: Label
var _preview: EquipmentPreview
var _lock_label: Label
var _rows: Array[Dictionary] = []


func _build() -> void:
	for i in state.upgrades.equipment.size():
		var tab := add_button(self, Rect2(6 + i * 46, 25, 44, 15), _select.bind(i),
				state.upgrades.equipment[i]["name"])
		tab.toggle_mode = true
		_tabs.append(tab)
	add_picture(self, Rect2(188, 26, 13, 13)).texture = COIN
	_coins = add_label(self, Rect2(203, 25, 34, 15))

	var frame := add_box(self, Rect2(6, 44, 80, 110))
	_preview = EquipmentPreview.new()
	_preview.state = state
	_preview.clip_contents = true
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_preview)
	_preview.position = Vector2.ONE
	_preview.size = frame.size - Vector2(2, 2)

	_lock_label = add_label(self, Rect2(90, 44, 144, 54), 12, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		var box := add_box(self, Rect2(Vector2(90, 44 + i * 56), ROW_SIZE))
		_rows.append({
			"box": box,
			"name": add_label(box, Rect2(6, 2, 80, 16), 11),
			"level": add_label(box, Rect2(80, 2, 58, 16), 11, HORIZONTAL_ALIGNMENT_RIGHT),
			"values": add_label(box, Rect2(6, 18, 132, 15)),
			"buy": add_button(box, Rect2(6, 35, 132, 15), _buy.bind(i)),
		})
	_select(0)


func update_view() -> void:
	var upgrades := state.upgrades
	var item: Dictionary = upgrades.equipment[_selected]
	var unlocked := state.is_unlocked(item["id"])
	_coins.text = "%d" % state.coins
	_preview.equipment_id = item["id"]
	_preview.queue_redraw()
	_lock_label.visible = not unlocked
	_lock_label.text = "Lv.%d 解鎖" % item["unlock_level"]
	for i in _rows.size():
		var row := _rows[i]
		row["box"].visible = unlocked and i < item["params"].size()
		if row["box"].visible:
			_update_row(row, item["params"][i])


func _update_row(row: Dictionary, param: Dictionary) -> void:
	var upgrades := state.upgrades
	var id: String = param["id"]
	var now := Upgrades.format_value(upgrades.value(id), param["format"])
	row["name"].text = param["name"]
	row["level"].text = "Lv.%d" % upgrades.level(id)
	if upgrades.is_max(id):
		row["values"].text = now
		row["buy"].text = "已滿級"
	else:
		row["values"].text = "%s→%s" % [now, Upgrades.format_value(upgrades.next_value(id), param["format"])]
		row["buy"].text = "%d 金幣" % upgrades.cost(id)
	row["buy"].disabled = not state.can_buy(id)


func _select(index: int) -> void:
	_selected = index
	select_tab(_tabs, index)


func _buy(row_index: int) -> void:
	state.buy_upgrade(state.upgrades.equipment[_selected]["params"][row_index]["id"])
