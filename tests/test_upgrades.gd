extends TestCase

const PLAN := {
	"range": [12, 13, 14, 15, 16, 17, 18, 19, 20, 22, 23, 25, 26, 28, 29, 30, 31, 32, 33, 34],
	"focus": [60, 75, 90, 105, 115, 135, 155, 180, 200, 225, 255, 280, 310, 340, 365, 415, 455, 495, 550, 600],
	"feed": [90, 87, 84, 81, 79, 76, 73, 70, 67, 64, 61, 59, 56, 53, 50, 47, 45, 42, 38, 35],
	"net_speed": [59, 57, 54, 52, 50, 47, 45, 43, 41, 39, 37, 35, 33, 31, 29, 28, 26, 24, 22, 20],
	"auto_rest": [300, 285, 270, 260, 245, 235, 220, 210, 195, 185, 170, 160, 145, 135, 120, 110, 95, 85, 70, 60],
}
const COSTS := [10, 10, 12, 15, 18, 22, 28, 35, 42, 52, 65, 80, 100, 125, 150, 180, 220, 260, 300]


func _make(level: int, coins: int) -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var state := GameState.new(rng)
	state.set_progress(level, coins)
	# 成就會送金幣，這裡只測升級
	state.achievements.items = []
	return state


func test_values_and_costs_match_plan() -> void:
	for id: String in PLAN:
		var state := _make(20, 1724)
		state.has_auto_fishing = true
		for level in range(1, 21):
			check_equal(state.upgrades.level(id), level, "%s 等級" % id)
			check_equal(roundi(state.upgrades.value(id)), PLAN[id][level - 1], "%s Lv%d 數值" % [id, level])
			if level < 20:
				check_equal(state.upgrades.cost(id), COSTS[level - 1], "%s 升 Lv%d 花費" % [id, level + 1])
				check_equal(state.buy_upgrade(id), true, "可以升級")
		check_equal(state.coins, 0, "升滿剛好花 1724 金幣")


func test_cannot_buy_without_enough_coins() -> void:
	var state := _make(1, 9)
	check_equal(state.can_buy("range"), false, "9 金幣不夠")
	check_equal(state.buy_upgrade("range"), false, "不能買")
	check_equal(state.coins, 9, "金幣沒有扣")
	check_equal(state.upgrades.level("range"), 1, "等級不變")
	state.coins = 10
	check_equal(state.buy_upgrade("range"), true, "剛好 10 金幣可以買")
	check_equal(state.coins, 0, "只扣 10")


func test_cannot_buy_past_max() -> void:
	var state := _make(1, 100000)
	for i in 19:
		state.buy_upgrade("focus")
	var coins := state.coins
	check_equal(state.buy_upgrade("focus"), false, "滿級不能再買")
	check_equal(state.coins, coins, "不扣錢")


func test_locked_equipment_cannot_be_bought() -> void:
	var state := _make(4, 1000)
	check_equal(state.buy_upgrade("feed"), false, "Lv4 不能買餵食器")
	state.set_progress(5, 1000)
	check_equal(state.buy_upgrade("feed"), true, "Lv5 可以")
	check_equal(state.buy_upgrade("net_speed"), false, "Lv5 不能買撈網")
	state.set_progress(8, 1000)
	check_equal(state.buy_upgrade("net_speed"), true, "Lv8 可以")


func test_rest_upgrade_needs_auto_fishing() -> void:
	var state := _make(1, 1000)
	check_equal(state.buy_upgrade("auto_rest"), false, "還沒解鎖自動釣魚不能升")
	check_equal(state.coins, 1000, "沒有扣錢")
	state.buy_auto_fishing()
	check_equal(state.buy_upgrade("auto_rest"), true, "解鎖後可以")
	check_equal(state.buy_upgrade("auto_rest"), true, "再升一級")
	var loaded := _make(1, 0)
	loaded.apply_save(JSON.parse_string(JSON.stringify(state.to_save())))
	check_equal(loaded.upgrades.level("auto_rest"), 3, "重開後等級還在")


