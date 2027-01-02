extends TestCase

const MAGNET := Vector2(274, 244)


func _make(seed_value: int = 1) -> JunkField:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var field := JunkField.new(GameData.load_file("junk.json"), "lake", rng)
	field.magnet_range = 24.0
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
	check(junk.x < 0.0 or junk.x > 480.0, "從畫面外漂進來")


func test_capacity_is_six() -> void:
	var field := _make()
	for i in 6:
		_put(field, 200.0 + i, 190.0)
	field.advance(8.5, false, MAGNET)
	check_equal(field.junks.size(), 6, "滿 6 個就不再出現")


func test_drifts_across_in_24_seconds_and_disappears() -> void:
	var field := _make()
	var junk := _put(field, -16.0, 200.0)
	field.advance(23.5, false, MAGNET)
	check(junk in field.junks, "23.5 秒時還在")
	check(junk.x > 460.0, "快漂到另一側")
	field.advance(0.7, false, MAGNET)
	check(junk not in field.junks, "漂出畫面就消失")


func test_not_caught_when_magnet_is_up() -> void:
	var field := _make()
	var junk := _put(field, 200.0, 244.0)
	var got := []
	field.collected.connect(func(kind: Dictionary, _at: Vector2) -> void: got.append(kind))
	field.advance(13.0, false, MAGNET)
	check(junk not in field.junks or junk.state == Junk.State.DRIFTING, "沒釣魚時不會被吸")
	check_equal(got, [], "沒有金幣")


func test_caught_inside_range_and_reeled_up_line() -> void:
	var field := _make()
	var junk := _put(field, 200.0, 244.0)
	var got := []
	field.collected.connect(func(kind: Dictionary, _at: Vector2) -> void: got.append(kind["coins"]))
	var states := {}
	for i in 400:
		field.advance(0.05, true, MAGNET)
		states[junk.state] = true
		if junk.state == Junk.State.REELING:
			check(is_equal_approx(junk.x, 274.0), "沿著釣線往上")
	check_equal(states.size(), 4, "漂流、被吸、拉上岸都有發生")
	check_equal(got, [4.0], "只拿到一次金幣")
	check(junk not in field.junks, "上岸後消失")


func test_outside_range_drifts_past() -> void:
	for y: float in [244.0 - 30.0, 244.0 + 30.0]:
		var field := _make()
		var junk := _put(field, 200.0, y)
		for i in 240:
			field.advance(0.05, true, MAGNET)
			check(junk.state == Junk.State.DRIFTING, "範圍外不會被吸")


func test_bigger_range_reaches_farther() -> void:
	var field := _make()
	field.magnet_range = 68.0
	var junk := _put(field, 274.0, 292.0)
	field.advance(0.05, true, MAGNET)
	check_equal(junk.state, Junk.State.PULLED, "範圍 68 吸得到距離 48 的垃圾")


func test_already_pulled_junk_is_collected_after_countdown() -> void:
	var field := _make()
	var got := []
	field.collected.connect(func(kind: Dictionary, _at: Vector2) -> void: got.append(kind["coins"]))
	_put(field, 274.0, 232.0)
	field.advance(0.05, true, MAGNET)
	check_equal(field.is_catching(), true, "正在吸")
	field.advance(6.0, false, MAGNET)
	check_equal(got, [4.0], "倒數結束也會拉上岸")
	check_equal(field.is_catching(), false, "沒有正在吸的")


func test_hauls_slowly_holds_then_tosses_overhead() -> void:
	var field := _make()
	field.toss_to = Vector2(292, 30)
	var got := []
	var splashes := []
	field.collected.connect(func(_kind: Dictionary, at: Vector2) -> void: got.append(at))
	field.surfaced.connect(func(x: float) -> void: splashes.append(x))
	var first := _put(field, 274.0, 252.0)
	field.advance(0.3, true, MAGNET)
	check(field.is_reeling() and field.lift > 0.0, "吸到後磁鐵跟著往上")
	check(is_equal_approx(first.y, MAGNET.y + JunkField.HANG.y - field.lift), "垃圾掛在磁鐵下面")
	var second := _put(field, 292.0, 254.0)
	second.direction = 0
	field.advance(0.8, true, MAGNET)
	check(field.is_reeling() and splashes.is_empty(), "慢慢收，還沒到水面")
	field.advance(0.5, true, MAGNET)
	check(field.is_reeling() and splashes.is_empty(), "到水面先停一下")
	field.advance(0.4, true, MAGNET)
	check_equal(splashes, [274.0], "拉出水面時有一次水花")
	check_equal(Vector2(first.x, first.y), Vector2(292, 30), "垃圾在頭上")
	check_equal(second.state, Junk.State.DRIFTING, "這段時間不吸新的")
	field.advance(0.4, true, MAGNET)
	check_equal(got, [Vector2(292, 30)], "在頭上變成金幣")
	check(field.lift > 0.0, "磁鐵從竿尖重新放下")
	field.magnet_range = 60.0
	field.advance(1.0, true, MAGNET)
	check(field.lift > 0.0 and field.lift < 68.0, "碰到水面後慢慢沉")
	check_equal(second.state, Junk.State.DRIFTING, "沉到定位之前不吸")
	field.advance(1.0, true, MAGNET)
	check(second.state != Junk.State.DRIFTING, "磁鐵放回去後繼續吸")


