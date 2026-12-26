extends TestCase


func test_hero_values() -> void:
	var hero := GameData.load_file("hero.json")
	for key: String in ["walk_min_x", "walk_max_x", "walk_speed", "min_walk_distance", "fishing_x", "to_dock_speed",
			"pause_min_seconds", "pause_max_seconds", "cast_seconds", "magnet_y"]:
		check(hero.has(key) and hero[key] > 0, "hero.json 要有大於 0 的 %s" % key)
	check(hero["walk_max_x"] - hero["walk_min_x"] > hero["min_walk_distance"] * 2, "散步範圍夠寬")


func test_magnet_values_match_plan() -> void:
	var focus: Array = GameData.load_file("upgrades.json")["magnet"]["focus_seconds"]
	var reach: Array = GameData.load_file("upgrades.json")["magnet"]["range_pixels"]
	check_equal(reach, [12.0, 14.0, 16.0, 18.0, 21.0, 24.0, 27.0, 30.0, 32.0, 34.0], "吸引範圍 Lv1 到 Lv10")
	check_equal(focus, [60.0, 90.0, 120.0, 165.0, 210.0, 270.0, 330.0, 405.0, 490.0, 600.0], "集中力 Lv1 到 Lv10")
