extends TestCase


func _make() -> Looks:
	return Looks.new(GameData.load_file("looks.json"))


func _outfits() -> Array:
	return Wardrobe.new(GameData.load_file("skins.json")).slots[0]["items"]


func test_choices_wrap_around() -> void:
	var looks := _make()
	for part in Looks.PARTS:
		var first := looks.chosen(part)
		looks.step(part, -1)
		check(looks.chosen(part) != first, "%s 往前換" % part)
		looks.step(part, 1)
		check_equal(looks.chosen(part), first, "%s 換回來" % part)
		for i in looks.items(part).size():
			looks.step(part, 1)
		check_equal(looks.chosen(part), first, "%s 繞一圈回到原本的" % part)


func test_save_keeps_looks_and_ignores_unknown() -> void:
	var state := GameState.new(RandomNumberGenerator.new())
	state.looks.apply_save({"hair": "pony", "hair_color": "pink", "skin_color": "deep", "eyes": "no_such", "face": 3.0, "show_hat": "否"})
	check_equal(state.looks.chosen("hair"), "pony", "髮型")
	check_equal(state.looks.chosen("skin_color"), "deep", "膚色")
	check_equal(state.looks.chosen("eyes"), "round", "不認得的用預設")
	check_equal(state.looks.chosen("face"), "none", "型別不對用預設")
	check_equal(state.looks.show_hat, true, "帽子預設顯示")
	state.looks.show_hat = false
	var again := GameState.new(RandomNumberGenerator.new())
	again.apply_save(state.to_save())
	check_equal(again.looks.to_save(), state.looks.to_save(), "存了再讀，長相一樣")
	again.apply_save({"coins": 5.0})
	check_equal(again.looks.to_save(), _make().to_save(), "舊存檔沒有長相，用預設")
	again.apply_save({"looks": {"hair": "bun", "mouth": "open"}})
	check_equal(again.looks.chosen("hair"), "bun", "髮型還在")
	check_equal(again.looks.chosen("head"), "oval", "沒有臉型就用預設")
	check_equal(again.looks.chosen("brows"), "none", "舊存檔沒有眉毛")
	check_equal(again.looks.chosen("mouth"), "smile", "張嘴不能當成長相")
	again.apply_save({"looks": {"mouth": "small", "hair": "bun"}})
	check_equal(again.looks.chosen("mouth"), "smile", "已拿掉的小圓嘴改回微笑")
	check_equal(again.looks.chosen("hair"), "bun", "其他長相不受影響")
	check_equal(again.looks.to_save()["mouth"], "smile", "再存檔時也是微笑")


func test_shuffle_leaves_hat_alone() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var looks := _make()
	looks.show_hat = false
	var seen := {}
	for i in 30:
		looks.shuffle(rng)
		seen[looks.key()] = true
	check(seen.size() > 25, "每次都不一樣")
	check_equal(looks.show_hat, false, "帽子開關不變")


## 換衣服不影響長相，換長相也不影響衣服
func test_outfit_and_looks_are_separate() -> void:
	var state := GameState.new(RandomNumberGenerator.new())
	state.coins = 1000
	state.looks.step("hair", 4)
	var looks := state.looks.key()
	state.buy_skin("hero", "frog")
	check_equal(state.looks.key(), looks, "買衣服後長相不變")
	state.looks.step("eyes", 1)
	check_equal(state.wardrobe.using("hero"), "frog", "換長相後衣服不變")


## 每個選項在每種姿勢都要真的有變化，圖不可以少
func test_every_choice_changes_the_picture() -> void:
	for pose: String in HeroBody.POSES:
		for part in Looks.PARTS:
			var looks := _make()
			if part == "brows":
				# 瀏海會擋住眉毛，用光頭才每種都看得到
				looks.apply_save({"hair": "bald"})
			var pictures := {}
			for i in looks.items(part).size():
				looks.choose(part, i)
				var data := HeroArt.compose("default", pose, looks).get_data()
				var title := "%s %s %s" % [pose, part, looks.chosen(part)]
				# 笑瞇眼看不到眼珠；側面時有些臉部看不到，由設計決定
				check(not pictures.has(data) or part == "face", title)
				pictures[data] = true


func test_every_outfit_works_with_and_without_hat() -> void:
	var looks := _make()
	for item: Dictionary in _outfits():
		for pose: String in HeroBody.POSES:
			looks.show_hat = true
			var with_hat := HeroArt.compose(item["id"], pose, looks)
			looks.show_hat = false
			var without := HeroArt.compose(item["id"], pose, looks)
			check_equal(with_hat.get_size(), Vector2i(HeroBody.SIZE), "大小")
			check(with_hat.get_used_rect().size.y > 30, "%s %s 有圖" % [item["name"], pose])
			check_equal(with_hat.get_data() != without.get_data(), HeroArt.has_hat(item["id"]), "%s %s 的帽子" % [item["name"], pose])
	check_equal(HeroArt.has_hat("default"), false, "連帽衫沒有護目鏡")