## 1 級釣完休息 5 分鐘，滿級 1 分鐘，而且每次都看得到休息動作
func test_rests_exactly_as_long_as_upgrade_says() -> void:
	for level: int in [1, 10, 20]:
		var state := _make(1, 0)
		state.has_auto_fishing = true
		state.upgrades.set_levels({"auto_rest": float(level)})
		var expected := state.upgrades.value("auto_rest")
		for i in 12:
			while state.hero.state != HeroLogic.State.FISHING:
				state.advance(0.1)
			while state.hero.state == HeroLogic.State.FISHING or state.hero.line_progress > 0.0:
				state.advance(0.1)
			var waited := 0.0
			var rested := 0.0
			var hidden := 0.0
			while state.hero.state == HeroLogic.State.WALKING and waited < 400.0:
				state.advance(0.1)
				waited += 0.1
				rested += 0.1 if state.hero.is_resting else 0.0
				hidden = state.hero.hidden_ratio()
			check(absf(waited - expected) < 1.0, "Lv%d 等了 %.1f 秒，要 %d 秒" % [level, waited, int(expected)])
			check(rested >= 15.0, "Lv%d 有休息 %.1f 秒" % [level, rested])
			check(hidden < 0.3, "去釣魚時不會還在屋子裡")


func test_rest_upgrade_shortens_current_rest() -> void:
	var state := _make(1, 1000)
	state.has_auto_fishing = true
	state.start_fishing()
	while state.hero.state != HeroLogic.State.WALKING or state.hero.line_progress > 0.0:
		state.advance(0.1)
	var left := state.hero._break_left
	state.buy_upgrade("auto_rest")
	state.advance(0.0)
	check(is_equal_approx(state.hero._break_left, left * 285.0 / 300.0), "正在休息時，剩下的時間馬上變短")


func test_range_takes_effect_at_once() -> void:
	var state := _make(1, 10)
	check_equal(state.junk.magnet_range, 24.0, "Lv1 範圍")
	state.buy_upgrade("range")
	check_equal(state.junk.magnet_range, 26.0, "升級後馬上變大")


func test_focus_extends_current_fishing() -> void:
	var state := _make(1, 10)
	state.hero.stand_on_dock()
	state.start_fishing()
	state.advance(1.0)
	state.advance(1.0)
	state.buy_upgrade("focus")
	check(is_equal_approx(state.hero.focus_left, 73.0), "剩 58 秒變 73 秒")
	check_equal(state.hero.focus_total, 75.0, "總長 75 秒")


func test_focus_upgrade_while_walking_changes_nothing_now() -> void:
	var state := _make(1, 10)
	state.buy_upgrade("focus")
	check_equal(state.hero.focus_left, 0.0, "散步時不會有倒數")
	state.hero.stand_on_dock()
	state.start_fishing()
	check_equal(state.hero.focus_left, 75.0, "下次釣 75 秒")


func test_feeder_shortens_spawn_after_unlock() -> void:
	var state := _make(4, 0)
	check_equal(state.pond.spawn_seconds, 30.0, "解鎖前 30 秒")
	state.set_progress(5, 10)
	check(is_equal_approx(state.pond.spawn_seconds, 27.0), "解鎖後 27 秒")
	state.buy_upgrade("feed")
	check(is_equal_approx(state.pond.spawn_seconds, 26.1), "升級後 26.1 秒")


func test_shorter_spawn_time_midway_is_safe() -> void:
	var state := _make(5, 100000)
	state.pond.advance(26.0)
	for i in 19:
		state.buy_upgrade("feed")
	state.pond.advance(0.1)
	check_equal(state.pond.fishes.size(), 1, "已經等超過新的間隔，馬上來一條")
	state.pond.advance(10.0)
	check_equal(state.pond.fishes.size(), 1, "下一條重新計時")
	state.pond.advance(0.6)
	check_equal(state.pond.fishes.size(), 2, "10.5 秒後再一條")


func test_unlock_is_announced_once() -> void:
	var state := _make(4, 0)
	var names := []
	state.equipment_unlocked.connect(func(item: Dictionary) -> void: names.append(item["id"]))
	for i in 3:
		state.pond.advance(31.0)
	state.pond.fishes[0].kind = {"id": "x", "xp": 120.0}
	state.catch_fish(state.pond.fishes[0], Vector2.ZERO)
	check_equal(names, ["feeder"], "升到 Lv5 通知餵食器")
	state.pond.fishes[0].kind = {"id": "x", "xp": 2000.0}
	state.catch_fish(state.pond.fishes[0], Vector2.ZERO)
	check_equal(names, ["feeder", "net"], "一次升很多級，撈網只通知一次")


