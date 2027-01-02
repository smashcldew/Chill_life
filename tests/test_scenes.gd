extends TestCase


func _make(level := 1, coins := 0) -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var state := GameState.new(rng)
	state.achievements.items = []
	state.set_progress(level, coins)
	return state


func _unlock_all(state: GameState) -> void:
	state.set_progress(99, 999999)
	for scene: Dictionary in state.scenes.slice(1):
		state.unlock_scene(scene["id"])


func test_starts_at_lake_only() -> void:
	var state := _make()
	check_equal(state.current_scene, "lake", "從湖畔開始")
	check_equal(state.unlocked_scenes, ["lake"] as Array[String], "只有湖畔")
	check_equal(state.travel_to("reef"), false, "沒解鎖不能去")
	check_equal(state.current_scene, "lake", "還在湖畔")


func test_unlock_needs_level_coins_and_order() -> void:
	var reef := _make().find_scene("reef")
	var level := int(reef["unlock_level"])
	var cost := int(reef["unlock_cost"])
	check_equal(_make(level - 1, cost).unlock_scene("reef"), false, "等級不足")
	check_equal(_make(level, cost - 1).unlock_scene("reef"), false, "金幣不足")
	check_equal(_make(99, 999999).unlock_scene("aurora"), false, "不能跳過前面的")
	check_equal(_make(99, 999999).unlock_scene("no_such"), false, "沒有這個場景")
	var state := _make(level, cost)
	check_equal(state.unlock_scene("reef"), true, "條件剛好就可以")
	check_equal(state.coins, 0, "扣金幣")
	check_equal(state.current_scene, "reef", "直接過去")
	check_equal(state.unlock_scene("reef"), false, "不能再買一次")


func test_unlock_gives_outfit_for_free() -> void:
	var state := _make(99, 999999)
	check_equal(state.can_buy_skin("hero", "hawaii"), false, "場景送的不能用買的")
	check_equal(state.buy_skin("hero", "hawaii"), false, "0 金幣也不能直接拿")
	state.unlock_scene("reef")
	check_equal(state.wardrobe.is_owned("hero", "hawaii"), true, "送一套衣服")
	check_equal(state.wardrobe.using("hero"), "default", "不會自己換上")
	check_equal(state.wardrobe.is_owned("hero", "captain"), false, "其他場景的還沒有")
	_unlock_all(state)
	for id: String in ["nordic", "parka", "captain"]:
		check_equal(state.wardrobe.is_owned("hero", id), true, "%s 送了" % id)


func test_every_scene_has_its_own_six_fish() -> void:
	var state := _make()
	_unlock_all(state)
	for scene: Dictionary in state.scenes:
		state.travel_to(scene["id"])
		check_equal(state.collection.kinds_in(Collection.FISH, scene["id"]).size(), 6, "%s 有 6 種" % scene["name"])
		for i in 20:
			state.pond.fishes.clear()
			state.pond.advance(1000.0)
			for fish in state.pond.fishes:
				check_equal(fish.kind["scene"], scene["id"], "只來這個場景的魚")


func test_switching_keeps_fish_and_adds_none() -> void:
	var state := _make()
	_unlock_all(state)
	state.travel_to("lake")
	state.pond.advance(95.0)
	var fishes := state.pond.fishes.duplicate()
	var count := fishes.size()
	check(count > 0, "湖裡有魚")
	for i in 30:
		state.travel_to("reef")
		state.travel_to("lake")
	check_equal(state.pond.fishes, fishes, "來回切換，魚一條不多一條不少")
	state.travel_to("reef")
	for i in 50:
		state.advance(1.0)
	state.travel_to("lake")
	check_equal(state.pond.fishes.size(), count, "離開的時候湖裡不會多出魚")


func test_switching_keeps_fishing_time() -> void:
	var state := _make()
	_unlock_all(state)
	state.start_fishing()
	for i in 100:
		state.advance(0.1)
	check_equal(state.hero.state, HeroLogic.State.FISHING, "正在釣魚")
	var left := state.hero.focus_left
	state.travel_to("lake")
	check_equal(state.hero.state, HeroLogic.State.FISHING, "換場景後繼續釣")
	check_equal(state.hero.focus_left, left, "倒數沒有重來")


func test_caught_junk_is_paid_when_leaving() -> void:
	var state := _make()
	_unlock_all(state)
	state.coins = 0
	# 範圍設很大，來的第一個就會吸住
	state.junk.magnet_range = 1000.0
	state.start_fishing()
	for i in 300:
		if not state.junk.is_catching():
			state.advance(0.1)
	check(state.junk.is_catching(), "吸住一個")
	check_equal(state.coins, 0, "還在拉，還沒有金幣")
	state.travel_to("lake")
	check(state.coins > 0, "已經吸住的算拿到")
	check_equal(state.junk.junks.size(), 0, "漂著的垃圾不會跟過來")
	for i in 600:
		state.advance(0.1)
	check(state.junk.lift >= 0.0, "之後照常釣")


