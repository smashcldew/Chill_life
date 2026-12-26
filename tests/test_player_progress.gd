extends TestCase


func _make() -> PlayerProgress:
	return PlayerProgress.new(GameData.load_file("levels.json"))


func test_xp_table_matches_plan() -> void:
	var progress := _make()
	var expected := {1: 20, 2: 50, 3: 85, 4: 120, 5: 160, 6: 205, 7: 250, 8: 300, 9: 350, 10: 400, 15: 675, 20: 985}
	for level: int in expected:
		check_equal(progress.xp_needed(level), expected[level], "Lv%d 升級所需" % level)


func test_level_up_keeps_leftover() -> void:
	var progress := _make()
	check_equal(progress.add_xp(19), 0, "19 還沒升級")
	check_equal(progress.level, 1, "還是 Lv1")
	check_equal(progress.add_xp(4), 1, "升 1 級")
	check_equal(progress.level, 2, "變 Lv2")
	check_equal(progress.xp, 3, "多的經驗值留到下一級")


func test_exact_amount_levels_up() -> void:
	var progress := _make()
	progress.add_xp(20)
	check_equal(progress.level, 2, "剛好滿就升級")
	check_equal(progress.xp, 0, "從 0 開始")


func test_many_levels_at_once() -> void:
	var progress := _make()
	check_equal(progress.add_xp(20 + 50 + 85 + 7), 3, "一次升 3 級")
	check_equal(progress.level, 4, "變 Lv4")
	check_equal(progress.xp, 7, "剩下的經驗值")
