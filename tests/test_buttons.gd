extends TestCase
## 真的滑鼠會按住好幾格畫面，這段時間介面一直在更新，按鈕要照樣有反應。


func _make_page(state: GameState) -> UpgradePage:
	var page := UpgradePage.new()
	page.state = state
	page.water = WaterSurface.new()
	(Engine.get_main_loop() as SceneTree).root.get_child(-1).add_child(page)
	page.update_view()
	return page


## 按下、更新畫面、再放開。
func _hold_and_release(page: UpgradePage, button: Button) -> void:
	var at := button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = pressed
		page.get_viewport().push_input(event, true)
		page.update_view()


func test_auto_fishing_can_be_bought_while_page_updates() -> void:
	var state := GameState.new(RandomNumberGenerator.new())
	state.coins = 859
	var page := _make_page(state)
	_hold_and_release(page, page._auto_fishing["buy"])
	check_equal(state.has_auto_fishing, true, "買到自動釣魚")
	check_equal(state.coins, 859 - state.auto_fishing_price, "扣金幣")
	_hold_and_release(page, page._auto_fishing["buy"])
	check_equal(state.upgrades.level(GameState.AUTO_REST), 2, "接著可以升級休息時間")
	_hold_and_release(page, page._rows[0]["buy"])
	check_equal(state.upgrades.level("range"), 2, "其他升級也可以")
	page.water.free()
	page.free()
