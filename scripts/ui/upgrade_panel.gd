class_name UpgradePanel
extends Panel
## 升級介面。上排切換設備，左邊是外觀預覽，右邊是各參數的升級按鈕。
## 只蓋住左下角，看得到小木屋、人物和磁鐵。

const AREA := Rect2(3, 60, 126, 97)
const TAB_WIDTH := 35
const TAB_HEIGHT := 13
const PREVIEW := Rect2(4, 17, 42, 76)
const ROW_X := 50.0
const ROW_WIDTH := 72.0
const ROW_HEIGHT := 38.0

var state: GameState

var _selected := 0
var _tabs: Array[Button] = []
var _preview: TextureRect
var _lock_label: Label
var _rows: Array[Dictionary] = []


func _ready() -> void:
	position = AREA.position
	size = AREA.size
	theme = UiTheme.create()
	visible = false
	for i in state.upgrades.equipment.size():
		var tab := _add_button(Rect2(2 + i * (TAB_WIDTH + 1), 2, TAB_WIDTH, TAB_HEIGHT), select.bind(i))
		tab.text = state.upgrades.equipment[i]["name"]
		tab.toggle_mode = true
		_tabs.append(tab)
	var close := _add_button(Rect2(AREA.size.x - 15, 2, 13, TAB_HEIGHT), hide)
	close.text = "X"

	var frame := Panel.new()
	frame.position = PREVIEW.position
	frame.size = PREVIEW.size
	frame.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.CREAM_DARK))
	add_child(frame)
	_preview = TextureRect.new()
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_preview.position = Vector2.ONE
	_preview.size = PREVIEW.size - Vector2(2, 2)
	frame.add_child(_preview)

	_lock_label = _add_label(Vector2(ROW_X, 30), ROW_WIDTH)
	for i in 2:
		var y := 16.0 + i * ROW_HEIGHT
		var row := {
			"name": _add_label(Vector2(ROW_X, y), ROW_WIDTH),
			"level": _add_label(Vector2(ROW_X, y), ROW_WIDTH),
			"values": _add_label(Vector2(ROW_X, y + 11), ROW_WIDTH),
			"buy": _add_button(Rect2(ROW_X, y + 23, ROW_WIDTH, 13), _buy.bind(i)),
		}
		row["level"].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.append(row)
	select(0)


func toggle() -> void:
	visible = not visible
	update_view()


func select(index: int) -> void:
	_selected = index
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == index)
	update_view()


func update_view() -> void:
	if not visible:
		return
	var upgrades := state.upgrades
	var item: Dictionary = upgrades.equipment[_selected]
	var unlocked := state.is_unlocked(item["id"])
	_preview.texture = EquipmentLayer.texture_of(item["id"], upgrades.stage(item))
	# 還沒解鎖時只看得到剪影
	_preview.modulate = Color.WHITE if unlocked else Color(0, 0, 0, 0.45)
	_lock_label.visible = not unlocked
	_lock_label.text = "Lv.%d 解鎖" % item["unlock_level"]
	for i in _rows.size():
		var row := _rows[i]
		var has_param: bool = unlocked and i < item["params"].size()
		for control: Control in row.values():
			control.visible = has_param
		if not has_param:
			continue
		var param: Dictionary = item["params"][i]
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


func _buy(row_index: int) -> void:
	state.buy_upgrade(state.upgrades.equipment[_selected]["params"][row_index]["id"])
	update_view()


func _add_button(rect: Rect2, action: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = true
	button.pressed.connect(action)
	add_child(button)
	button.position = rect.position
	button.size = rect.size
	return button


func _add_label(at: Vector2, width: float) -> Label:
	var label := Label.new()
	label.position = at
	label.size = Vector2(width, 11)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label
