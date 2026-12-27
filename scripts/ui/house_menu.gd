class_name HouseMenu
extends Panel
## 點小木屋打開的選單，鋪滿整個畫面。上排是分頁，遊戲在後面照常進行。

var state: GameState
var settings_page := SettingsPage.new()
var upgrade_page := UpgradePage.new()

var _tabs: Array[Button] = []
var _pages: Array[MenuPage] = []
var _selected := 0


func _ready() -> void:
	size = MenuPage.PAGE_SIZE
	theme = UiTheme.create()
	visible = false
	_add_page("圖鑑", BookPage.new())
	_add_page("升級", upgrade_page)
	_add_page("成就", AchievementPage.new())
	_add_page("換裝", WardrobePage.new())
	_add_page("設定", settings_page)
	MenuPage.add_button(self, Rect2(436, 8, 36, 34), hide, "X", 22)
	select(0)


## 打開時會停在上次看的分頁。
func open() -> void:
	settings_page.show_main()
	visible = true
	update_view()


func select(index: int) -> void:
	_selected = index
	settings_page.show_main()
	MenuPage.select_tab(_tabs, index)
	for i in _pages.size():
		_pages[i].visible = i == index
	update_view()


func update_view() -> void:
	if visible:
		_pages[_selected].update_view()


func _add_page(title: String, page: MenuPage) -> void:
	var index := _pages.size()
	var tab := MenuPage.add_button(self, Rect2(8 + index * 84, 8, 80, 34), select.bind(index), title, 22)
	tab.toggle_mode = true
	_tabs.append(tab)
	page.state = state
	add_child(page)
	_pages.append(page)
