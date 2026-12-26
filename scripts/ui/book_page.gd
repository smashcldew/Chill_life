class_name BookPage
extends MenuPage
## 圖鑑：魚類和垃圾，拿過才看得到名字和圖。

const GROUPS: Array[String] = [Collection.FISH, Collection.JUNK]
const GROUP_NAMES: Array[String] = ["魚類", "垃圾"]
const UNITS := {Collection.FISH: "條", Collection.JUNK: "個"}
const CELLS := 4
const CELL_SIZE := Vector2(226, 88)

var _group := 0
var _tabs: Array[Button] = []
var _scene_label: Label
var _cells: Array[Dictionary] = []
var _bar: ProgressStrip
var _total: Label
var _pager: Pager
## 圖要留著重複使用，不然每次更新都要重新載入
var _textures := {}


func _build() -> void:
	for i in GROUPS.size():
		var tab := add_button(self, Rect2(12 + i * 84, 50, 80, 30), _select.bind(i), GROUP_NAMES[i])
		tab.toggle_mode = true
		_tabs.append(tab)
	_scene_label = add_label(self, Rect2(300, 50, 168, 30), 20, HORIZONTAL_ALIGNMENT_RIGHT)
	_scene_label.text = "小屋湖畔"
	for i in CELLS:
		var at := Vector2(12 + (i % 2) * 230, 88 + (i / 2) * 94)
		var box := add_box(self, Rect2(at, CELL_SIZE))
		var question := add_label(box, Rect2(8, 8, 96, 72), 36, HORIZONTAL_ALIGNMENT_CENTER)
		question.text = "?"
		_cells.append({
			"box": box,
			"picture": add_picture(box, Rect2(8, 4, 96, 80), 2),
			"question": question,
			"name": add_label(box, Rect2(112, 12, 108, 30), 22),
			"count": add_label(box, Rect2(112, 46, 108, 28)),
		})
	_bar = ProgressStrip.add_to(self, Rect2(12, 290, 228, 14))
	_total = add_label(self, Rect2(248, 282, 68, 30))
	_pager = Pager.new()
	add_child(_pager)
	_pager.position = Vector2(468 - Pager.WIDTH, 280)
	_select(0)


func update_view() -> void:
	# 正在看圖鑑，新解鎖的就算看過了
	state.collection.mark_seen()
	var group := GROUPS[_group]
	var kinds: Array = state.collection.kinds[group]
	_scene_label.visible = group == Collection.FISH
	_pager.update_view(ceili(kinds.size() / float(CELLS)))
	for i in CELLS:
		var index := _pager.page * CELLS + i
		_cells[i]["box"].visible = index < kinds.size()
		if index < kinds.size():
			_update_cell(_cells[i], group, kinds[index])
	var unlocked := state.collection.unlocked_kinds(group)
	_bar.ratio = float(unlocked) / kinds.size()
	_total.text = "%d/%d" % [unlocked, kinds.size()]


func _update_cell(cell: Dictionary, group: String, kind: Dictionary) -> void:
	var count := state.collection.count(group, kind["id"])
	var unlocked := count > 0
	cell["picture"].visible = unlocked
	cell["question"].visible = not unlocked
	cell["count"].visible = unlocked
	cell["name"].text = kind["name"] if unlocked else "？？？"
	if unlocked:
		cell["picture"].texture = _texture_of(kind["sprite"])
		cell["count"].text = "%d %s" % [count, UNITS[group]]


func _select(index: int) -> void:
	_group = index
	_pager.page = 0
	select_tab(_tabs, index)


func _texture_of(file_name: String) -> Texture2D:
	if not _textures.has(file_name):
		_textures[file_name] = load("res://assets/sprites".path_join(file_name))
	return _textures[file_name]