## 舉竿時張嘴：蓋過玩家選的嘴巴，每種臉型都一樣
func test_open_mouth_replaces_chosen_one() -> void:
	var looks := _make()
	for head in looks.items("head").size():
		looks.choose("head", head)
		var opened := {}
		for mouth in looks.items("mouth").size():
			looks.choose("mouth", mouth)
			var shout := HeroArt.compose("default", "fish", looks, Rect2i(), "open").get_data()
			check(shout != HeroArt.compose("default", "fish", looks).get_data(), "%s 張嘴看得出來" % looks.key())
			opened[shout] = true
		check_equal(opened.size(), 1, "張嘴時和選哪種嘴巴無關")


func test_beard_fits_every_head() -> void:
	var looks := _make()
	for head in looks.items("head").size():
		looks.choose("head", head)
		for pose: String in HeroBody.POSES:
			looks.choose("face", 0)
			var plain := HeroArt.compose("default", pose, looks).get_data()
			looks.choose("face", 3)
			check(HeroArt.compose("default", pose, looks).get_data() != plain, "%s %s 有鬍子" % [looks.chosen("head"), pose])


## 眉毛跟著髮色，而且只畫在額頭上，不會蓋到瀏海、眼睛和眼鏡
func test_brows_follow_hair_color_and_stay_on_skin() -> void:
	var looks := _make()
	for hair in looks.items("hair").size():
		looks.choose("hair", hair)
		for face in looks.items("face").size():
			looks.choose("face", face)
			for pose: String in HeroBody.POSES:
				looks.choose("brows", 0)
				var plain := HeroArt.compose("default", pose, looks)
				var skin: Array = looks.items("skin_color")[0]["colors"]
				for brows in range(1, looks.items("brows").size()):
					looks.choose("brows", brows)
					var image := HeroArt.compose("default", pose, looks)
					var is_clean := true
					for y in image.get_height():
						for x in image.get_width():
							if image.get_pixel(x, y) != plain.get_pixel(x, y) \
									and plain.get_pixel(x, y).to_html(false) not in [skin[2], skin[3]]:
								is_clean = false
					check(is_clean, "%s %s 眉毛沒有蓋到別的東西" % [looks.key(), pose])
	looks.apply_save({"hair": "bald", "brows": looks.items("brows")[1]["id"]})
	var mint := HeroArt.compose("default", "idle", looks).get_data()
	looks.step("hair_color", 1)
	check(HeroArt.compose("default", "idle", looks).get_data() != mint, "眉毛跟著髮色")


## 換色後不可以留下圖檔裡原本的顏色
func test_colors_are_fully_replaced() -> void:
	var looks := _make()
	looks.choose("hair_color", 9)
	looks.choose("skin_color", 7)
	looks.choose("eye_color", 7)
	for pose: String in HeroBody.POSES:
		var image := HeroArt.compose("default", pose, looks)
		var left := {}
		for y in image.get_height():
			for x in image.get_width():
				if image.get_pixel(x, y).a > 0.0:
					left[image.get_pixel(x, y).to_html(false)] = true
		for part in Looks.COLOR_PARTS:
			var target: Array = looks.items(part)[looks.chosen_index(part)]["colors"]
			for color: String in looks.config[part]["source"]:
				check(color in target or not left.has(color), "%s 還有 %s" % [pose, color])


## 瀏海和嘴巴都不可以把鏡框蓋掉幾格
func test_glasses_are_never_cut_by_hair() -> void:
	var looks := Looks.new(GameData.load_file("looks.json"))
	for pose: String in ["idle", "fish", "side_1", "side_2"]:
		var glasses := HeroArt._layer("face_glasses_%s" % pose)
		var lens := HeroArt.LENS_SIDE if pose.begins_with("side") else HeroArt.LENS_FRONT
		for hair: Dictionary in looks.config["hair"]:
			looks.apply_save({"face": "glasses", "hair": hair["id"], "show_hat": false})
			var image := HeroArt.compose("default", pose, looks)
			var missing := 0
			for y in range(lens.position.y, lens.end.y):
				for x in range(lens.position.x, lens.end.x):
					if glasses.get_pixel(x, y).a > 0.0 and image.get_pixel(x, y) != glasses.get_pixel(x, y):
						missing += 1
			check_equal(missing, 0, "%s %s 鏡框少了幾格" % [hair["name"], pose])
