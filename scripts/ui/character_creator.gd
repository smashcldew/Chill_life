class_name CharacterCreator
extends Panel
## 開新遊戲時的捏角畫面。按「開始遊戲」才會建立存檔。

signal started(slot: int, looks: Dictionary)

var _slot := 1
var _looks := Looks.new(GameData.load_file("looks.json"))
var _panel := LookPanel.new()
var _back: Button


func _ready() -> void:
	size = MenuPage.PAGE_SIZE
	visible = false
	MenuPage.add_label(self, Rect2(12, 8, 240, 34), 24).text = "捏出你的角色"
	var hint := MenuPage.add_label(self, Rect2(260, 8, 208, 34), 18, HORIZONTAL_ALIGNMENT_RIGHT)
	hint.text = "之後隨時可以再改"
	hint.add_theme_color_override("font_color", UiTheme.GRAY_TEXT)
	_panel.looks = _looks
	add_child(_panel)
	_back = MenuPage.add_button(self, Rect2(12, 246, 128, 28), hide, "返回", 18)
	MenuPage.add_button(self, Rect2(12, 278, 128, 34), _start, "開始遊戲", 22)


## can_go_back：從存檔清單進來時可以返回；第一次玩時沒有可以回去的地方。
func open(slot: int, can_go_back: bool) -> void:
	_slot = slot
	_looks.reset()
	_panel.show_first_tab()
	_back.visible = can_go_back
	_panel.update_view()
	show()


## 正在開第一個遊戲，還沒按「開始遊戲」。
func is_required() -> bool:
	return visible and not _back.visible


func _start() -> void:
	hide()
	started.emit(_slot, _looks.to_save())
