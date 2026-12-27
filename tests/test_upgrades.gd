extends TestCase

const PLAN := {
	"range": [12, 14, 16, 18, 21, 24, 27, 30, 32, 34],
	"focus": [60, 90, 120, 165, 210, 270, 330, 405, 490, 600],
	"feed": [90, 84, 78, 72, 66, 60, 54, 48, 42, 35],
	"net_speed": [59, 54, 49, 44, 40, 36, 32, 28, 24, 20],
}
const COSTS := [10, 15, 25, 40, 60, 90, 135, 200, 300]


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
		var state := _make(20, 875)
		for level in range(1, 11):
			check_equal(state.upgrades.level(id), level, "%s 等級" % id)
			check_equal(roundi(state.upgrades.value(id)), PLAN[id][level - 1], "%s Lv%d 數值" % [id, level])
			if level < 10:
				check_equal(state.upgrades.cost(id), COSTS[level - 1], "%s 升 Lv%d 花費" % [id, level + 1])
				check_equal(state.buy_upgrade(id), true, "可以升級")
		check_equal(state.coins, 0, "升滿剛好花 875 金幣")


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
	for i in 9:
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


func test_range_takes_effect_at_once() -> void:
	var state := _make(1, 10)
	check_equal(state.junk.magnet_range, 24.0, "Lv1 範圍")
	state.buy_upgrade("range")
	check_equal(state.junk.magnet_range, 28.0, "升級後馬上變大")


func test_focus_extends_current_fishing() -> void:
	var state := _make(1, 10)
	state.hero.stand_on_dock()
	state.start_fishing()
	state.advance(1.0)
	state.advance(1.0)
	state.buy_upgrade("focus")
	check(is_equal_approx(state.hero.focus_left, 88.0), "剩 58 秒變 88 秒")
	check_equal(state.hero.focus_total, 90.0, "總長 90 秒")


func test_focus_upgrade_while_walking_changes_nothing_now() -> void:
	var state := _make(1, 10)
	state.buy_upgrade("focus")
	check_equal(state.hero.focus_left, 0.0, "散步時不會有倒數")
	state.hero.stand_on_dock()
	state.start_fishing()
	check_equal(state.hero.focus_left, 90.0, "下次釣 90 秒")


func test_feeder_shortens_spawn_after_unlock() -> void:
	var state := _make(4, 0)
	check_equal(state.pond.spawn_seconds, 30.0, "解鎖前 30 秒")
	state.set_progress(5, 10)
	check(is_equal_approx(state.pond.spawn_seconds, 27.0), "解鎖後 27 秒")
	state.buy_upgrade("feed")
	check(is_equal_approx(state.pond.spawn_seconds, 25.2), "升級後 25.2 秒")


func test_shorter_spawn_time_midway_is_safe() -> void:
	var state := _make(5, 100000)
	state.pond.advance(26.0)
	for i in 9:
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


func test_stage_changes_at_4_7_10() -> void:
	var state := _make(1, 100000)
	var item := state.upgrades.find_equipment("magnet")
	var stages := []
	for level in range(1, 11):
		stages.append(state.upgrades.stage(item))
		state.buy_upgrade("range")
	check_equal(stages, [1, 1, 1, 2, 2, 2, 3, 3, 3, 4], "外觀階段")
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
