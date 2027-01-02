extends TestCase

const CONFIG := {
	"walk_min_x": 140, "walk_max_x": 400, "walk_speed": 28, "min_walk_distance": 30,
	"dock_entry_x": 245, "fishing_x": 268, "to_dock_speed": 64,
	"pause_min_seconds": 1.0, "pause_max_seconds": 4.0, "cast_seconds": 0.8, "magnet_y": 224,
	"rest": {
		"spot_x": 180, "kinds": ["doze", "stretch", "drink", "house"],
		"min_seconds": 45, "max_seconds": 75, "house_min_seconds": 20, "house_max_seconds": 30,
		"stroll_min_seconds": 40, "stroll_max_seconds": 70,
	},
}


func _make(seed_value: int = 1) -> HeroLogic:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return HeroLogic.new(CONFIG, rng)


## 已經站在碼頭釣魚位置的人物
func _make_at_dock() -> HeroLogic:
	var hero := _make()
	hero.stand_on_dock()
	return hero


func test_goes_to_dock_before_casting() -> void:
	for start_x: float in [140.0, 400.0]:
		var hero := _make()
		hero.x = start_x
		check_equal(hero.start_fishing(60.0), true, "接受點擊")
		check_equal(hero.state, HeroLogic.State.GOING_TO_DOCK, "先走向碼頭")
		check_equal(hero.facing, 1 if start_x < 245.0 else -1, "面向碼頭")
		hero.advance(1.0)
		check(is_equal_approx(absf(hero.x - start_x), 64.0), "走路速度正確")
		check_equal(hero.line_progress, 0.0, "路上不拋竿")
		check_equal(hero.focus_left, 60.0, "路上不倒數")
		check_equal(hero.start_fishing(90.0), false, "路上再點不做事")
		check_equal(hero.focus_left, 60.0, "路上再點不改時間")
		check_equal(hero.top(), HeroLogic.SHORE_TOP, "還在岸上")
		hero.advance(2.5)
		check_equal(hero.state, HeroLogic.State.FISHING, "到了就開始釣")
		check_equal(hero.x, 268.0, "站在碼頭上")
		check_equal(hero.facing, 1, "釣魚時面向右")
		check_equal(hero.top(), HeroLogic.DOCK_TOP, "站在棧道前端")
		var walk_seconds := (absf(245.0 - start_x) + Vector2(23, HeroLogic.DOCK_TOP - HeroLogic.SHORE_TOP).length()) / 64.0
		check(is_equal_approx(hero.focus_left, 60.0 - (3.5 - walk_seconds)), "到達那一刻才開始倒數")


## 走上棧道和走回來都要沿著斜線，不能瞬間跳
func test_walks_along_dock_both_ways() -> void:
	var hero := _make()
	hero.x = 230.0
	hero.start_fishing(5.0)
	var last := Vector2(hero.x, hero.top())
	var biggest := 0.0
	var was_on_dock := false
	var returned := false
	for i in 400:
		hero.advance(0.05)
		var now := Vector2(hero.x, hero.top())
		biggest = maxf(biggest, now.distance_to(last))
		last = now
		if hero.dock_progress > 0.0:
			check_equal(is_equal_approx(hero.x, lerpf(245.0, 268.0, hero.dock_progress)), true, "走在棧道上")
			if hero.is_moving and hero.state == HeroLogic.State.WALKING:
				check_equal(hero.facing, -1, "走回岸上時面向左")
		was_on_dock = was_on_dock or hero.dock_progress >= 1.0
		returned = returned or (was_on_dock and hero.dock_progress <= 0.0)
	check(was_on_dock and returned, "有走到前端，也有走回岸上")
	check(biggest <= 64.0 * 0.05 + 0.01, "沒有瞬間移動，最多一次 %.2f" % biggest)


func test_click_while_leaving_dock_turns_back() -> void:
	var hero := _make_at_dock()
	while hero.dock_progress > 0.5:
		hero.advance(0.05)
	check_equal(hero.start_fishing(60.0), true, "走到一半可以再點")
	check_equal(hero.facing, 1, "轉身面向前端")
	hero.advance(0.5)
	check_equal(hero.state, HeroLogic.State.FISHING, "直接走回前端，不用先上岸")


func test_starts_walking_without_line() -> void:
	var hero := _make()
	check_equal(hero.state, HeroLogic.State.WALKING, "一開始是散步")
	check_equal(hero.line_progress, 0.0, "磁鐵收起")


