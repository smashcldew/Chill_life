extends TestCase


func _make(seed_value: int = 1, scene := "lake") -> FishPond:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return FishPond.new(GameData.load_file("fish.json"), scene, rng)


func test_starts_empty_then_one_every_30_seconds() -> void:
	var pond := _make()
	check_equal(pond.fishes.size(), 0, "一開始沒有魚")
	for expected in range(1, 15):
		pond.advance(30.1)
		check_equal(pond.fishes.size(), expected, "每 30 秒來一條")


func test_does_not_exceed_capacity() -> void:
	var pond := _make()
	pond.advance(1000.0)
	check_equal(pond.fishes.size(), 15, "最多 15 條，滿了就不再刷新")


func test_spawns_after_30_seconds() -> void:
	var pond := _make()
	pond.advance(500.0)
	pond.remove(pond.fishes[0])
	pond.advance(29.9)
	check_equal(pond.fishes.size(), 14, "有空位後要重新等，29.9 秒還沒有")
	pond.advance(0.2)
	check_equal(pond.fishes.size(), 15, "30 秒後來一條")


func test_small_steps_spawn_at_same_time() -> void:
	var pond := _make()
	for i in 595:
		pond.advance(0.05)
	check_equal(pond.fishes.size(), 0, "29.75 秒還沒有")
	for i in 10:
		pond.advance(0.05)
	check_equal(pond.fishes.size(), 1, "30.25 秒有一條")


func test_long_step_spawns_several() -> void:
	var pond := _make()
	pond.advance(61.0)
	check_equal(pond.fishes.size(), 2, "61 秒來兩條")


func test_new_fish_swims_in_from_outside() -> void:
	for seed_value in 20:
		var pond := _make(seed_value)
		pond.advance(30.0)
		var fish := pond.fishes[0]
		check(fish.x <= -fish.width() or fish.x >= 480.0, "從畫面外出現")
		pond.advance(4.0)
		check(fish.x > -fish.width() and fish.x < 480.0, "會游進畫面")


func test_fish_stay_in_water() -> void:
	# 每個場景的魚大小不同，深海的皇帶魚特別長
	var scenes: Array = GameData.load_file("scenes.json")["scenes"]
	for seed_value in 10:
		var pond := _make(seed_value, scenes[seed_value % scenes.size()]["id"])
		var inside := true
		var turned := {}
		# 先放滿 15 條，並讓牠們都游進畫面
		for i in 1000:
			pond.advance(0.5)
		for i in 3000:
			pond.advance(0.1)
			for fish in pond.fishes:
				var at := pond.position_of(fish)
				inside = inside and at.x >= 0.0 and at.x <= 480.0 - fish.width() and at.y >= 172.0 and at.y + fish.height() <= 294.0
				turned[fish.direction] = true
		check(inside, "種子 %d：魚一直在水裡" % seed_value)
		check_equal(turned.size(), 2, "種子 %d：兩個方向都會游" % seed_value)


func test_same_seed_same_fish() -> void:
	var a := _make(9)
	var b := _make(9)
	a.advance(100.0)
	b.advance(100.0)
	for i in 3:
		check_equal(a.fishes[i].kind["id"], b.fishes[i].kind["id"], "種類相同")
		check_equal(a.fishes[i].x, b.fishes[i].x, "位置相同")


func test_kind_chances_match_plan() -> void:
	var kinds: Array = GameData.load_file("fish.json")["kinds"].filter(
			func(kind: Dictionary) -> bool: return kind["scene"] == "lake")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var counts := {}
	for i in 20000:
		var id: String = WeightedPick.pick(kinds, rng)["id"]
		counts[id] = counts.get(id, 0) + 1
	var expected := {"blue": 0.40, "orange": 0.30, "catfish": 0.13, "puffer": 0.10, "koi": 0.05, "angel": 0.02}
	for id: String in expected:
		var ratio: float = counts.get(id, 0) / 20000.0
		check(absf(ratio - expected[id]) < 0.015, "%s 出現機率 %.3f" % [id, ratio])
