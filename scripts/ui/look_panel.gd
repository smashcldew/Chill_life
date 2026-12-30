class_name LookPanel
extends MenuPage
## 捏角：左邊是人物，右邊分成臉和頭髮兩頁，點了馬上生效。
## 「換裝」的長相分頁和開新遊戲的捏角畫面共用，兩邊的 looks 是不同的物件。

const NAMES := {"head": "臉型", "skin_color": "膚色", "eyes": "眼睛", "eye_color": "瞳色", "brows": "眉毛", "mouth": "嘴巴", "face": "臉部",
	"hair": "髮型", "hair_color": "髮色"}
const TAB_NAMES: Array[String] = ["臉", "頭髮"]
const TAB_PARTS := [["head", "skin_color", "eyes", "eye_color", "brows", "mouth", "face"], ["hair", "hair_color"]]
## 色塊要顯示選項的第幾個顏色：最主要的那一個
const SWATCH_COLOR := {"hair_color": 4, "skin_color": 3, "eye_color": 1}
## 人物後面的天空和遠山，從湖邊背景剪一塊放大
const BACKGROUND: Array[Texture2D] = [
	preload("res://assets/sprites/background.png"), preload("res://assets/sprites/background_land.png")]
const BACKGROUND_SCALE := 2
const BACKGROUND_FROM := Vector2(236, 32)
const SCALE := 3
const VIEW := Vector2(128, 156)
const RIGHT_X := 192.0
const ROW_HEIGHT := 28.0
const TOP := 52.0
const ROWS_TOP := 90.0
const ROW_STEP := 32.0

var looks: Looks
## 沒有給時穿原本的衣服，也沒有帽子那一排
var wardrobe: Wardrobe

var _picture: TextureRect
var _hat_button: Button
var _tabs: Array[Button] = []
var _tab_pages: Array[Control] = []
var _name_labels := {}
var _marks := {}
var _is_side := false
var _rng := RandomNumberGenerator.new()


func _build() -> void:
	var frame := add_box(self, Rect2(Vector2(12, TOP), VIEW))
	for layer in BACKGROUND:
		var picture := add_picture(frame, Rect2(Vector2(2, 2), VIEW - Vector2(4, 4)), BACKGROUND_SCALE)
		var part := AtlasTexture.new()
		part.atlas = layer
		part.region = Rect2(BACKGROUND_FROM, picture.size)
		picture.texture = part
	_picture = add_picture(frame, Rect2(Vector2((VIEW.x - 96) / 2.0, 8), Vector2(96, 144)), SCALE)
	add_button(self, Rect2(12, TOP + VIEW.y + 6, 62, 28), _turn, "轉身", 18)
	add_button(self, Rect2(78, TOP + VIEW.y + 6, 62, 28), _shuffle, "隨機", 18)
	for tab in TAB_NAMES.size():
		var button := add_button(self, Rect2(150 + tab * 160, TOP, 158, 30), _select_tab.bind(tab), TAB_NAMES[tab])
		button.toggle_mode = true
		_tabs.append(button)
		var page := Control.new()
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(page)
		_tab_pages.append(page)
		for i in TAB_PARTS[tab].size():
			_build_row(page, TAB_PARTS[tab][i], ROWS_TOP + i * ROW_STEP)
	if wardrobe != null:
		var y: float = ROWS_TOP + TAB_PARTS[1].size() * ROW_STEP
		add_label(_tab_pages[1], Rect2(150, y, 42, ROW_HEIGHT)).text = "帽子"
		_hat_button = add_button(_tab_pages[1], Rect2(RIGHT_X, y, 276, ROW_HEIGHT), _toggle_hat, "", 18)
		_hat_button.toggle_mode = true
	_select_tab(0)
	update_view()


func show_first_tab() -> void:
	_select_tab(0)


func _select_tab(index: int) -> void:
	select_tab(_tabs, index)
	for i in _tab_pages.size():
		_tab_pages[i].visible = i == index


func _build_row(page: Control, part: String, y: float) -> void:
	add_label(page, Rect2(150, y, 42, ROW_HEIGHT)).text = NAMES[part]
	if part in Looks.COLOR_PARTS:
		_build_colors(page, part, y)
	else:
		_build_stepper(page, part, y)


func _build_stepper(page: Control, part: String, y: float) -> void:
	add_button(page, Rect2(RIGHT_X, y, 32, ROW_HEIGHT), _step.bind(part, -1), "<", 18)
	var box := add_box(page, Rect2(RIGHT_X + 36, y, 204, ROW_HEIGHT), Color8(255, 250, 232))
	_name_labels[part] = add_label(box, Rect2(0, 0, 204, ROW_HEIGHT), 20, HORIZONTAL_ALIGNMENT_CENTER)
	add_button(page, Rect2(RIGHT_X + 244, y, 32, ROW_HEIGHT), _step.bind(part, 1), ">", 18)


func _build_colors(page: Control, part: String, y: float) -> void:
	# 選中的色塊後面多一圈粉紅框
	var mark := add_box(page, Rect2(Vector2.ZERO, _swatch_rect(part, 0, y).size + Vector2(8, 8)), UiTheme.CREAM)
	var style := UiTheme.box(UiTheme.CREAM)
	style.border_color = UiTheme.PINK
	mark.add_theme_stylebox_override("panel", style)
	_marks[part] = {"box": mark, "y": y}
	var items := looks.items(part)
	for i in items.size():
		var button := add_button(page, _swatch_rect(part, i, y), _choose.bind(part, i))
		button.tooltip_text = items[i]["name"]
		var color := Color.html(items[i]["colors"][SWATCH_COLOR[part]])
		for state_name: String in ["normal", "pressed"]:
			button.add_theme_stylebox_override(state_name, UiTheme.box(color))
		button.add_theme_stylebox_override("hover", UiTheme.box(color.lightened(0.2)))


## 一排色塊剛好排滿右邊的寬度，最多不超過 28 寬。
func _swatch_rect(part: String, index: int, y: float) -> Rect2:
	var spacing := minf(28.0, floorf(276.0 / looks.items(part).size()))
	return Rect2(RIGHT_X + 4 + index * spacing, y + 4, spacing - 5, 20)


func update_view() -> void:
	var outfit := wardrobe.using("hero") if wardrobe != null else Wardrobe.FIRST
	_picture.texture = HeroArt.picture(outfit, "side_1" if _is_side else "idle", looks)
	for part: String in _name_labels:
		_name_labels[part].text = looks.items(part)[looks.chosen_index(part)]["name"]
	for part: String in _marks:
		_marks[part]["box"].position = _swatch_rect(part, looks.chosen_index(part), _marks[part]["y"]).position - Vector2(4, 4)
	if _hat_button != null:
		_hat_button.disabled = not HeroArt.has_hat(outfit)
		_hat_button.set_pressed_no_signal(not looks.show_hat)
		_hat_button.text = "這套衣服沒有帽子" if _hat_button.disabled else ("顯示" if looks.show_hat else "隱藏")


func _turn() -> void:
	_is_side = not _is_side
	update_view()


func _shuffle() -> void:
	looks.shuffle(_rng)
	update_view()


func _toggle_hat() -> void:
	looks.show_hat = not looks.show_hat
	update_view()


func _step(part: String, amount: int) -> void:
	looks.step(part, amount)
	update_view()


func _choose(part: String, index: int) -> void:
	looks.choose(part, index)
	update_view()
