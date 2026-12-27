class_name WardrobePage
extends MenuPage
## 換裝：一格一套，買了就直接換上，已擁有的隨時免費更換。

const COIN: Texture2D = preload("res://assets/sprites/coin.png")
## 每一類的圖大小不同，格子也不同。圖都用原始大小，像素才會清楚。
## cells 是一頁幾格，更多的用換頁按鈕
const HERO_LAYOUT := {"columns": 4, "cells": 8, "size": Vector2(111, 106)}
const HOUSE_LAYOUT := {"columns": 4, "cells": 4, "size": Vector2(111, 180)}
const EQUIPMENT_LAYOUT := {"columns": 5, "cells": 5, "size": Vector2(88, 220)}

var _selected := 0
var _tabs: Array[Button] = []
var _coins: Label
var _cells: Array[Dictionary] = []
var _pager: Pager
var _box_normal := UiTheme.box(UiTheme.CREAM_DARK)
var _box_disabled := UiTheme.box(UiTheme.GRAY)
var _box_using := UiTheme.box(Color8(255, 250, 232))


func _build() -> void:
	var slots := state.wardrobe.slots
	for i in slots.size():
		var tab := add_button(self, Rect2(12 + i * 72, 50, 68, 30), _select.bind(i), slots[i]["name"])
		tab.toggle_mode = true
		_tabs.append(tab)
	add_picture(self, Rect2(376, 52, 26, 26)).texture = COIN
	_coins = add_label(self, Rect2(406, 50, 68, 30))
	_pager = Pager.new()
	add_child(_pager)
	_pager.position = Vector2(468 - Pager.WIDTH, 278)
	_select(0)


static func layout_of(slot_id: String) -> Dictionary:
	match slot_id:
		"hero":
			return HERO_LAYOUT
		"house":
			return HOUSE_LAYOUT
	return EQUIPMENT_LAYOUT


func _build_cells(layout: Dictionary) -> void:
	for cell in _cells:
		cell["box"].queue_free()
	_cells.clear()
	var cell_size: Vector2 = layout["size"]
	for i: int in layout["cells"]:
		var at := Vector2(12 + i % layout["columns"] * (cell_size.x + 4), 88 + i / layout["columns"] * (cell_size.y + 8))
		var box := add_box(self, Rect2(at, cell_size))
		_cells.append({
			"box": box,
			"name": add_label(box, Rect2(2, 1, cell_size.x - 4, 22), 18, HORIZONTAL_ALIGNMENT_CENTER),
			"picture": add_picture(box, Rect2(4, 23, cell_size.x - 8, cell_size.y - 58)),
			"button": add_button(box, Rect2(4, cell_size.y - 33, cell_size.x - 8, 28), _press.bind(i), "", 18),
		})


func update_view() -> void:
	_coins.text = "%d" % state.coins
	var slot: Dictionary = state.wardrobe.slots[_selected]
	_pager.update_view(ceili(slot["items"].size() / float(_cells.size())))
	for i in _cells.size():
		var cell := _cells[i]
		var index := _pager.page * _cells.size() + i
		cell["box"].visible = index < slot["items"].size()
		if cell["box"].visible:
			_update_cell(cell, slot, slot["items"][index])


func _update_cell(cell: Dictionary, slot: Dictionary, item: Dictionary) -> void:
	var is_using: bool = state.wardrobe.using(slot["id"]) == item["id"]
	var is_owned := state.wardrobe.is_owned(slot["id"], item["id"])
	cell["name"].text = item["name"]
	cell["picture"].texture = _picture_of(slot["id"], item["id"])
	cell["box"].add_theme_stylebox_override("panel", _box_using if is_using else _box_normal)
	var button: Button = cell["button"]
	button.disabled = is_using or not (is_owned or state.can_buy_skin(slot["id"], item["id"]))
	# 正在用的不是「不能按」的灰色，而是選中的樣子
	button.add_theme_stylebox_override("disabled", _box_normal if is_using else _box_disabled)
	button.add_theme_color_override("font_disabled_color", UiTheme.INK if is_using else UiTheme.GRAY_TEXT)
	var unlock_level := state.skin_unlock_level(slot["id"])
	if is_using:
		button.text = slot["using"]
	elif state.progress.level < unlock_level:
		button.text = "Lv.%d 解鎖" % unlock_level
	else:
		button.text = "換上" if is_owned else "%d 金幣" % item["price"]


func _select(index: int) -> void:
	_selected = index
	_pager.page = 0
	_build_cells(layout_of(state.wardrobe.slots[index]["id"]))
	select_tab(_tabs, index)
	update_view()


## 設備畫現在這個階段的樣子。
func _picture_of(slot_id: String, item_id: String) -> Texture2D:
	match slot_id:
		"hero":
			return Hero.texture_of(item_id, "idle")
		"house":
			return SkinArt.house(item_id)
	return SkinArt.equipment(slot_id, state.upgrades.stage(state.upgrades.find_equipment(slot_id)), item_id)


func _press(index: int) -> void:
	var slot: Dictionary = state.wardrobe.slots[_selected]
	var item_id: String = slot["items"][_pager.page * _cells.size() + index]["id"]
	if not state.wardrobe.use(slot["id"], item_id):
		state.buy_skin(slot["id"], item_id)
