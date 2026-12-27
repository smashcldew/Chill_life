extends TestCase


func _make(coins := 0) -> GameState:
	var state := GameState.new(RandomNumberGenerator.new())
	state.coins = coins
	return state


func test_starts_with_default_only() -> void:
	var state := _make(39)
	check_equal(state.wardrobe.using("hero"), "default", "一開始穿原本的衣服")
	check_equal(state.buy_skin("hero", "stripe"), false, "金幣不足不能買")
	check_equal(state.wardrobe.use("hero", "stripe"), false, "沒買的不能穿")
	check_equal(state.coins, 39, "沒買成不扣錢")
	check_equal(state.wardrobe.using("hero"), "default", "衣服沒變")


func test_buy_once_then_change_for_free() -> void:
	var state := _make(100)
	check_equal(state.buy_skin("hero", "stripe"), true, "買得起")
	check_equal(state.coins, 60, "扣 40")
	check_equal(state.wardrobe.using("hero"), "stripe", "買了直接穿上")
	check_equal(state.buy_skin("hero", "stripe"), false, "買過的不能再買")
	check_equal(state.wardrobe.use("hero", "default"), true, "換回原本的")
	check_equal(state.wardrobe.use("hero", "stripe"), true, "再換上")
	check_equal(state.coins, 60, "換衣服不用錢")
	check_equal(state.buy_skin("hero", "no_such"), false, "沒有這套衣服")
	check_equal(state.buy_skin("hero", "default"), false, "預設的不用買")


func test_skins_do_not_change_numbers() -> void:
	var state := _make(5000)
	var before := [state.junk.magnet_range, state.net.seconds, state.pond.spawn_seconds]
	state.buy_skin("hero", "space")
	check_equal([state.junk.magnet_range, state.net.seconds, state.pond.spawn_seconds], before, "只改變外觀")


func test_equipment_skin_needs_unlocked_equipment() -> void:
	var state := _make(5000)
	check_equal(state.buy_skin("net", "cat"), false, "撈網還沒解鎖不能買外觀")
	check_equal(state.coins, 5000, "沒扣錢")
	check_equal(state.buy_skin("magnet", "cat"), false, "磁鐵不能換外觀")
	check_equal(state.buy_skin("house", "tent"), true, "小木屋一開始就能換")
	state.set_progress(8, 5000)
	check_equal(state.buy_skin("net", "cat"), true, "解鎖後可以買")
	check_equal(state.wardrobe.using("feeder"), "default", "各類分開，其他沒變")


## 換外觀後位置不能跑掉：大小、管口、繩子都要和原本的一樣
func test_every_house_and_equipment_skin_fits() -> void:
	for slot: Dictionary in _make().wardrobe.slots:
		for item: Dictionary in slot["items"]:
			var title := "%s %s" % [slot["name"], item["name"]]
			if slot["id"] == "house":
				check(SkinArt.house(item["id"]) != null and SkinArt.house(item["id"]).get_size() == Vector2(98, 72), title)
			elif slot["id"] != "hero":
				for stage in range(1, 5):
					_check_equipment(slot["id"], stage, item["id"], "%s 第 %d 階段" % [title, stage])


func _check_equipment(id: String, stage: int, skin: String, title: String) -> void:
	var texture := SkinArt.equipment(id, stage, skin)
	var original := SkinArt.equipment(id, stage, Wardrobe.FIRST)
	check(texture != null and texture.get_size() == original.get_size(), title)
	if texture == null:
		return
	var row := EquipmentLayer.NET_ROPE_ROW if id == "net" \
			else int(EquipmentLayer.FEEDER_OUTLETS[stage - 1].y) - EquipmentLayer.FEEDER_PIPE_UP
	for x in texture.get_width():
		var same := (texture.get_image().get_pixel(x, row).a > 0.0) == (original.get_image().get_pixel(x, row).a > 0.0)
		if not same:
			check(false, "%s 拉長的那一排和原本的不同" % title)
			return


## 磁鐵外觀試玩後拿掉了，買過的要退錢
func test_removed_magnet_skins_are_refunded_once() -> void:
	var state := _make()
	state.apply_save({"coins": 50.0, "skins": {"magnet": {"owned": ["default", "cat", "space", "cat", "x"], "using": "cat"},
			"hero": {"owned": ["default", "frog"], "using": "frog"}}})
	check_equal(state.coins, 50 + 120 + 240, "退回買磁鐵外觀的金幣")
	check_equal(state.wardrobe.using("hero"), "frog", "其他外觀不受影響")
	var again := _make()
	again.apply_save(state.to_save())
	check_equal(again.coins, 410, "存檔後再讀，不會重複退")


func test_unknown_skin_in_save_falls_back() -> void:
	var state := _make()
	state.apply_save({"skins": {"hero": {"owned": ["old_one", "frog"], "using": "old_one"}, "boat": 3.0}})
	check_equal(state.wardrobe.using("hero"), "default", "不認得的衣服換回預設")
	check_equal(state.wardrobe.is_owned("hero", "frog"), true, "其他買過的還在")
	state.apply_save({"skins": {"hero": [1.0]}})
	check_equal(state.wardrobe.using("hero"), "default", "資料亂掉也能用")


func test_every_outfit_has_all_pictures() -> void:
	for slot: Dictionary in _make().wardrobe.slots:
		check_equal(slot["items"][0]["id"], Wardrobe.FIRST, "第一個是預設的")
		for i in range(1, slot["items"].size()):
			check(slot["items"][i]["price"] > 0, "%s 有價格" % slot["items"][i]["name"])
	for item: Dictionary in _make().wardrobe.slots[0]["items"]:
		check(Color.html_is_valid(item["sleeve"]), "%s 有袖子的顏色" % item["name"])
		for pose: String in Hero.POSES:
			var texture := Hero.texture_of(item["id"], pose)
			check(texture != null and texture.get_size() == Hero.SIZE, "%s 的 %s 圖" % [item["name"], pose])
