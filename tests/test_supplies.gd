extends TestCase

## 大部分的測試用容量 16 級：1 小時
const SIZE_LEVEL := 16
const FEED_SECONDS := 3600.0


func _make(level: int, coins: int, size_level := SIZE_LEVEL) -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var state := GameState.new(rng)
	state.upgrades.set_levels({"feed_size": size_level, "net_size": size_level})
	state.set_progress(level, coins)
	state.achievements.items = []
	return state


func test_feed_runs_out_and_only_slows_down() -> void:
	var state := _make(5, 0)
	var empties := []
	state.supply_empty.connect(func(id: String) -> void: empties.append(id))
	check(is_equal_approx(state.pond.spawn_seconds, 27.0), "有飼料時 27 秒")
	state.supplies.use("feeder", FEED_SECONDS - 1.5)
	state.advance(1.0)
	check_equal(empties, [], "還剩一點")
	for i in 5:
		state.advance(1.0)
	check_equal(empties, ["feeder"], "吃完只通知一次")
	check_equal(state.pond.spawn_seconds, 30.0, "回到沒有餵食器的速度")
	check_equal(state.upgrades.level("feed"), 1, "不扣等級")
	state.pond.fishes.clear()
	for i in 31:
		state.advance(1.0)
	check(state.pond.fishes.size() >= 1, "魚照樣會來")


func test_locked_equipment_uses_nothing() -> void:
	var state := _make(4, 100)
	for i in 30:
		state.advance(1.0)
	check_equal(state.supplies.amount("feeder"), 1.0, "還沒解鎖不會吃")
	state.supplies.use("feeder", FEED_SECONDS / 4.0)
	check_equal(state.refill("feeder"), false, "還沒解鎖不能買")
	check_equal(state.buy_auto("net"), false, "也不能買自動")
	check_equal(state.coins, 100, "沒有扣錢")


func test_refill_costs_what_was_used() -> void:
	var state := _make(5, 8)
	check_equal(state.refill("feeder"), false, "全滿時不能補")
	state.supplies.use("feeder", FEED_SECONDS / 2.0)
	check_equal(state.supplies.price("feeder"), 4, "用一半付一半")
	check_equal(state.refill("feeder"), true, "補滿")
	check_equal(state.coins, 4, "只扣 4")
	check_equal(state.supplies.amount("feeder"), 1.0, "滿了")
	state.supplies.use("feeder", FEED_SECONDS)
	check_equal(state.supplies.price("feeder"), 8, "全部用完是全價")
	check_equal(state.refill("feeder"), false, "金幣不夠")
	check_equal(state.coins, 4, "沒有扣錢")


func test_net_breaks_and_new_one_works() -> void:
	var state := _make(8, 10)
	state.pond.spawn_seconds = 1.0
	state.net.seconds = 10.0
	var caught := [0]
	state.net_caught.connect(func(_fish: Fish) -> void: caught[0] += 1)
	state.supplies.use("net", FEED_SECONDS - 25.0)
	for i in 200:
		state.advance(1.0)
	check_equal(caught[0], 3, "再撈 3 次就破了")
	check_equal(state.supplies.is_empty("net"), true, "破了")
	check_equal(state.upgrades.level("net_speed"), 1, "不扣等級")
	check_equal(EquipmentLayer.net_tear(state.supplies), SupplyArt.TEARS, "畫面上是破的")
	var coins := state.coins
	check_equal(state.refill("net"), true, "換新網")
	check_equal(state.coins, coins - 10, "扣 10 金幣")
	check_equal(EquipmentLayer.net_tear(state.supplies), 0, "新的沒有洞")
	for i in 60:
		state.advance(1.0)
	check(caught[0] > 3, "又開始撈")


## 沒撈到魚就不會磨損
func test_net_does_not_wear_without_fish() -> void:
	var state := _make(8, 0)
	state.pond.spawn_seconds = 100000.0
	for i in 300:
		state.advance(1.0)
	check_equal(state.supplies.amount("net"), 1.0, "沒有磨損")


