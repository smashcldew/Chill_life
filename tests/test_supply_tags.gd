extends TestCase


func _make(coins := 100) -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.set_progress(40, coins)
	return state


func _tags(state: GameState) -> SupplyTags:
	var tags := SupplyTags.new()
	tags.state = state
	return tags


func _use_up(state: GameState, id: String) -> void:
	state.supplies.use(id, state.supplies.total_seconds(id) + 1.0)


func test_button_only_when_empty() -> void:
	var state := _make()
	var tags := _tags(state)
	for id in SupplyTags.IDS:
		var center := tags.button_rect(id).get_center()
		check_equal(tags.button_at(center), "", "%s 還有剩時沒有按鈕" % id)
		_use_up(state, id)
		center = tags.button_rect(id).get_center()
		check_equal(tags.button_at(center), id, "%s 用完後點得到按鈕" % id)
		var coins := state.coins
		var cost := state.supplies.price(id)
		check_equal(state.refill(id), true, "補得進去")
		check_equal(state.coins, coins - cost, "扣 %d 金幣" % cost)
		check_equal(tags.button_at(center), "", "補滿後按鈕消失")
	tags.free()


func test_no_button_before_unlock() -> void:
	var state := GameState.new(RandomNumberGenerator.new())
	for id in SupplyTags.IDS:
		if not state.is_unlocked(id):
			_use_up(state, id)
			check_equal(SupplyTags.needs_button(state, id), false, "%s 還沒解鎖" % id)


## 自動補充時不用按鈕，金幣不夠才出現；容量還沒升到開放的等級也要自己補
func test_button_with_auto_refill() -> void:
	var state := _make()
	_use_up(state, "net")
	state.supplies.enable_auto("net")
	check_equal(SupplyTags.needs_button(state, "net"), true, "耐久等級不夠，還不會自動補")
	for i in 30:
		state.coins = 1000000
		state.buy_upgrade("net_size")
	check_equal(state.is_auto_open("net"), true, "開放自動補充")
	_use_up(state, "net")
	check_equal(SupplyTags.needs_button(state, "net"), false, "會自動補，不用按鈕")
	state.coins = 0
	check_equal(SupplyTags.needs_button(state, "net"), true, "金幣不夠才出現")
	check_equal(state.refill("net"), false, "沒有金幣不能補")


## 每個階段、每款外觀：在畫面裡、不蓋到上面的金幣和經驗條、兩台的不重疊
func test_fits_every_stage_and_skin() -> void:
	var state := _make()
	var tags := _tags(state)
	var seen := 0
	for level in [1, 6, 11, 16, 20]:
		for id in SupplyTags.IDS:
			for param: Dictionary in state.upgrades.find_equipment(id)["params"]:
				while state.upgrades.level(param["id"]) < level:
					state.coins = 1000000
					if not state.buy_upgrade(param["id"]):
						break
		for id in SupplyTags.IDS:
			for item: Dictionary in state.wardrobe.find_slot(id)["items"]:
				state.wardrobe.add(id, item["id"])
				state.wardrobe.use(id, item["id"])
				_use_up(state, id)
				for rect: Rect2 in [tags.button_rect(id), tags.bar_rect(id)]:
					check(rect.position.y >= 24.0 and rect.position.x >= 0.0 and rect.end.x <= 480.0, "%s %s 在畫面裡：%s" % [id, item["id"], rect])
				seen += 1
			var other := "net" if id == "feeder" else "feeder"
			check(not tags.button_rect(id).grow(SupplyTags.CLICK_GROW).intersects(tags.button_rect(other).grow(SupplyTags.CLICK_GROW)), "兩個按鈕點得到的範圍不重疊：%s %s" % [tags.button_rect(id), tags.button_rect(other)])
	check(seen >= 40, "看過 %d 種" % seen)
	tags.free()


## 金幣不夠時連點很多次，訊息只會出現一次
func test_poor_message_does_not_pile_up() -> void:
	var toast := Toast.new()
	for i in 10:
		toast.show_once("金幣不夠")
		toast.update_view(0.01, false)
	check_equal(toast.visible, true, "有說金幣不夠")
	toast.update_view(60.0, false)
	check_equal(toast.visible, false, "沒有排隊重複出現")
	toast._label.free()
	toast.free()
