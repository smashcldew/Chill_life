extends TestCase

const CONFIG := {
	"walk_min_x": 140, "walk_max_x": 400, "walk_speed": 28, "min_walk_distance": 30,
	"dock_entry_x": 245, "fishing_x": 268, "to_dock_speed": 64,
	"pause_min_seconds": 1.0, "pause_max_seconds": 4.0, "cast_seconds": 0.8, "magnet_y": 224,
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
	check_equal(hero.magnet_center(), Vector2(320, 232), "磁鐵中心")
	hero.advance(59.2)
	check_equal(hero.is_magnet_ready(), false, "倒數結束就不再吸")


func test_keeps_reeling_from_lifted_magnet() -> void:
	var hero := _make_at_dock()
	hero.start_fishing(1.0)
	hero.advance(1.0)
	hero.keep_reeling_from(0.0)
	check_equal(hero.line_progress, 1.0, "磁鐵在定位")
	hero.keep_reeling_from(66.0)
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