func test_second_junk_keeps_drifting_while_first_is_caught() -> void:
	var field := _make()
	var got := []
	field.collected.connect(func(kind: Dictionary, _at: Vector2) -> void: got.append(kind["id"]))
	var first := _put(field, 274.0, 252.0)
	var second := _put(field, 264.0, 234.0)
	second.kind = {"id": "can", "coins": 1.0}
	var last_x := second.x
	while first in field.junks:
		field.advance(0.05, true, MAGNET)
		check_equal(second.state, Junk.State.DRIFTING, "第二個沒有被吸住")
		check(second.x > last_x, "第二個一直往前漂，不會停下來")
		last_x = second.x
	check_equal(second.y, 234.0, "第二個留在原本的深度")
	check_equal(got, ["boot"], "只拿到第一個")


func test_second_junk_is_caught_after_magnet_returns() -> void:
	var field := _make()
	field.magnet_range = 68.0
	var count := [0]
	field.collected.connect(func(_kind: Dictionary, _at: Vector2) -> void: count[0] += 1)
	_put(field, 274.0, 252.0)
	var second := _put(field, 236.0, 244.0)
	field.advance(4.4, true, MAGNET)
	check_equal(count[0], 1, "先拿到第一個")
	check(second.state != Junk.State.DRIFTING, "磁鐵放回去後，還在範圍內的才開始吸")
	field.advance(6.0, false, MAGNET)
	check_equal(count[0], 2, "第二個也上岸")
	check_equal(field.lift, 0.0, "磁鐵回到定位")


## 滿級時，不管漂在哪個深度、從哪邊來、上下浮動到哪裡，都要吸得到
func test_max_range_reaches_every_depth() -> void:
	var state := GameState.new(RandomNumberGenerator.new())
	check_equal(state.hero.magnet_center(), MAGNET, "測試用的磁鐵位置和遊戲一樣")
	var values: Array = state.upgrades.find_equipment("magnet")["params"][0]["values"]
	var drift: Dictionary = GameData.load_file("junk.json")["drift"]
	for y in range(int(drift["min_y"]), int(drift["max_y"]) + 1, 10):
		for direction: int in [1, -1]:
			for phase in 8:
				var field := _make()
				field.magnet_range = values[-1] * GameState.RANGE_PIXELS
				var junk := _put(field, 274.0 - 100.0 * direction, y)
				junk.direction = direction
				junk.bob_time = phase * 0.5
				field.advance(12.0, true, MAGNET)
				check(junk not in field.junks or junk.state != Junk.State.DRIFTING, "深度 %d 吸得到" % y)


func test_first_level_reaches_about_a_third() -> void:
	var field := _make(4)
	var count := [0]
	field.collected.connect(func(_kind: Dictionary, _at: Vector2) -> void: count[0] += 1)
	for i in 4000:
		field.advance(1.0, true, MAGNET)
	var ratio: float = count[0] / (4000.0 / 8.0)
	check(ratio > 0.25 and ratio < 0.48, "Lv1 約吸到三分之一，實際 %.2f" % ratio)


func test_kinds_match_plan() -> void:
	var kinds: Array = GameData.load_file("junk.json")["kinds"]
	check_equal(kinds.size(), 20, "20 種垃圾")
	var ids := {}
	var last := 0.0
	for scene: Dictionary in GameData.load_file("scenes.json")["scenes"]:
		var here := kinds.filter(func(kind: Dictionary) -> bool: return kind["scene"] == scene["id"])
		check_equal(here.size(), 4, "%s 有 4 種" % scene["name"])
		var sum := 0.0
		var weights := 0.0
		for kind: Dictionary in here:
			ids[kind["id"]] = true
			sum += kind["coins"] * kind["weight"]
			weights += kind["weight"]
			check(ResourceLoader.exists("res://assets/sprites".path_join(kind["sprite"])), "%s 有圖片" % kind["name"])
		check_equal(weights, 100.0, "%s 的機率加起來是 100" % scene["name"])
		check(sum / weights > last, "%s 平均比前一個場景值錢" % scene["name"])
		last = sum / weights
		if scene["id"] == "lake":
			check(absf(last - 2.5) < 0.1, "湖畔平均約 2.5 金幣")
	check_equal(ids.size(), 20, "id 沒有重複")


func test_only_junk_of_this_scene() -> void:
	var field := _make()
	for scene: String in ["lake", "abyss"]:
		field.move_to(scene)
		for i in 200:
			field.advance(1.0, false, MAGNET)
			for junk in field.junks:
				check_equal(junk.kind["scene"], scene, "只有這個場景的垃圾")
