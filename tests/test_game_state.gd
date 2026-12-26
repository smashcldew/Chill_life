extends TestCase


func _make() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return GameState.new(rng)


func test_catching_fish_gives_its_xp_once() -> void:
	var state := _make()
	var events := []
	state.xp_gained.connect(func(amount: int, _at: Vector2) -> void: events.append(amount))
	state.pond.advance(100.0)
	var fish := state.pond.fishes[0]
	fish.kind = {"id": "puffer", "xp": 12.0}
	check_equal(state.catch_fish(fish, Vector2.ZERO), true, "抓到魚")
	check_equal(state.progress.xp, 12, "得到 12 經驗值")
	check_equal(state.pond.fishes.size(), 2, "魚不見了")
	check_equal(state.catch_fish(fish, Vector2.ZERO), false, "同一條不能抓兩次")
	check_equal(state.progress.xp, 12, "不會重複得到經驗值")
	check_equal(events, [12], "只跳一次小字")


func test_level_up_is_announced() -> void:
	var state := _make()
	var levels := []
	state.leveled_up.connect(func(level: int) -> void: levels.append(level))
	state.pond.advance(100.0)
	var fish := state.pond.fishes[0]
	fish.kind = {"id": "angel", "xp": 30.0}
	state.catch_fish(fish, Vector2.ZERO)
	check_equal(levels, [2], "升到 Lv2")
	check_equal(state.progress.xp, 10, "剩 10 經驗值")


func test_fish_and_countdown_run_together() -> void:
	var state := _make()
	state.hero.x = 134.0
	state.start_fishing()
	for i in 76:
		state.advance(1.0)
	check_equal(state.hero.state, HeroLogic.State.WALKING, "倒數結束")
	check_equal(state.pond.fishes.size(), 2, "魚同時照常刷新，76 秒來 2 條")


func test_fish_data_has_sprites() -> void:
	var kinds: Array = GameData.load_file("fish.json")["kinds"]
	check_equal(kinds.size(), 4, "4 種魚")
	for kind: Dictionary in kinds:
		check(ResourceLoader.exists("res://assets/sprites".path_join(kind["sprite"])), "%s 有圖片" % kind["name"])


func test_coins_only_while_fishing() -> void:
	var state := _make()
	# 成就會另外送金幣，這裡只測垃圾
	state.achievements.items = []
	var events := []
	state.coins_gained.connect(func(amount: int, _at: Vector2) -> void: events.append(amount))
	for i in 600:
		state.advance(1.0)
	check_equal(state.coins, 0, "散步 10 分鐘沒有金幣")
	for i in 600:
		state.start_fishing()
		state.advance(1.0)
	check(state.coins > 0, "一直釣魚會有金幣")
	var total := 0
	for amount: int in events:
		total += amount
	check_equal(state.coins, total, "金幣總數和每次拿到的相符")
