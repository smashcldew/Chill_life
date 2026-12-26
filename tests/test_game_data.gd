extends TestCase


func test_hero_values() -> void:
	var hero := GameData.load_file("hero.json")
	for key: String in ["walk_min_x", "walk_max_x", "walk_speed", "min_walk_distance", "fishing_x", "to_dock_speed",
			"pause_min_seconds", "pause_max_seconds", "cast_seconds", "magnet_y"]:
		check(hero.has(key) and hero[key] > 0, "hero.json 要有大於 0 的 %s" % key)
	check(hero["walk_max_x"] - hero["walk_min_x"] > hero["min_walk_distance"] * 2, "散步範圍夠寬")