func test_walks_pauses_and_stays_in_range() -> void:
	for seed_value in 20:
		var hero := _make(seed_value)
		var moved := 0
		var paused := 0
		var faced := {}
		var in_range := true
		var smooth := true
		for i in 6000:
			var before := hero.x
			hero.advance(0.05)
			in_range = in_range and hero.x >= 140.0 and hero.x <= 400.0
			smooth = smooth and absf(hero.x - before) <= 28 * 0.05 + 0.01
			if hero.is_moving:
				moved += 1
				faced[hero.facing] = true
			else:
				paused += 1
		check(in_range, "種子 %d：不可走出範圍" % seed_value)
		check(smooth, "種子 %d：不可瞬間移動" % seed_value)
		check(moved > 500 and paused > 500, "種子 %d：會走也會停（走 %d、停 %d）" % [seed_value, moved, paused])
		check_equal(faced.size(), 2, "種子 %d：左右都會走" % seed_value)


func test_fishing_stands_still_until_countdown_ends() -> void:
	var hero := _make_at_dock()
	check_equal(hero.start_fishing(60.0), true, "可以開始釣魚")
	var start_x := hero.x
	for i in 599:
		hero.advance(0.1)
	check_equal(hero.state, HeroLogic.State.FISHING, "59.9 秒時還在釣")
	check_equal(hero.x, start_x, "釣魚時不移動")
	check_equal(hero.line_progress, 1.0, "磁鐵垂到定位")
	hero.advance(0.11)
	check_equal(hero.state, HeroLogic.State.WALKING, "60 秒後回到散步")
	hero.advance(0.3)
	check(hero.line_progress > 0.0 and hero.line_progress < 1.0, "磁鐵正在收起")
	check_equal(hero.x, start_x, "收線時不移動")
	hero.advance(1.0)
	check_equal(hero.line_progress, 0.0, "磁鐵收好了")


func test_click_while_fishing_does_not_reset() -> void:
	var hero := _make_at_dock()
	hero.start_fishing(60.0)
	hero.advance(20.0)
	check_equal(hero.start_fishing(60.0), false, "釣魚中再點不做事")
	check(is_equal_approx(hero.focus_left, 40.0), "倒數沒有重置")
	check(is_equal_approx(hero.focus_ratio(), 40.0 / 60.0), "倒數條比例")


func test_can_fish_again_after_countdown() -> void:
	var hero := _make_at_dock()
	hero.start_fishing(60.0)
	hero.advance(60.2)
	check_equal(hero.start_fishing(90.0), true, "收線途中可以再開始")
	check_equal(hero.focus_left, 90.0, "使用新的時間")


func test_slow_updates_count_the_same_time() -> void:
	var hero := _make_at_dock()
	hero.start_fishing(60.0)
	for i in 59:
		hero.advance(1.0)
	check_equal(hero.state, HeroLogic.State.FISHING, "每秒更新一次，59 秒還在釣")
	hero.advance(1.0)
	check_equal(hero.state, HeroLogic.State.WALKING, "60 秒結束")


func test_magnet_ready_only_when_lowered_and_fishing() -> void:
	var hero := _make_at_dock()
	check_equal(hero.is_magnet_ready(), false, "散步時沒有磁鐵")
	hero.start_fishing(60.0)
	hero.advance(0.4)
	check_equal(hero.is_magnet_ready(), false, "還在往下垂")
	hero.advance(0.5)
	check_equal(hero.is_magnet_ready(), true, "垂到定位")
	check_equal(hero.magnet_center(), Vector2(306, 232), "磁鐵中心")
	hero.advance(59.2)
	check_equal(hero.is_magnet_ready(), false, "倒數結束就不再吸")


func test_keeps_reeling_from_lifted_magnet() -> void:
	var hero := _make_at_dock()
	hero.start_fishing(1.0)
	hero.advance(1.0)
	hero.keep_reeling_from(0.0)
	check_equal(hero.line_progress, 1.0, "磁鐵在定位")
	hero.keep_reeling_from(54.5)
	check(is_equal_approx(hero.line_progress, 0.5), "拉到一半就從一半接著收")
	hero.keep_reeling_from(500.0)
	check_equal(hero.line_progress, 0.0, "不會超過頂端")


func test_waits_for_catch_before_reeling_in() -> void:
	var hero := _make_at_dock()
	hero.start_fishing(60.0)
	hero.advance(59.0)
	hero.line_busy = true
	hero.advance(5.0)
	check_equal(hero.line_progress, 1.0, "還有垃圾時不收線")
	check_equal(hero.x, 268.0, "也不走開")
	hero.line_busy = false
	hero.advance(1.0)
	check_equal(hero.line_progress, 0.0, "上岸後才收線")