func test_feeder_works_in_every_scene() -> void:
	var state := _make(99, 999999)
	var seconds := state.pond.spawn_seconds
	check(seconds < 30.0, "餵食器有作用")
	state.unlock_scene("reef")
	check_equal(state.pond.spawn_seconds, seconds, "新場景也一樣")


func test_ready_is_announced_once() -> void:
	var state := _make(9, 0)
	var ready: Array[String] = []
	state.scene_ready.connect(func(item: Dictionary) -> void: ready.append(item["id"]))
	for i in 2:
		var fish := Fish.new()
		fish.kind = {"id": "blue", "xp": state.progress.xp_needed(state.progress.level)}
		state.pond.fishes.append(fish)
		state.catch_fish(fish, Vector2.ZERO)
	check_equal(ready, ["reef"] as Array[String], "升到 Lv.10 時通知一次")


func test_save_keeps_scenes_and_wearing_gift() -> void:
	var state := _make()
	_unlock_all(state)
	state.travel_to("ice")
	state.wardrobe.use("hero", "parka")
	var loaded := _make()
	loaded.apply_save(JSON.parse_string(JSON.stringify(state.to_save())))
	check_equal(loaded.unlocked_scenes, state.unlocked_scenes, "解鎖的場景還在")
	check_equal(loaded.current_scene, "ice", "在原來的場景")
	loaded.advance(8.1)
	check_equal(loaded.junk.junks[0].kind["scene"], "ice", "讀檔後漂來的是這個場景的垃圾")
	check_equal(loaded.wardrobe.using("hero"), "parka", "穿著場景送的衣服")


func test_load_gives_missing_outfit_and_drops_unknown() -> void:
	var state := _make()
	state.apply_save({"scenes": {"unlocked": ["moon", "reef"], "current": "moon"}, "skins": {"hero": {"using": "hawaii"}}})
	check_equal(state.unlocked_scenes, ["lake", "reef"] as Array[String], "不認得的場景不要")
	check_equal(state.current_scene, "lake", "不認得就回湖畔")
	check_equal(state.wardrobe.is_owned("hero", "hawaii"), true, "補發衣服")


func test_every_scene_has_pictures() -> void:
	for scene: Dictionary in _make().scenes:
		check(ResourceLoader.exists("res://assets/sprites/%s.png" % scene["dock"]), "%s 有棧道" % scene["name"])
		check(MapPage.VIEW_FROM.has(scene["id"]), "%s 在地圖上有風景" % scene["name"])
		check(Color.html_is_valid(scene["shade"]) and Color.html_is_valid(scene["foam"]), "%s 顏色正確" % scene["name"])
	for house: Dictionary in _make().wardrobe.find_slot("house")["items"]:
		var snow := SkinArt.house(house["id"], true)
		check(snow != SkinArt.house(house["id"]), "%s 有積雪的圖" % house["name"])
		check_equal(snow.get_size(), SkinArt.house(house["id"]).get_size(), "%s 積雪的圖一樣大" % house["name"])


func test_hawaii_sunglasses_replace_glasses() -> void:
	var state := _make()
	var looks := state.looks
	looks.apply_save({"face": "none", "show_hat": true})
	var plain := HeroArt.compose("hawaii", "idle", looks).get_data()
	looks.apply_save({"face": "glasses", "show_hat": true})
	check_equal(looks.chosen("face"), "glasses", "選了眼鏡")
	check(HeroArt.compose("hawaii", "idle", looks).get_data() == plain, "戴著墨鏡時不畫眼鏡")
	looks.apply_save({"face": "glasses", "show_hat": false})
	var with_glasses := HeroArt.compose("hawaii", "idle", looks).get_data()
	looks.apply_save({"face": "none", "show_hat": false})
	check(HeroArt.compose("hawaii", "idle", looks).get_data() != with_glasses, "不戴帽子時眼鏡照常")


func test_many_coins_fly_as_a_few() -> void:
	var layer := CoinLayer.new()
	for amount: int in [1, 10, 12, 28]:
		layer.launch(amount, Vector2(200, 50))
		check_equal(layer.pending(), amount, "%d 金幣都算到" % amount)
		check(layer._coins.size() <= CoinLayer.MOST, "不會噴太多枚")
		layer.update_view(60.0)
		check_equal(layer.pending(), 0, "全部飛完")
	layer.free()


func test_removed_junk_in_save_is_harmless() -> void:
	var state := _make()
	state.apply_save({"collection": {"junk": {"old_junk": 5.0, "can": 2.0}}})
	check_equal(state.collection.unlocked_kinds(Collection.JUNK), 1, "圖鑑只算現在還有的")
	check_equal(state.collection.total(Collection.JUNK), 7, "撿過的總數不變")
	check_equal(state.to_save()["collection"]["junk"]["old_junk"], 5, "紀錄還留著")