func test_stage_changes_at_8_14_20() -> void:
	var state := _make(1, 100000)
	var item := state.upgrades.find_equipment("magnet")
	var stages := []
	for level in range(1, 21):
		stages.append(state.upgrades.stage(item))
		state.buy_upgrade("range")
	check_equal(stages, [1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 4], "外觀階段")
	for equipment: Dictionary in state.upgrades.equipment:
		for stage in range(1, 5):
			check(SkinArt.equipment(equipment["id"], stage, Wardrobe.FIRST) != null, "%s 第 %d 階段有圖" % [equipment["id"], stage])


## 換圖之後，拉長繩子的那一排也要只有繩子，網子才不會變形
func test_net_rope_row_and_net_under_water() -> void:
	for stage in range(1, 5):
		var image := SkinArt.equipment("net", stage, Wardrobe.FIRST).get_image()
		check_equal(_solid_pixels(image, EquipmentLayer.NET_ROPE_ROW), 2, "第 %d 階段那一排只有繩子" % stage)
		# 網框是繩子下面第一排很寬的地方
		var rim := EquipmentLayer.NET_ROPE_ROW
		while _solid_pixels(image, rim) < 20:
			rim += 1
		var rim_y := EquipmentLayer.top_left_of("net", stage).y + rim + EquipmentLayer.NET_ROPE_EXTRA
		check(rim_y > WaterSurface.TOP + WaterSurface.SIZE.y, "第 %d 階段網子在水面下" % stage)


func _solid_pixels(image: Image, y: int) -> int:
	var count := 0
	for x in image.get_width():
		count += 1 if image.get_pixel(x, y).a > 0.0 else 0
	return count


func test_equipment_textures_stay_loaded() -> void:
	for id: String in ["magnet", "feeder", "net"]:
		for stage in range(1, 5):
			var ref: WeakRef = weakref(SkinArt.equipment(id, stage, Wardrobe.FIRST))
			check(ref.get_ref() != null, "%s 第 %d 階段的圖沒有被釋放" % [id, stage])


func test_value_text() -> void:
	check_equal(Upgrades.format_value(12, "number"), "12", "數字")
	check_equal(Upgrades.format_value(59, "time"), "59秒", "秒")
	check_equal(Upgrades.format_value(60, "time"), "1分", "整分")
	check_equal(Upgrades.format_value(405, "time"), "6分45秒", "分和秒")
	check_equal(Upgrades.format_value(90, "percent"), "90%", "百分比")


## 上限 10 級時的數值，舊存檔換算後不可以變弱
const OLD_VALUES := {
	"range": [12, 14, 16, 18, 21, 24, 27, 30, 32, 34],
	"focus": [60, 90, 120, 165, 210, 270, 330, 405, 490, 600],
	"feed": [90, 84, 78, 72, 66, 60, 54, 48, 42, 35],
	"net_speed": [59, 54, 49, 44, 40, 36, 32, 28, 24, 20],
	"feed_size": [60, 180, 360, 600, 900, 1500, 2400, 3600, 5400, 7200],
	"net_size": [60, 180, 360, 600, 900, 1500, 2400, 3600, 5400, 7200],
}


func test_old_levels_never_get_worse() -> void:
	var state := _make(20, 0)
	for id: String in OLD_VALUES:
		var values: Array = OLD_VALUES[id]
		var is_smaller_better: bool = values[0] > values[-1]
		for level in range(1, 11):
			state.upgrades.set_old_levels({id: float(level)})
			var now := state.upgrades.value(id)
			check(now <= values[level - 1] if is_smaller_better else now >= values[level - 1], "%s 舊的 %d 級沒有變弱" % [id, level])
		check_equal(state.upgrades.is_max(id), true, "%s 舊的滿級還是滿級" % id)
		state.upgrades.set_old_levels({id: 1.0})
		check_equal(state.upgrades.level(id), 1, "1 級還是 1 級")