func test_same_seed_same_walk() -> void:
	var a := _make(5)
	var b := _make(5)
	for i in 500:
		a.advance(0.1)
		b.advance(0.1)
	check_equal(a.x, b.x, "相同種子走法相同")


## 釣完之後：休息、散步，然後想再休息。每一種休息都會輪到，而且不會連續兩次一樣
func test_rests_then_wants_to_rest_again() -> void:
	var hero := _make_at_dock()
	hero.house_x = 27.0
	var seen := {}
	var last := ""
	var biggest := 0.0
	for round_index in 30:
		hero.start_fishing(60.0, round_index > 0)
		while hero.state != HeroLogic.State.FISHING:
			hero.advance(0.1)
		while hero.state == HeroLogic.State.FISHING:
			hero.advance(0.1)
		check_equal(hero.is_auto, false, "釣完就不算自己去釣")
		var kind := hero.rest_kind
		check(kind != "" and kind != last, "選了和上次不同的休息：%s" % kind)
		last = kind
		seen[kind] = true
		var rested := 0.0
		var total := 0.0
		while not hero.wants_to_rest() and total < 400.0:
			var before := Vector2(hero.x, hero.top())
			hero.advance(0.1)
			biggest = maxf(biggest, before.distance_to(Vector2(hero.x, hero.top())))
			total += 0.1
			if hero.is_resting:
				rested += 0.1
				check_equal(hero.is_moving, false, "休息時不走動")
				var spot: float = {"house": 27.0}.get(kind, 180.0)
				check(is_equal_approx(hero.x, spot), "%s 在對的地方" % kind)
				check(kind == "house" or hero.hidden_ratio() == 0.0, "只有進小木屋才會看不見")
		var low := 20.0 if kind == "house" else 45.0
		var high := 30.0 if kind == "house" else 75.0
		check(rested > low - 0.3 and rested < high + 0.3, "%s 休息 %.1f 秒" % [kind, rested])
		check(total < 200.0, "休息加散步 %.1f 秒後想再休息" % total)
	check_equal(seen.size(), 4, "四種休息都有")
	check(biggest <= 28.0 * 0.1 + 0.01, "沒有瞬間移動，最多一次 %.2f" % biggest)


func test_click_interrupts_rest() -> void:
	for kind: String in ["doze", "stretch", "drink"]:
		var hero := _make()
		hero.rest_kind = kind
		hero.rest_left = 60.0
		while not hero.is_resting:
			hero.advance(0.1)
		check_equal(hero.start_fishing(60.0), true, "%s：休息中可以點" % kind)
		check_equal(hero.rest_kind, "", "馬上起來")
		check_equal(hero.is_resting, false, "不再休息")
		hero.advance(5.0)
		check_equal(hero.state, HeroLogic.State.FISHING, "去釣魚了")


func test_click_takes_over_auto_fishing() -> void:
	var hero := _make_at_dock()
	hero.start_fishing(60.0, true)
	hero.advance(40.0)
	check_equal(hero.is_auto, true, "人物自己去釣的")
	check_equal(hero.start_fishing(60.0, true), false, "不會自己重新開始")
	check(is_equal_approx(hero.focus_left, 20.0), "剩 20 秒")
	check_equal(hero.start_fishing(60.0), true, "玩家點了")
	check_equal(hero.is_auto, false, "改成玩家叫他釣的")
	check_equal(hero.focus_left, 60.0, "重新倒數")
	check_equal(hero.start_fishing(60.0), false, "再點就不做事")


func test_walks_in_and_out_of_house() -> void:
	var hero := _make()
	hero.house_x = 27.0
	hero.rest_kind = HeroLogic.REST_HOUSE
	hero.rest_left = 20.0
	while not hero.is_resting:
		hero.advance(0.1)
	hero.advance(0.25)
	check(hero.hidden_ratio() > 0.0 and hero.hidden_ratio() < 1.0, "慢慢走進去")
	hero.advance(5.0)
	check_equal(hero.hidden_ratio(), 1.0, "在裡面看不見")
	while hero.is_resting:
		hero.advance(0.1)
	check_equal(hero.hidden_ratio(), 0.0, "出來後看得見")


