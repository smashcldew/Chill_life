class_name BookPage
extends MenuPage
## 圖鑑：魚類和垃圾都是一個場景一頁。拿過才看得到名字和圖。

const GROUPS: Array[String] = [Collection.FISH, Collection.JUNK]
const GROUP_NAMES: Array[String] = ["魚類", "垃圾"]
const UNITS := {Collection.FISH: "條", Collection.JUNK: "個"}
const COLUMNS := 3
const CELLS := 6
const CELL_SIZE := Vector2(148, 92)
const PICTURE := Rect2(4, 3, 140, 60)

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
	_scene_label = add_label(self, Rect2(188, 50, 280, 30), 20, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in CELLS:
		var box := add_box(self, Rect2(Vector2.ZERO, CELL_SIZE))
		var question := add_label(box, PICTURE, 36, HORIZONTAL_ALIGNMENT_CENTER)
		question.text = "?"
		var picture := TextureRect.new()
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		box.add_child(picture)
		_cells.append({
			"box": box,
			"picture": picture,
			"question": question,
			"name": add_label(box, Rect2(8, 64, 90, 26), 18),
			"count": add_label(box, Rect2(80, 64, 60, 26), 16, HORIZONTAL_ALIGNMENT_RIGHT),
		})
	_bar = ProgressStrip.add_to(self, Rect2(12, 291, 210, 14))
	_total = add_label(self, Rect2(232, 282, 78, 30))
	_pager = Pager.new()
	add_child(_pager)
	_pager.position = Vector2(468 - Pager.WIDTH, 280)
	_select(0)


## 打開時先看目前場景的魚，切換分頁時留在同一個場景。
func on_shown() -> void:
	_pager.page = state.scenes.find(state.find_scene(state.current_scene))
	_select(0)


func update_view() -> void:
	# 正在看圖鑑，新解鎖的就算看過了
	state.collection.mark_seen()
	var group := GROUPS[_group]
	_pager.update_view(state.scenes.size())
	var scene: Dictionary = state.scenes[_pager.page]
	var kinds := state.collection.kinds_in(group, scene["id"])
	_scene_label.text = "%s %d/%d" % [scene["name"], state.collection.unlocked_kinds(group, scene["id"]), kinds.size()]
	if scene["id"] not in state.unlocked_scenes:
		_scene_label.text = "%s（未解鎖）" % scene["name"]
	# 4 種排成兩排兩個，放在中間
	var columns := 2 if kinds.size() <= 4 else COLUMNS
	var left := (480 - columns * 154 + 6) / 2
	for i in CELLS:
		_cells[i]["box"].visible = i < kinds.size()
		_cells[i]["box"].position = Vector2(left + i % columns * 154, 84 + i / columns * 96)
		if i < kinds.size():
			_update_cell(_cells[i], group, kinds[i])
	var unlocked := state.collection.unlocked_kinds(group)
	var all: int = state.collection.kinds[group].size()
	_bar.ratio = float(unlocked) / all
	_total.text = "%d/%d" % [unlocked, all]


func _update_cell(cell: Dictionary, group: String, kind: Dictionary) -> void:
	var count := state.collection.count(group, kind["id"])
	var unlocked := count > 0
	cell["picture"].visible = unlocked
	cell["question"].visible = not unlocked
	cell["count"].visible = unlocked
	cell["name"].text = kind["name"] if unlocked else "？？？"
	if unlocked:
		_show_picture(cell["picture"], _texture_of(kind["sprite"]))
		cell["count"].text = "%d%s" % [count, UNITS[group]]


## 放得下就放大兩倍，很長或很高的魚用原本的大小。
func _show_picture(picture: TextureRect, texture: Texture2D) -> void:
	var size_in_game := texture.get_size()
	var zoom := 2.0 if size_in_game.x * 2.0 <= PICTURE.size.x and size_in_game.y * 2.0 <= PICTURE.size.y else 1.0
	picture.texture = texture
	# 換成比較小的圖時，框不會自己縮小，圖會被拉寬
	picture.size = size_in_game
	picture.scale = Vector2(zoom, zoom)
	picture.position = (PICTURE.get_center() - size_in_game * zoom / 2.0).floor()


func _select(index: int) -> void:
	_group = index
	select_tab(_tabs, index)


func _texture_of(file_name: String) -> Texture2D:
	if not _textures.has(file_name):
		_textures[file_name] = load("res://assets/sprites".path_join(file_name))
	return _textures[file_name]
