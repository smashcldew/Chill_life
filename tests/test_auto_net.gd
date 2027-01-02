extends TestCase


func _make(level: int) -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var state := GameState.new(rng)
	# 飼料和網子的容量開到最大，測試途中才不會用完
	state.upgrades.set_levels({"feed_size": 20.0, "net_size": 20.0})
	state.set_progress(level, 0)
	return state


func _put_fish(state: GameState, x: float) -> Fish:
	var fish := Fish.new()
	fish.kind = {"id": "blue", "xp": 4.0}
	fish.x = x
	fish.y = 200.0
	state.pond.fishes.append(fish)
	return fish


func test_no_net_before_unlock() -> void:
	var state := _make(7)
	state.pond.spawn_seconds = 100000.0
	_put_fish(state, 200.0)
	for i in 200:
		state.advance(1.0)
	check_equal(state.pond.fishes.size(), 1, "Lv7 不會自動撈")


func test_catches_one_every_59_seconds_and_gives_xp() -> void:
	var state := _make(8)
	state.pond.spawn_seconds = 100000.0
	for i in 3:
		_put_fish(state, 120.0 + i * 80.0)
	var caught := []
	state.net_caught.connect(func(fish: Fish) -> void: caught.append(fish))
	for i in 58:
		state.advance(1.0)
	check_equal(caught.size(), 0, "58 秒還沒撈")
	state.advance(1.0)
	check_equal(caught.size(), 1, "59 秒撈一條")
	check_equal(state.progress.xp, 4, "直接變成經驗值")
	check_equal(state.pond.fishes.size(), 2, "魚從水裡消失")
	for i in 59:
		state.advance(1.0)
	check_equal(caught.size(), 2, "再 59 秒又一條")


func test_waits_for_fish_when_water_is_empty() -> void:
	var state := _make(8)
	state.pond.spawn_seconds = 100000.0
	for i in 150:
		state.advance(1.0)
	check_equal(state.progress.xp, 0, "沒有魚就沒有經驗值")
	_put_fish(state, 200.0)
	_put_fish(state, 240.0)
	state.advance(0.1)
	check_equal(state.pond.fishes.size(), 1, "一有魚馬上撈")
	state.advance(1.0)
	check_equal(state.pond.fishes.size(), 1, "只撈一條，之後重新計時")


func test_ignores_fish_outside_screen() -> void:
	var state := _make(8)
	state.net.seconds = 1.0
	state.pond.spawn_seconds = 100000.0
	var fish := _put_fish(state, -32.0)
	fish.speed = 0.0
	for i in 5:
		state.advance(1.0)
	check(fish in state.pond.fishes, "畫面外的魚不撈")
