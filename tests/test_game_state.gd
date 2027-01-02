extends TestCase

## 磁鐵從收起到定位的距離
const LINE_LENGTH := 121.0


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
	state.hero.stand_on_dock()
	state.start_fishing()
	for i in 76:
		state.advance(1.0)
	check_equal(state.hero.state, HeroLogic.State.WALKING, "倒數結束")
	check_equal(state.pond.fishes.size(), 2, "魚同時照常刷新，76 秒來 2 條")


func test_fish_data_has_sprites() -> void:
	var kinds: Array = GameData.load_file("fish.json")["kinds"]
	check_equal(kinds.size(), 30, "30 種魚")
	var ids := {}
	for kind: Dictionary in kinds:
		check(ResourceLoader.exists("res://assets/sprites".path_join(kind["sprite"])), "%s 有圖片" % kind["name"])
		var size := (load("res://assets/sprites".path_join(kind["sprite"])) as Texture2D).get_size()
		check_equal(size, Vector2(kind["width"], kind["height"]), "%s 的大小和圖一樣" % kind["name"])
		ids[kind["id"]] = true
	check_equal(ids.size(), 30, "id 沒有重複")


func test_coins_only_while_fishing() -> void:
	var state := _make()
	# 成就會另外送金幣，這裡只測垃圾
	state.achievements.items = []
	var events := []
	state.coins_gained.connect(func(amount: int, _at: Vector2) -> void: events.append(amount))
	for i in 38:
		state.advance(1.0)
	check_equal(state.coins, 0, "散步時沒有金幣")
	for i in 600:
		state.start_fishing()
		state.advance(1.0)
	check(state.coins > 0, "一直釣魚會有金幣")
	var total := 0
	for amount: int in events:
		total += amount
	check_equal(state.coins, total, "金幣總數和每次拿到的相符")


## 倒數剛好在收竿途中結束：垃圾還是要上岸，線收完人物才走開
func test_countdown_ends_while_reeling() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var state := GameState.new(rng)
	state.hero.stand_on_dock()
	state.start_fishing()
	for i in 590:
		state.advance(0.1)
	state.junk.junks.clear()
	state.junk.lift = 0.0
	var junk := Junk.new()
	junk.kind = {"id": "boot", "coins": 4.0}
	junk.x = 274.0
	junk.y = 240.0
	state.junk.junks.append(junk)
	var coins := state.coins
	var jumped := false
	var height := 0.0
	for i in 140:
		state.advance(0.05)
		var now := state.junk.lift if state.hero.line_progress >= 1.0 else LINE_LENGTH * (1.0 - state.hero.line_progress)
		jumped = jumped or now < height - 0.01
		height = now
		if state.hero.line_progress <= 0.0:
			break
	check(state.coins >= coins + 4, "垃圾有上岸")
	check(not jumped, "磁鐵一路往上，不會先掉回水裡")
	check_equal(state.hero.line_progress, 0.0, "線收完")
	check_equal(state.hero.state, HeroLogic.State.WALKING, "回到散步")


## 第一次拋竿和放回水裡，在水裡都和收線一樣慢
func test_first_cast_sinks_as_slowly_as_reeling() -> void:
	var state := GameState.new(RandomNumberGenerator.new())
	state.hero.stand_on_dock()
	state.start_fishing()
	var sinking := 0.0
	var total := 0.0
	while not state.hero.is_magnet_ready() and total < 5.0:
		state.advance(0.05)
		total += 0.05
		if LINE_LENGTH * (1.0 - state.hero.line_progress) <= state.hero.sink_height:
			sinking += 0.05
	check_equal(state.hero.sink_height, 68.0, "水面到定位的距離")
	check(absf(sinking - 68.0 / state.junk.reel_speed()) < 0.11, "在水裡沉的時間和收線一樣，實際 %.2f" % sinking)
	check(total < 2.2, "整段拋竿約 2 秒，實際 %.2f" % total)
