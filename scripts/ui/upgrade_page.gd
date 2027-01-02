class_name UpgradePage
extends MenuPage
## 升級：上排切換設備，左邊是預覽，右邊是各參數的升級按鈕。

## 兩格升級，第三格是自動釣魚或補充
const ROW_SIZE := Vector2(288, 70)
const ROW_STEP := 75
const COIN: Texture2D = preload("res://assets/sprites/coin.png")

## 場景的水面，預覽圖要用同一片
var water: WaterSurface
## 雲和樹動到第幾秒，預覽圖才會和場景同步
var backdrop_seconds := 0.0

var _selected := 0
var _tabs: Array[Button] = []
var _coins: Label
var _preview: EquipmentPreview
var _lock_label: Label
var _rows: Array[Dictionary] = []
## 飼料量或撈網耐久的那一格
var _supply := {}
## 磁鐵那一頁的自動釣魚，解鎖後變成縮短休息時間的升級
var _auto_fishing := {}


func _build() -> void:
	for i in state.upgrades.equipment.size():
		var tab := add_button(self, Rect2(12 + i * 92, 50, 88, 30), _select.bind(i),
				state.upgrades.equipment[i]["name"])
		tab.toggle_mode = true
		_tabs.append(tab)
	add_picture(self, Rect2(376, 52, 26, 26)).texture = COIN
	_coins = add_label(self, Rect2(406, 50, 68, 30))

	var frame := add_box(self, Rect2(12, 88, 160, 220))
	_preview = EquipmentPreview.new()
	_preview.state = state
	_preview.water = water
	_preview.clip_contents = true
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_preview)
	_preview.position = Vector2(2, 2)
	_preview.size = frame.size - Vector2(4, 4)

	_lock_label = add_label(self, Rect2(180, 88, 288, 108), 24, HORIZONTAL_ALIGNMENT_CENTER)
	for i in 2:
		var row := add_box(self, Rect2(Vector2(180, 88 + ROW_STEP * i), ROW_SIZE))
		_rows.append({
			"box": row,
			"name": add_label(row, Rect2(12, 4, 160, 28), 22),
			"level": add_label(row, Rect2(160, 4, 116, 28), 22, HORIZONTAL_ALIGNMENT_RIGHT),
			"values": add_label(row, Rect2(12, 34, 162, 32), 18),
			"buy": add_button(row, Rect2(176, 36, 100, 28), _buy.bind(i), "", 18),
		})
	var last_rect := Rect2(Vector2(180, 88 + ROW_STEP * 2), ROW_SIZE)
	var auto_box := add_box(self, last_rect)
	_auto_fishing = {
		"box": auto_box,
		"name": add_label(auto_box, Rect2(12, 4, 160, 28), 22),
		"level": add_label(auto_box, Rect2(160, 4, 116, 28), 22, HORIZONTAL_ALIGNMENT_RIGHT),
		"values": add_label(auto_box, Rect2(12, 34, 162, 32), 18),
		"buy": add_button(auto_box, Rect2(176, 36, 100, 28), _buy_auto_fishing, "", 18),
	}
	var box := add_box(self, last_rect)
	_supply = {
		"box": box,
		"name": add_label(box, Rect2(12, 4, 104, 28), 18),
		"bar": ProgressStrip.add_to(box, Rect2(120, 11, 72, 14)),
		"left": add_label(box, Rect2(196, 4, 80, 28), 16, HORIZONTAL_ALIGNMENT_RIGHT),
		"refill": add_button(box, Rect2(12, 36, 128, 28), _refill, "", 18),
		"auto": add_button(box, Rect2(148, 36, 128, 28), _buy_auto, "", 18),
	}
	_select(0)


func update_view() -> void:
	var upgrades := state.upgrades
	var item: Dictionary = upgrades.equipment[_selected]
	var unlocked := state.is_unlocked(item["id"])
	_coins.text = "%d" % state.coins
	_preview.equipment_id = item["id"]
	_preview.update_view(backdrop_seconds)
	_lock_label.visible = not unlocked
	_lock_label.text = "Lv.%d 解鎖" % item["unlock_level"]
	for i in _rows.size():
		var row := _rows[i]
		row["box"].visible = unlocked and i < item["params"].size()
		if row["box"].visible:
			_update_row(row, item["params"][i])
	_update_supply(item["id"], unlocked)
	_auto_fishing["box"].visible = item["id"] == "magnet"
	if _auto_fishing["box"].visible:
		_update_auto_fishing()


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


## 按鈕不能先變灰再變回來，就算在同一格畫面也會讓正在按的動作取消。
func _update_auto_fishing() -> void:
	if state.has_auto_fishing:
		_update_row(_auto_fishing, state.upgrades.find_param(GameState.AUTO_REST))
		return
	_auto_fishing["name"].text = "自動釣魚"
	_auto_fishing["level"].text = ""
	_auto_fishing["values"].text = "休息後自己去釣"
	_auto_fishing["buy"].text = "%d 金幣" % state.auto_fishing_price
	_auto_fishing["buy"].disabled = not state.can_buy_auto_fishing()


func _update_supply(id: String, unlocked: bool) -> void:
	var supplies := state.supplies
	var item := supplies.find(id)
	_supply["box"].visible = unlocked and not item.is_empty()
	if not _supply["box"].visible:
		return
	var is_feed := id == "feeder"
	_supply["name"].text = "%s %d%%" % [item["name"], ceili(supplies.amount(id) * 100.0)]
	_supply["bar"].ratio = supplies.amount(id)
	_supply["left"].text = Supplies.time_text(supplies.seconds_left(id))
	if supplies.is_empty(id):
		_supply["left"].text = "金幣不夠" if supplies.is_auto(id) and state.is_auto_open(id) and state.coins < supplies.price(id) else ("吃完了" if is_feed else "破掉了")
	var action := "補滿" if is_feed else "換新網"
	_supply["refill"].text = "%s %d金幣" % [action, supplies.price(id)] if supplies.needs_refill(id) else action
	_supply["refill"].disabled = not state.can_refill(id)
	_supply["auto"].text = "自動補充中" if supplies.is_auto(id) else "自動 %d金幣" % int(item["auto_price"])
	if not state.is_auto_open(id):
		_supply["auto"].text = "%s%d級開放" % ["容量" if is_feed else "耐久", supplies.auto_level]
	_supply["auto"].disabled = not state.can_buy_auto(id)


func _buy_auto_fishing() -> void:
	if state.has_auto_fishing:
		state.buy_upgrade(GameState.AUTO_REST)
	else:
		state.buy_auto_fishing()


func _refill() -> void:
	state.refill(state.upgrades.equipment[_selected]["id"])


func _buy_auto() -> void:
	state.buy_auto(state.upgrades.equipment[_selected]["id"])


func _select(index: int) -> void:
	_selected = index
	select_tab(_tabs, index)


func _buy(row_index: int) -> void:
	state.buy_upgrade(state.upgrades.equipment[_selected]["params"][row_index]["id"])