func test_auto_refill_waits_for_coins() -> void:
	var state := _make(5, 32)
	check_equal(state.buy_auto("feeder"), true, "買自動補充")
	check_equal(state.buy_auto("feeder"), false, "只能買一次")
	check_equal(state.coins, 2, "扣 30")
	var bought := []
	state.supply_bought.connect(func(id: String, cost: int) -> void: bought.append([id, cost]))
	state.supplies.use("feeder", FEED_SECONDS)
	for i in 20:
		state.advance(1.0)
	check_equal(state.coins, 2, "金幣不夠就等著")
	check_equal(bought, [], "沒有買")
	state.coins = 8
	state.advance(1.0)
	check_equal(bought, [["feeder", 8]], "夠了就買")
	check_equal(state.coins, 0, "剛好扣完，不會變負的")
	check(is_equal_approx(state.pond.spawn_seconds, 27.0), "魚又變快")


func test_auto_net_shows_break_first() -> void:
	var state := _make(8, 100)
	state.buy_auto("net")
	state.supplies.use("net", FEED_SECONDS)
	state.advance(1.0)
	check_equal(state.supplies.is_empty("net"), true, "先看得到破網")
	for i in 5:
		state.advance(1.0)
	check_equal(state.supplies.is_empty("net"), false, "幾秒後自動換新")


func test_junk_comes_slower_when_fishing_by_itself() -> void:
	var field := JunkField.new(GameData.load_file("junk.json"), "lake", RandomNumberGenerator.new())
	field.is_slow = true
	field.advance(15.0, false, Vector2.ZERO)
	check_equal(field.junks.size(), 0, "自己釣時 15 秒還沒來")
	field.advance(1.1, false, Vector2.ZERO)
	check_equal(field.junks.size(), 1, "16 秒來一個")
	field.is_slow = false
	field.advance(8.1, false, Vector2.ZERO)
	check_equal(field.junks.size(), 2, "平常 8 秒一個")


## 沒花金幣解鎖時，只會輪流散步和休息
func test_auto_fishing_needs_coins() -> void:
	var state := _make(1, state_price() - 1)
	check_equal(state.buy_auto_fishing(), false, "差 1 金幣不能買")
	check_equal(state.coins, state_price() - 1, "沒有扣錢")
	var rests := 0
	var was_resting := false
	for i in 36000:
		state.advance(0.1)
		if state.hero.state != HeroLogic.State.WALKING:
			check(false, "還沒解鎖就自己去釣了")
			break
		if state.hero.is_resting and not was_resting:
			rests += 1
			check(state.hero.rest_kind != HeroLogic.REST_DOCK, "在岸上不會做坐棧道的動作")
		was_resting = state.hero.is_resting
	check(rests > 10, "一小時休息了 %d 次" % rests)
	state.coins = state_price()
	check_equal(state.buy_auto_fishing(), true, "解鎖")
	check_equal(state.coins, 0, "扣掉價格")
	state.coins = 1000
	check_equal(state.buy_auto_fishing(), false, "只能買一次")
	check_equal(state.coins, 1000, "沒有再扣")
	var fished := false
	for i in 3000:
		state.advance(0.1)
		fished = fished or state.hero.is_auto
	check(fished, "解鎖後 5 分鐘內自己去釣")
	var loaded := _make(1, 0)
	loaded.apply_save(JSON.parse_string(JSON.stringify(state.to_save())))
	check_equal(loaded.has_auto_fishing, true, "重開後還在")
	for bad: Variant in [null, "true", 1.0]:
		loaded.apply_save({"auto_fishing": bad})
		check_equal(loaded.has_auto_fishing, false, "奇怪的值當作沒解鎖")
	loaded.has_auto_fishing = true
	loaded.apply_save({"level": 3.0})
	check_equal(loaded.has_auto_fishing, false, "舊存檔是沒解鎖")


func state_price() -> int:
	return int(GameData.load_file("hero.json")["auto_fish_price"])


