extends TestCase

const MAGNET := Vector2(164, 116)


func _make(seed_value: int = 1) -> JunkField:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var field := JunkField.new(GameData.load_file("junk.json"), rng)
	field.magnet_range = 12.0
	return field


func _put(field: JunkField, x: float, y: float) -> Junk:
	var junk := Junk.new()
	junk.kind = {"id": "boot", "coins": 4.0}
	junk.x = x
	junk.y = y
	field.junks.append(junk)
	return junk


func test_spawns_every_8_seconds_from_edges() -> void:
	var field := _make()
	field.advance(7.9, false, MAGNET)
	check_equal(field.junks.size(), 0, "7.9 秒還沒有")
	field.advance(0.2, false, MAGNET)
	check_equal(field.junks.size(), 1, "8 秒出現一個")
	var junk := field.junks[0]
	check(junk.x < 0.0 or junk.x > 240.0, "從畫面外漂進來")


func test_capacity_is_six() -> void:
	var field := _make()
	for i in 6:
		_put(field, 100.0 + i, 90.0)
	field.advance(8.5, false, MAGNET)
	check_equal(field.junks.size(), 6, "滿 6 個就不再出現")


func test_drifts_across_in_24_seconds_and_disappears() -> void:
	var field := _make()
	var junk := _put(field, -8.0, 100.0)
	field.advance(23.5, false, MAGNET)
	check(junk in field.junks, "23.5 秒時還在")
	check(junk.x > 230.0, "快漂到另一側")
	field.advance(0.7, false, MAGNET)
	check(junk not in field.junks, "漂出畫面就消失")


func test_not_caught_when_magnet_is_up() -> void:
	var field := _make()
	var junk := _put(field, 100.0, 116.0)
	var got := []
	field.collected.connect(func(kind: Dictionary, _at: Vector2) -> void: got.append(kind))
	field.advance(13.0, false, MAGNET)
	check(junk not in field.junks or junk.state == Junk.State.DRIFTING, "沒釣魚時不會被吸")
	check_equal(got, [], "沒有金幣")


func test_caught_inside_range_and_reeled_up_line() -> void:
	var field := _make()
	var junk := _put(field, 100.0, 116.0)
	var got := []
	field.collected.connect(func(kind: Dictionary, at: Vector2) -> void: got.append([kind["coins"], at.x]))
	var states := {}
	for i in 400:
		field.advance(0.05, true, MAGNET)
		states[junk.state] = true
		if junk.state == Junk.State.REELING:
			check(is_equal_approx(junk.x, 164.0), "沿著釣線往上")
	check_equal(states.size(), 3, "漂流、被吸、拉上岸都有發生")
	check_equal(got, [[4.0, 164.0]], "只拿到一次金幣")
	check(junk not in field.junks, "上岸後消失")


func test_outside_range_drifts_past() -> void:
	for y: float in [116.0 - 15.0, 116.0 + 15.0]:
		var field := _make()
		var junk := _put(field, 100.0, y)
		for i in 240:
			field.advance(0.05, true, MAGNET)
			check(junk.state == Junk.State.DRIFTING, "範圍外不會被吸")


func test_bigger_range_reaches_farther() -> void:
	var field := _make()
	field.magnet_range = 34.0
	var junk := _put(field, 164.0, 140.0)
	field.advance(0.05, true, MAGNET)
	check_equal(junk.state, Junk.State.PULLED, "範圍 34 吸得到距離 24 的垃圾")


func test_already_pulled_junk_is_collected_after_countdown() -> void:
	var field := _make()
	var got := []
	field.collected.connect(func(kind: Dictionary, _at: Vector2) -> void: got.append(kind["coins"]))
	_put(field, 164.0, 110.0)
	field.advance(0.05, true, MAGNET)
	check_equal(field.is_catching(), true, "正在吸")
	field.advance(3.0, false, MAGNET)
	check_equal(got, [4.0], "倒數結束也會拉上岸")
	check_equal(field.is_catching(), false, "沒有正在吸的")


func test_first_level_reaches_about_a_third() -> void:
	var field := _make(4)
	var count := [0]
	field.collected.connect(func(_kind: Dictionary, _at: Vector2) -> void: count[0] += 1)
	for i in 4000:
		field.advance(1.0, true, MAGNET)
	var ratio: float = count[0] / (4000.0 / 8.0)
	check(ratio > 0.25 and ratio < 0.48, "Lv1 約吸到三分之一，實際 %.2f" % ratio)


func test_kinds_match_plan() -> void:
	var expected := {"can": [1.0, 45.0], "bottle": [2.0, 30.0], "boot": [4.0, 18.0], "gear": [10.0, 7.0]}
	var kinds: Array = GameData.load_file("junk.json")["kinds"]
	check_equal(kinds.size(), 4, "4 種垃圾")
	for kind: Dictionary in kinds:
		check_equal([kind["coins"], kind["weight"]], expected[kind["id"]], "%s 的金幣和機率" % kind["name"])
		check(ResourceLoader.exists("res://assets/sprites".path_join(kind["sprite"])), "%s 有圖片" % kind["name"])
