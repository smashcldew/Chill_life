class_name HouseMenu
extends Panel
## 點小木屋打開的選單，鋪滿整個畫面，遊戲在後面照常進行。
## 打開時是首頁，點進各頁後用「返回」回首頁。

const HOME := "home"

var state: GameState
var settings_page := SettingsPage.new()
var upgrade_page := UpgradePage.new()
## 開新遊戲時的捏角畫面，蓋在整個選單上面
var creator := CharacterCreator.new()

var _pages := {}
var _titles := {}
var _selected := HOME
var _header := Control.new()
var _title: Label


func _ready() -> void:
	size = MenuPage.PAGE_SIZE
	theme = UiTheme.create()
	visible = false
	var home := HomePage.new()
	home.opened.connect(show_page)
	_add_page(HOME, "", home)
	# 換裝和房屋的上排是自己的分頁，不用標題
	_add_page("hero", "", WardrobePage.new(["hero"], true))
	_add_page("house", "", WardrobePage.new(["house", "feeder", "net"], false))
	_add_page("book", "圖鑑", BookPage.new())
	_add_page("upgrade", "升級", upgrade_page)
	var map := MapPage.new()
	map.travelled.connect(close)
	_add_page("map", "地圖", map)
	_add_page("achievement", "成就", AchievementPage.new())
	_add_page("settings", "設定", settings_page)
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_header)
	MenuPage.add_button(_header, Rect2(12, 8, 72, 34), go_back, "返回")
	_title = MenuPage.add_label(_header, Rect2(104, 8, 240, 34), 24)
	MenuPage.add_button(self, Rect2(436, 8, 32, 34), close, "X", 22)
	add_child(creator)
	show_page(HOME)


## 每次打開都從首頁開始。
func open() -> void:
	creator.hide()
	visible = true
	show_page(HOME)


## 第一次玩時一定要按「開始遊戲」，所以捏角畫面不能關掉。
func close() -> void:
	if not creator.is_required():
		hide()


## 回上一層：捏角回到存檔清單，存檔清單回到設定，各頁回到首頁，首頁就關閉。
func go_back() -> void:
	if creator.visible:
		if not creator.is_required():
			creator.hide()
	elif _selected == HOME:
		close()
	elif not _pages[_selected].go_back():
		show_page(HOME)


func open_creator(slot: int, can_go_back: bool) -> void:
	visible = true
	creator.open(slot, can_go_back)


func show_page(page_id: String) -> void:
	_selected = page_id
	settings_page.show_main()
	for id: String in _pages:
		_pages[id].visible = id == page_id
	_pages[page_id].on_shown()
	_header.visible = page_id != HOME
	_title.text = _titles[page_id]
	update_view()


func update_view() -> void:
	if visible and not creator.visible:
		_pages[_selected].update_view()


func _add_page(id: String, title: String, page: MenuPage) -> void:
	page.state = state
	add_child(page)
	_pages[id] = page
	_titles[id] = title