## 解鎖後都不點，人物也會自己去釣。磁鐵還是 1 級、自動補充剛開放時，賺的也比花的多
func test_idle_income_covers_supplies() -> void:
	var state := _make(8, 0, Supplies.new(GameData.load_file("supplies.json")).auto_level)
	state.supplies.enable_auto("feeder")
	state.supplies.enable_auto("net")
	state.has_auto_fishing = true
	var paid := [0]
	state.supply_bought.connect(func(_id: String, cost: int) -> void: paid[0] += cost)
	var fished := false
	for i in 9 * 3600:
		state.advance(1.0)
		fished = fished or state.hero.is_auto
	check(fished, "有自己去釣")
	check(paid[0] > 0, "有自動補充")
	check(state.coins > 0, "花費 %d 比收入 %d 少" % [paid[0], state.coins + paid[0]])


func test_save_keeps_supplies() -> void:
	var state := _make(8, 100)
	state.supplies.use("feeder", FEED_SECONDS / 4.0)
	state.supplies.use("net", FEED_SECONDS)
	state.buy_auto("net")
	var loaded := _make(1, 0)
	loaded.apply_save(JSON.parse_string(JSON.stringify(state.to_save())))
	check(is_equal_approx(loaded.supplies.amount("feeder"), 0.75), "飼料剩 75%")
	check_equal(loaded.supplies.is_empty("net"), true, "網子還是破的")
	check_equal(loaded.supplies.is_auto("net"), true, "自動還在")
	check_equal(loaded.supplies.is_auto("feeder"), false, "沒買的沒有")
	check_equal(EquipmentLayer.net_tear(loaded.supplies), SupplyArt.TEARS, "不重播破網動畫")
	loaded.apply_save({"level": 8.0})
	check_equal([loaded.supplies.amount("feeder"), loaded.supplies.amount("net")], [1.0, 1.0], "舊存檔是全滿")
	check_equal(loaded.supplies.is_auto("net"), false, "舊存檔沒有自動")
	loaded.apply_save({"supplies": {"amounts": {"feeder": "很多", "net": -5.0}, "auto": "net"}})
	check_equal([loaded.supplies.amount("feeder"), loaded.supplies.amount("net")], [1.0, 0.0], "奇怪的值變安全")


## 每款外觀、每個階段，飼料越少窗口裡改變的地方越多，而且窗口外面完全不動
func test_every_feeder_picture_only_changes_window() -> void:
	for skin: String in SupplyArt.FEEDER_WINDOWS:
		for stage in range(1, 5):
			var title := "%s 第 %d 階段" % [skin, stage]
			var original := SkinArt.equipment("feeder", stage, skin).get_image().duplicate() as Image
			original.convert(Image.FORMAT_RGBA8)
			var window := SupplyArt.feeder_window(original, stage, skin)
			check(window.size() >= 20 and window.size() < 1600, "%s 找得到窗口（%d）" % [title, window.size()])
			var pictures := {}
			for fill: Supplies.Fill in [Supplies.Fill.EMPTY, Supplies.Fill.LOW, Supplies.Fill.HALF, Supplies.Fill.FULL]:
				var image := SupplyArt.feeder_image(stage, skin, fill)
				pictures[image.get_data().hex_encode()] = true
				var outside := 0
				for y in image.get_height():
					for x in image.get_width():
						if image.get_pixel(x, y) != original.get_pixel(x, y) and not window.has(Vector2i(x, y)):
							outside += 1
				check_equal(outside, 0, "%s 窗口外不變" % title)
			check_equal(pictures.size(), 4, "%s 四種樣子都不同" % title)
	for item: Dictionary in Wardrobe.new(GameData.load_file("skins.json")).find_slot("feeder")["items"]:
		check(SupplyArt.FEEDER_WINDOWS.has(item["id"]), "%s 有窗口資料" % item["id"])


