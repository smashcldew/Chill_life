extends TestCase


func _make(xp: int) -> Hud:
	var hud := Hud.new()
	hud.state = GameState.new(RandomNumberGenerator.new())
	hud.state.set_progress(3, 0)
	hud.state.progress.xp = xp
	hud.update_view(0.0, false)
	return hud


func test_bar_starts_at_saved_progress() -> void:
	var hud := _make(20)
	check(is_equal_approx(hud._shown, 3.0 + hud.state.progress.xp_ratio()), "一開始直接顯示目前的經驗")
	hud.free()


func test_bar_waits_for_orb_then_grows_little_by_little() -> void:
	var hud := _make(0)
	hud.state.progress.add_xp(30)
	hud.update_view(0.5, true)
	check_equal(hud._shown, 3.0, "光球還在飛時不變")
	hud.receive_xp()
	var goal := 3.0 + hud.state.progress.xp_ratio()
	var last := 3.0
	for i in 7:
		hud.update_view(0.1, false)
		check(hud._shown > last and hud._shown < goal, "一點一點增加")
		last = hud._shown
	hud.update_view(0.2, false)
	check(is_equal_approx(hud._shown, goal), "最後停在正確的位置")
	hud.free()


func test_level_changes_only_when_bar_is_full() -> void:
	var hud := _make(80)
	var levels := []
	hud.level_shown.connect(func(level: int) -> void: levels.append(level))
	hud.state.progress.add_xp(30)
	check_equal(hud.state.progress.level, 4, "實際上已經升級")
	hud.update_view(0.01, false)
	check_equal(hud._shown_level(), 3, "經驗條還沒滿，先顯示舊等級")
	for i in 20:
		hud.update_view(0.05, false)
	check_equal(hud._shown_level(), 4, "長滿後換成新等級")
	check_equal(levels, [4], "升級的字只跳一次")
	hud.free()
