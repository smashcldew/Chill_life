extends TestCase


func _make(seed_value: int = 1) -> FishPond:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return FishPond.new(GameData.load_file("fish.json"), rng)


func test_starts_with_three_fish_inside_screen() -> void:
	for seed_value in 30:
		var pond := _make(seed_value)
		check_equal(pond.fishes.size(), 3, "一開始有 3 條")
		for fish in pond.fishes:
			check(fish.x >= 0.0 and fish.x <= 224.0, "一開始就在畫面內")


func test_does_not_exceed_capacity() -> void:
	var pond := _make()
	pond.advance(1000.0)
	check_equal(pond.fishes.size(), 3, "滿了就不再刷新")


func test_spawns_after_75_seconds() -> void:
	var pond := _make()
	pond.advance(500.0)
	pond.remove(pond.fishes[0])
	pond.advance(74.9)
	check_equal(pond.fishes.size(), 2, "有空位後要重新等，74.9 秒還沒有")
	pond.advance(0.2)
	check_equal(pond.fishes.size(), 3, "75 秒後來一條")


func test_small_steps_spawn_at_same_time() -> void:
	var pond := _make()
	pond.fishes.clear()
	for i in 1495:
		pond.advance(0.05)
	check_equal(pond.fishes.size(), 0, "74.75 秒還沒有")
	for i in 10:
		pond.advance(0.05)
	check_equal(pond.fishes.size(), 1, "75.25 秒有一條")


func test_long_step_spawns_several() -> void:
	var pond := _make()
	pond.fishes.clear()
	pond.advance(151.0)
	check_equal(pond.fishes.size(), 2, "151 秒來兩條")


func test_new_fish_swims_in_from_outside() -> void:
	for seed_value in 20:
		var pond := _make(seed_value)
		pond.fishes.clear()
		pond.advance(75.0)
		var fish := pond.fishes[0]
		check(fish.x <= -16.0 or fish.x >= 240.0, "從畫面外出現")
		pond.advance(4.0)
		check(fish.x > -16.0 and fish.x < 240.0, "會游進畫面")


func test_fish_stay_in_water() -> void:
	for seed_value in 10:
		var pond := _make(seed_value)
		var inside := true
		var turned := {}
		for i in 3000:
			pond.advance(0.1)
			for fish in pond.fishes:
				var at := pond.position_of(fish)
				inside = inside and at.x >= 0.0 and at.x <= 224.0 and at.y >= 74.0 and at.y <= 146.0
				turned[fish.direction] = true
		check(inside, "種子 %d：魚一直在水裡" % seed_value)
		check_equal(turned.size(), 2, "種子 %d：兩個方向都會游" % seed_value)


func test_same_seed_same_fish() -> void:
	var a := _make(9)
	var b := _make(9)
	a.advance(30.0)
	b.advance(30.0)
	for i in 3:
		check_equal(a.fishes[i].kind["id"], b.fishes[i].kind["id"], "種類相同")
		check_equal(a.fishes[i].x, b.fishes[i].x, "位置相同")


func test_kind_chances_match_plan() -> void:
	var kinds: Array = GameData.load_file("fish.json")["kinds"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var counts := {}
	for i in 20000:
		var id: String = WeightedPick.pick(kinds, rng)["id"]
		counts[id] = counts.get(id, 0) + 1
	var expected := {"blue": 0.50, "orange": 0.30, "puffer": 0.15, "angel": 0.05}
	for id: String in expected:
		var ratio: float = counts.get(id, 0) / 20000.0
		check(absf(ratio - expected[id]) < 0.015, "%s 出現機率 %.3f" % [id, ratio])