func test_every_net_picture_tears_more_and_more() -> void:
	for item: Dictionary in Wardrobe.new(GameData.load_file("skins.json")).find_slot("net")["items"]:
		for stage in range(1, 5):
			var last := 1 << 30
			var original := SkinArt.equipment("net", stage, item["id"]).get_image().duplicate() as Image
			original.convert(Image.FORMAT_RGBA8)
			var bag := SupplyArt.net_bag(original)
			for tear in range(1, SupplyArt.TEARS + 1):
				var image := SupplyArt.net_image(stage, item["id"], tear)
				var left := 0
				for y in range(bag.position.y, bag.end.y):
					for x in range(bag.position.x, bag.end.x):
						left += 1 if image.get_pixel(x, y).a > 0.0 else 0
				check(left < last, "%s 第 %d 階段破到第 %d 級，網線變少" % [item["name"], stage, tear])
				last = left
				check_equal(image.get_region(Rect2i(0, 0, image.get_width(), bag.position.y)).get_data(),
						original.get_region(Rect2i(0, 0, image.get_width(), bag.position.y)).get_data(), "網框以上不變")


func test_time_text() -> void:
	check_equal(Supplies.time_text(14400.0), "4時0分", "整點")
	check_equal(Supplies.time_text(3599.0), "1時0分", "進位")
	check_equal(Supplies.time_text(59.2), "60秒", "不到 1 分鐘看秒數")
	check_equal(Supplies.time_text(90.0), "2分", "分鐘")


func test_capacity_starts_at_one_minute_and_grows() -> void:
	var state := _make(8, 100000, 1)
	for id: String in ["feeder", "net"]:
		var param: String = state.supplies.find(id)["param"]
		check_equal(state.supplies.total_seconds(id), 60.0, "%s 一開始 1 分鐘" % id)
		var price := {"feeder": 8, "net": 10}[id] as int
		while not state.upgrades.is_max(param):
			var before := state.supplies.total_seconds(id)
			state.supplies.use(id, before)
			check_equal(state.supplies.price(id), price, "%s 每一級補滿都一樣價" % id)
			check_equal(state.supplies.is_empty(id), true, "用完了")
			check_equal(state.buy_upgrade(param), true, "升級容量")
			check(state.supplies.total_seconds(id) > before, "%s 變大" % id)
			check_equal(state.supplies.amount(id), 1.0, "升級後是滿的")
		check_equal(state.supplies.total_seconds(id), 7200.0, "%s 滿級 2 小時" % id)
		state.supplies.use(id, 7200.0)
		check_equal(state.supplies.price(id), price, "%s 滿級也一樣價" % id)


func test_one_minute_of_feed_in_real_time() -> void:
	var state := _make(5, 0, 1)
	for i in 59:
		state.advance(1.0)
	check_equal(state.supplies.is_empty("feeder"), false, "59 秒還有")
	state.advance(1.0)
	state.advance(0.1)
	check_equal(state.supplies.is_empty("feeder"), true, "1 分鐘用完")


func test_locked_capacity_cannot_be_bought() -> void:
	var state := _make(4, 1000, 1)
	check_equal(state.buy_upgrade("feed_size"), false, "Lv4 不能買飼料容量")
	check_equal(state.buy_upgrade("net_size"), false, "也不能買網子耐久")


## 之前買過自動、容量還太小的存檔：先不要自動花錢，升到開放的等級再繼續
func test_auto_bought_before_waits_for_capacity() -> void:
	var state := _make(5, 100, 1)
	state.supplies.enable_auto("feeder")
	state.supplies.use("feeder", 60.0)
	for i in 10:
		state.advance(1.0)
	check_equal([state.supplies.is_empty("feeder"), state.coins], [true, 100], "沒有自動花錢")
	state.upgrades.set_levels({"feed_size": state.supplies.auto_level})
	for i in 10:
		state.advance(1.0)
	check_equal([state.supplies.is_empty("feeder"), state.coins], [false, 92], "開放後自動補")


func test_auto_opens_after_capacity_upgrades() -> void:
	var state := _make(8, 1000, 1)
	for id: String in ["feeder", "net"]:
		for i in state.supplies.auto_level - 1:
			check_equal(state.buy_auto(id), false, "%s 容量 %d 級不能買自動" % [id, i + 1])
			check_equal(state.buy_upgrade(state.supplies.find(id)["param"]), true, "升級容量")
		check_equal(state.buy_auto(id), true, "%s 可以買自動了" % id)
