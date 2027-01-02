extends TestCase

const REWARDS := {
	"first_fish": 5, "fish_100": 30, "fish_1000": 100, "first_junk": 5, "junk_100": 30, "junk_500": 80,
	"all_fish": 50, "all_junk": 50, "level_10": 50, "one_max": 50, "all_max": 100, "fishing_10h": 100,
}

var _done: Array


func _make() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var state := GameState.new(rng)
	_done = []
	state.achievement_done.connect(func(item: Dictionary) -> void: _done.append(item["id"]))
	return state


func _catch(state: GameState, id: String, times: int) -> void:
	for i in times:
		var fish := Fish.new()
		fish.kind = {"id": id, "xp": 0.0}
		state.pond.fishes.append(fish)
		state.catch_fish(fish, Vector2.ZERO)


func _junk(state: GameState, id: String, times: int) -> void:
	for i in times:
		state.junk.collected.emit({"id": id, "coins": 0.0}, Vector2.ZERO)


func test_rewards_match_plan() -> void:
	var state := _make()
	var actual := {}
	for item: Dictionary in state.achievements.items:
		actual[item["id"]] = int(item["reward"])
	check_equal(actual, REWARDS, "成就和獎勵")


func test_fish_achievements_pay_once() -> void:
	var state := _make()
	_catch(state, "blue", 1)
	check_equal(_done, ["first_fish"], "第一條魚")
	check_equal(state.coins, 5, "拿到 5 金幣")
	_catch(state, "blue", 98)
	check_equal(state.coins, 5, "99 條還沒達成")
	_catch(state, "blue", 1)
	check_equal(_done, ["first_fish", "fish_100"], "100 條達成")
	check_equal(state.coins, 35, "只多 30 金幣")
	_catch(state, "blue", 900)
	check_equal(state.coins, 135, "1000 條再多 100")


func test_junk_achievements() -> void:
	var state := _make()
	_junk(state, "can", 500)
	check_equal(_done, ["first_junk", "junk_100", "junk_500"], "三個垃圾成就")
	check_equal(state.coins, 115, "獎勵 5+30+80")


func test_collect_all_kinds() -> void:
	var state := _make()
	for id: String in ["blue", "orange", "catfish", "puffer", "koi", "clown", "oarfish"]:
		_catch(state, id, 1)
	check("all_fish" not in _done, "湖畔的還差一種，別的場景的不算")
	_catch(state, "angel", 1)
	check("all_fish" in _done, "湖畔的六種魚都有")
	for id: String in ["can", "bottle", "wire", "gear"]:
		_junk(state, id, 1)
	check("all_junk" in _done, "湖畔的四種垃圾都有")


func test_level_10() -> void:
	var state := _make()
	state.set_progress(9, 0)
	var fish := Fish.new()
	fish.kind = {"id": "blue", "xp": 100000.0}
	state.pond.fishes.append(fish)
	state.catch_fish(fish, Vector2.ZERO)
	check("level_10" in _done, "一次跳過很多級也會達成")


func test_max_upgrades() -> void:
	var state := _make()
	state.set_progress(9, 100000)
	for i in 19:
		check("one_max" not in _done, "還沒滿級")
		state.buy_upgrade("range")
	check("one_max" in _done, "一項滿級")
	state.has_auto_fishing = true
	for id: String in ["focus", "feed", "feed_size", "net_speed", "net_size", "auto_rest"]:
		check("all_max" not in _done, "還沒全滿")
		for i in 19:
			state.buy_upgrade(id)
	check("all_max" in _done, "全部滿級")
	check_equal(state.coins, 100000 - 1724 * 7 + 150, "花 12068，拿回 150")


func test_fishing_time_only_counts_while_fishing() -> void:
	var state := _make()
	for i in 35:
		state.advance(1.0)
	check_equal(state.fishing_seconds, 0.0, "散步不算")
	state.hero.stand_on_dock()
	state.hero.state = HeroLogic.State.WALKING
	state.start_fishing()
	for i in 100:
		state.advance(1.0)
	check(absf(state.fishing_seconds - 60.0) < 0.01, "釣一次算 60 秒（實際 %s）" % state.fishing_seconds)
	state.fishing_seconds = 35999.0
	state.start_fishing()
	for i in 100:
		state.advance(1.0)
	check("fishing_10h" in _done, "滿 10 小時達成")


func test_progress_stops_at_target() -> void:
	var state := _make()
	_catch(state, "blue", 3)
	var item: Dictionary = state.achievements.items[0]
	check_equal(state.achievements.current(item, state), 1, "進度最多到目標")
