extends TestCase

const FOLDER := "user://test_save"


func _make() -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return GameState.new(rng)


## 每次都從空的資料夾開始。
func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	for name in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER.path_join(name))


func _put(file_name: String, bytes: PackedByteArray) -> void:
	var file := FileAccess.open(FOLDER.path_join(file_name), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _backups() -> int:
	var count := 0
	for name in DirAccess.get_files_at(FOLDER):
		if ".broken-" in name:
			count += 1
	return count


func _played() -> GameState:
	var state := _make()
	state.set_progress(9, 5000)
	state.progress.xp = 123
	state.buy_upgrade("range")
	state.buy_upgrade("feed")
	for i in 3:
		state.collection.record(Collection.FISH, "blue")
	state.collection.record(Collection.JUNK, "gear")
	state.achievements.collect_new(state)
	state.fishing_seconds = 1234.5
	state.unlocked_scenes = ["lake", "reef"]
	state.wardrobe.add("hero", "hawaii")
	state.current_scene = "reef"
	state.wardrobe.add("hero", "frog")
	state.wardrobe.use("hero", "frog")
	state.looks.step("hair", 3)
	state.looks.show_hat = false
	return state


func test_round_trip_keeps_everything() -> void:
	_clean()
	var state := _played()
	check_equal(SaveFile.write(FOLDER, 1, state.to_save()), true, "存得進去")
	check_equal(SaveFile.write(FOLDER, 1, state.to_save()), true, "可以蓋掉舊的再存一次")
	var file := SaveFile.read(FOLDER, 1)
	check_equal(file.status, SaveFile.Status.OK, "讀得回來")
	var loaded := _make()
	loaded.apply_save(file.data)
	check_equal(loaded.to_save(), state.to_save(), "內容完全一樣")
	check_equal(loaded.junk.magnet_range, 26.0, "升級效果有套用")
	check(is_equal_approx(loaded.pond.spawn_seconds, 26.1), "餵食器效果有套用")
	check_equal(loaded.hero.state, HeroLogic.State.WALKING, "人物從散步開始")
	check_equal(loaded.achievements.collect_new(loaded), [], "成就不會重複送")
	check_equal(_backups(), 0, "好的存檔不會被備份")
	_clean()


## P7.5 以前的存檔，升級最高 10 級
func test_old_save_converts_upgrade_levels() -> void:
	var state := _make()
	state.apply_save({"level": 9.0, "coins": 50.0, "upgrades": {"range": 10.0, "focus": 5.0, "feed": 1.0, "net_speed": 7.0}})
	check_equal(state.upgrades.levels(), {"range": 20, "focus": 10, "feed": 1, "feed_size": 1, "net_speed": 14, "net_size": 1, "auto_rest": 1}, "換成 20 級的等級")
	var again := _make()
	again.apply_save(JSON.parse_string(JSON.stringify(state.to_save())))
	check_equal(again.upgrades.levels(), state.upgrades.levels(), "再存再讀不會又換一次")


func test_no_save_is_a_new_game() -> void:
	_clean()
	check_equal(SaveFile.read(FOLDER, 1).status, SaveFile.Status.NEW_GAME, "沒有存檔就是新遊戲")
	check_equal(SaveFile.read("user://no_such_folder", 1).status, SaveFile.Status.NEW_GAME, "資料夾不存在也一樣")


func test_broken_files_are_backed_up() -> void:
	var broken := {
		"空檔案": "".to_utf8_buffer(),
		"亂碼": PackedByteArray([0, 255, 254, 17, 200, 3, 0, 99]),
		"寫到一半": "{\"version\": 1, \"level\": 5, \"coi".to_utf8_buffer(),
		"不是物件": "[1, 2, 3]".to_utf8_buffer(),
		"沒有版本": "{\"level\": 5}".to_utf8_buffer(),
		"版本太新": "{\"version\": 99, \"level\": 5}".to_utf8_buffer(),
	}
	for title: String in broken:
		_clean()
		_put(SaveFile.file_name(1), broken[title])
		var file := SaveFile.read(FOLDER, 1)
		check_equal(file.status, SaveFile.Status.BROKEN, "%s：從新遊戲開始" % title)
		check_equal(_backups(), 1, "%s：有備份" % title)
	_clean()


func test_falls_back_to_temp_file() -> void:
	_clean()
	SaveFile.write(FOLDER, 1, _played().to_save())
	DirAccess.rename_absolute(FOLDER.path_join(SaveFile.file_name(1)), FOLDER.path_join(SaveFile.temp_name(1)))
	var file := SaveFile.read(FOLDER, 1)
	check_equal(file.status, SaveFile.Status.OK, "換檔名時斷電，暫存檔還能用")
	check_equal(int(file.data["level"]), 9, "內容正確")
	_clean()


func test_strange_values_become_safe() -> void:
	var state := _make()
	state.apply_save({
		"level": "九", "xp": -50.0, "coins": 1e300, "upgrades": {"range": 99.0, "focus": null, "feed": -3.0},
		"collection": {"fish": {"blue": -4.0, "orange": "很多"}, "junk": 7.0}, "has_new": "是",
		"achievements": [1.0, "first_fish", "first_fish", null], "fishing_seconds": [],
		"scenes": {"unlocked": "全部", "current": "reef"}, "skins": {"hero": {"owned": ["frog", 3.0], "using": "space"}},
	})
	check_equal(state.progress.level, 1, "等級")
	check_equal(state.progress.xp, 0, "經驗值")
	check_equal(state.coins, SaveReader.MAX_COUNT, "金幣有上限")
	check_equal(state.upgrades.level("range"), 20, "升級最多滿級")
	check_equal(state.upgrades.level("focus"), 1, "升級至少 1 級")
	check_equal(state.collection.total(Collection.FISH), 0, "數量不對的不算")
	check_equal(state.achievements.done_ids(), ["first_fish"], "成就只留正確的")
	check_equal(state.current_scene, "lake", "沒解鎖的場景換回第一個")
	check_equal(state.wardrobe.is_owned("hero", "default"), true, "一定有原本的衣服")
	check_equal(state.wardrobe.is_owned("hero", "frog"), true, "買過的還在")
	check_equal(state.wardrobe.using("hero"), "default", "沒擁有的衣服換回第一件")
	state.advance(1.0)
	state.apply_save({})
	check_equal(state.progress.level, 1, "空的存檔也能用")


func test_xp_cannot_exceed_level() -> void:
	var state := _make()
	state.apply_save({"level": 2.0, "xp": 99999.0})
	check(state.progress.xp < state.progress.xp_needed(2), "經驗值不超過升級所需")


func test_settings_round_trip_and_broken_file() -> void:
	_clean()
	var settings := GameSettings.new()
	settings.always_on_top = false
	settings.save_slot = 3
	settings.window_size = Vector2i(960, 640)
	settings.window_position = Vector2i(-300, 40)
	settings.has_position = true
	check_equal(settings.write(FOLDER), true, "存設定")
	var loaded := GameSettings.read(FOLDER)
	check_equal(loaded.always_on_top, false, "置頂")
	check_equal(loaded.save_slot, 3, "存檔位置")
	check_equal(loaded.window_size, Vector2i(960, 640), "大小")
	check_equal(loaded.window_position, Vector2i(-300, 40), "位置")
	_put(GameSettings.FILE_NAME, "[save]\nslot=9\n[window]\nalways_on_top=7\nsize=\"大\"\nposition=3\n".to_utf8_buffer())
	loaded = GameSettings.read(FOLDER)
	check_equal(loaded.always_on_top, true, "型別不對就用預設")
	check_equal(loaded.window_size, Vector2i(480, 320), "預設大小")
	check_equal(loaded.has_position, false, "沒有位置")
	check_equal(loaded.save_slot, 1, "不存在的存檔位置換回第一個")
	_clean()


## 畫面還是 240x160 時存下來的大小
func test_old_window_sizes_still_work() -> void:
	for sizes: Array in [[Vector2i(240, 160), Vector2i(480, 320)], [Vector2i(480, 320), Vector2i(480, 320)],
			[Vector2i(720, 480), Vector2i(480, 320)], [Vector2i(960, 640), Vector2i(960, 640)]]:
		_put(GameSettings.FILE_NAME, ("[window]\nalways_on_top=false\nsize=Vector2i(%d, %d)\nposition=Vector2i(50, 60)\n"
				% [sizes[0].x, sizes[0].y]).to_utf8_buffer())
		var loaded := GameSettings.read(FOLDER)
		check_equal(loaded.window_size, sizes[1], "%s 換成" % sizes[0])
		check_equal(loaded.size_changed, sizes[0] != sizes[1], "知道大小有沒有換過")
		check_equal(loaded.window_position, Vector2i(50, 60), "位置不變")
		check_equal(loaded.always_on_top, false, "置頂不變")


func test_window_position_checks() -> void:
	var screens: Array[Rect2i] = [Rect2i(0, 0, 1920, 1040)]
	var size := Vector2i(480, 320)
	check(GameSettings.is_reachable(Vector2i(100, 100), size, screens), "螢幕中間可以")
	check(not GameSettings.is_reachable(Vector2i(2500, 100), size, screens), "螢幕外不行")
	check(not GameSettings.is_reachable(Vector2i(-32000, -32000), size, screens), "縮小時的假位置不行")
	check(not GameSettings.is_reachable(Vector2i(100, -300), size, screens), "只露出一條邊不行")
	check(GameSettings.is_reachable(Vector2i(1800, 100), size, screens), "露出一部分可以")
	check(GameSettings.is_reachable(Vector2i(100, -200), size, screens), "沒有標題列，上面超出去也抓得到")
	var screen := screens[0]
	check_equal(GameSettings.move_inside(Rect2i(1700, 900, 976, 680), screen), Vector2i(944, 360), "放大後移回螢幕內")
	check_equal(GameSettings.move_inside(Rect2i(50, 50, 4000, 3000), screen), Vector2i(0, 0), "太大就對齊左上角")


func test_slots_are_separate() -> void:
	_clean()
	check_equal(SaveFile.file_name(1), "save.json", "第一個位置沿用原本的檔名")
	for slot in range(1, 4):
		var state := _make()
		state.set_progress(slot * 2, slot * 100)
		SaveFile.write(FOLDER, slot, state.to_save())
	for slot in range(1, 4):
		check_equal(int(SaveFile.read(FOLDER, slot).data["level"]), slot * 2, "存檔 %d 是自己的內容" % slot)
	check_equal(SaveFile.delete(FOLDER, 2), true, "刪除存檔 2")
	check_equal(SaveFile.read(FOLDER, 2).status, SaveFile.Status.NEW_GAME, "存檔 2 變成空的")
	check_equal(int(SaveFile.read(FOLDER, 1).data["level"]), 2, "存檔 1 還在")
	check_equal(int(SaveFile.read(FOLDER, 3).data["level"]), 6, "存檔 3 還在")
	check_equal(SaveFile.delete(FOLDER, 2), true, "空的位置再刪一次也沒事")
	_clean()


func test_delete_also_removes_temp_file() -> void:
	_clean()
	SaveFile.write(FOLDER, 1, _played().to_save())
	DirAccess.copy_absolute(FOLDER.path_join(SaveFile.file_name(1)), FOLDER.path_join(SaveFile.temp_name(1)))
	SaveFile.delete(FOLDER, 1)
	check_equal(SaveFile.read(FOLDER, 1).status, SaveFile.Status.NEW_GAME, "刪掉的存檔不會從暫存檔跑回來")
	_clean()


func test_peek_changes_nothing() -> void:
	_clean()
	_put(SaveFile.file_name(2), "壞掉".to_utf8_buffer())
	check_equal(SaveFile.peek(FOLDER, 2).status, SaveFile.Status.BROKEN, "看得出壞掉")
	check_equal(_backups(), 0, "只是看清單，不會產生備份")
	check_equal(SaveFile.read(FOLDER, 2).status, SaveFile.Status.BROKEN, "真的載入才備份")
	check_equal(_backups(), 1, "有備份")
	_clean()


func test_saved_time_text() -> void:
	check_equal(SavesPanel.time_text("2026-12-26T17:20:33"), "12/26 17:20", "日期和時間")
	for bad: Variant in [null, 5.0, "", "昨天"]:
		check_equal(SavesPanel.time_text(bad), "", "不正確的時間不顯示")