## 沒有躺椅時不會躺；有躺椅時會醒著躺和睡著，都在空地的位置
func test_lies_down_only_with_chair() -> void:
	var state := GameState.new(RandomNumberGenerator.new())
	var hero := state.hero
	for unlocked: bool in [false, true]:
		state.has_auto_fishing = unlocked
		var lying := {}
		var seen := {}
		for i in 60:
			hero.rest_again()
			# 離下次釣魚還很久，不然走到一半就要去釣魚，永遠等不到休息
			hero._break_left = 1000.0
			state.advance(0.0)
			while not hero.is_resting:
				hero.advance(0.1)
			seen[hero.rest_kind] = true
			if hero.is_lying():
				lying[hero.rest_kind] = true
				check_equal(hero.x, 132.0, "躺在躺椅的位置")
			while hero.is_resting:
				hero.advance(1.0)
			check_equal(hero.is_lying(), false, "休息完就起來")
		check_equal(seen.has(HeroLogic.REST_LOUNGE), unlocked, "有躺椅才會醒著躺")
		check_equal(lying.size(), 2 if unlocked else 0, "解鎖：%s，躺著的動作有幾種" % unlocked)


func test_click_gets_up_from_chair() -> void:
	var hero := _make()
	hero.has_chair = true
	hero.rest_kind = HeroLogic.REST_LOUNGE
	hero.rest_left = 60.0
	while not hero.is_resting:
		hero.advance(0.1)
	check_equal(hero.is_lying(), true, "躺著")
	check_equal(hero.start_fishing(60.0), true, "躺著也可以點")
	check_equal(hero.is_lying(), false, "馬上起來")


## 躺著的褲管和鞋子顏色是從每套衣服取的，不會取到邊線或透明
func test_every_outfit_has_leg_colors() -> void:
	var looks := Looks.new(GameData.load_file("looks.json"))
	for item: Dictionary in Wardrobe.new(GameData.load_file("skins.json")).find_slot("hero")["items"]:
		for rows: Rect2i in [HeroArt.PANTS_ROWS, HeroArt.SHOE_ROWS]:
			var color := HeroArt.main_color(HeroArt.picture(item["id"], "idle", looks), rows)
			check(color != HeroArt.INK and color.a == 1.0, "%s 的褲管和鞋子顏色" % item["name"])


## 每套衣服、每種髮型躺著時，頭和頭髮都不會穿到椅背下面
func test_lying_head_stays_on_chair() -> void:
	var looks := Looks.new(GameData.load_file("looks.json"))
	var offset := HeroArt.CUSHION_TOP
	var slope := (HeroArt.CUSHION_CORNER - offset).y / (HeroArt.CUSHION_CORNER - offset).x
	for item: Dictionary in Wardrobe.new(GameData.load_file("skins.json")).find_slot("hero")["items"]:
		for hair in looks.items("hair").size():
			looks.choose("hair", hair)
			var image := HeroArt.compose_lying(item["id"], looks, HeroBody.SIDE_CLOTH)
			var below := 0
			for x in int(HeroArt.CUSHION_CORNER.x):
				for y in range(ceili(offset.y + (x - offset.x) * slope), image.get_height()):
					below += 1 if image.get_pixel(x, y).a > 0.0 else 0
			check_equal(below, 0, "%s 髮型 %d 收在椅背上" % [item["name"], hair])
			check(image.get_used_rect().position.y >= 0 and image.get_used_rect().size.y > 25, "頭還完整")


## 用遊戲真正的設定跑很久：除了釣魚，人物不會停在棧道上。有沒有躺椅都一樣
func test_never_stuck_on_dock() -> void:
	for round_number in 20:
		var rng := RandomNumberGenerator.new()
		rng.seed = round_number
		var hero := HeroLogic.new(GameData.load_file("hero.json"), rng)
		hero.has_chair = round_number % 2 == 0
		hero.set_break_seconds(120.0)
		var idle := 0.0
		var longest := 0.0
		for i in 12000:
			if hero.wants_to_fish():
				hero.start_fishing(20.0, true)
			elif hero.wants_to_rest():
				hero.rest_again()
			hero.advance(0.1)
			if hero.is_resting:
				check(hero.dock_progress <= 0.0, "不會在棧道上休息")
			var is_waiting := hero.dock_progress > 0.0 and hero.state == HeroLogic.State.WALKING
			idle = idle + 0.1 if is_waiting else 0.0
			longest = maxf(longest, idle)
		check(longest < 8.0, "很快就走回岸上，最久 %.1f 秒" % longest)
