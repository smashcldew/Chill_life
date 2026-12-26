extends TestCase


func _make() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return GameState.new(rng)


func _catch(state: GameState, id: String) -> void:
	var fish := Fish.new()
	fish.kind = {"id": id, "xp": 0.0}
	state.pond.fishes.append(fish)
	state.catch_fish(fish, Vector2.ZERO)


func test_starts_locked_and_unlocks_on_first() -> void:
	var state := _make()
	check_equal(state.collection.unlocked_kinds(Collection.FISH), 0, "一開始都沒解鎖")
	check_equal(state.collection.has_new, false, "一開始沒有 NEW")
	_catch(state, "blue")
	check_equal(state.collection.unlocked_kinds(Collection.FISH), 1, "第一次拿到就解鎖")
	check_equal(state.collection.unlocked_kinds(Collection.JUNK), 0, "垃圾不受影響")
	check_equal(state.collection.has_new, true, "出現 NEW")


func test_repeat_only_raises_count() -> void:
	var state := _make()
	_catch(state, "blue")
	state.collection.mark_seen()
	_catch(state, "blue")
	check_equal(state.collection.unlocked_kinds(Collection.FISH), 1, "重複拿不會重複解鎖")
	check_equal(state.collection.count(Collection.FISH, "blue"), 2, "數量是 2")
	check_equal(state.collection.has_new, false, "看過之後，重複拿不會再出現 NEW")
	_catch(state, "orange")
	check_equal(state.collection.has_new, true, "新的種類會再出現 NEW")


func test_junk_and_net_are_recorded() -> void:
	var state := _make()
	state.junk.collected.emit({"id": "gear", "coins": 10.0}, Vector2.ZERO)
	check_equal(state.collection.count(Collection.JUNK, "gear"), 1, "垃圾有記錄")
	state.set_progress(8, 0)
	state.pond.spawn_seconds = 100000.0
	var fish := Fish.new()
	fish.kind = {"id": "puffer", "xp": 12.0}
	fish.x = 100.0
	state.pond.fishes.append(fish)
	for i in 60:
		state.advance(1.0)
	check_equal(state.collection.count(Collection.FISH, "puffer"), 1, "撈網撈到的也算")


func test_same_fish_is_not_counted_twice() -> void:
	var state := _make()
	var fish := Fish.new()
	fish.kind = {"id": "blue", "xp": 4.0}
	state.pond.fishes.append(fish)
	state.catch_fish(fish, Vector2.ZERO)
	state.catch_fish(fish, Vector2.ZERO)
	check_equal(state.collection.count(Collection.FISH, "blue"), 1, "同一條只算一次")
