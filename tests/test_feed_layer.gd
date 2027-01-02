extends TestCase


func _make(level: int) -> FeedLayer:
	var layer := FeedLayer.new()
	layer.state = GameState.new(RandomNumberGenerator.new())
	layer.state.set_progress(level, 0)
	return layer


func test_no_feed_before_unlock() -> void:
	var layer := _make(4)
	layer.update_view(1.0)
	check_equal(layer.count(), 0, "餵食器還沒解鎖就沒有飼料")
	layer.free()


func test_sprinkles_3_to_5_every_10_seconds() -> void:
	var layer := _make(5)
	var seen := {}
	for i in 30:
		layer.update_view(0.05)
		var fresh := layer._grains.filter(func(grain: Dictionary) -> bool: return grain["age"] < 1.0).size()
		seen[fresh] = true
		check(fresh >= 3 and fresh <= 5, "每次撒 3 到 5 顆，實際 %d" % fresh)
		check(layer.count() <= 15, "前兩次的到底會消失，不會越來越多，實際 %d" % layer.count())
		for step in 199:
			layer.update_view(0.05)
	check_equal(seen.size(), 3, "3、4、5 顆都會出現")
	layer.free()


func test_sinks_slowly() -> void:
	check((306.0 - FeedLayer.WATER_LINE) / FeedLayer.SINK_SPEED.y > 11.0, "最快也要 11 秒才到底")
	check((314.0 - FeedLayer.WATER_LINE) / FeedLayer.SINK_SPEED.x < 18.5, "最慢約 18 秒到底")


func test_hidden_between_surface_and_water_line() -> void:
	check_equal(FeedLayer.visible_span(130.0), Vector2(130, 2), "從噴口掉下來時看得到")
	for y in range(int(FeedLayer.SURFACE), int(FeedLayer.WATER_LINE) - 1):
		check_equal(FeedLayer.visible_span(y).y, 0.0, "水面底下 %d 看不到" % y)
	check_equal(FeedLayer.visible_span(FeedLayer.WATER_LINE), Vector2(FeedLayer.WATER_LINE, 2), "低於水面那條線就出現")


## 每張地圖：落在水底的範圍裡，停住，再慢慢淡化
func test_lands_on_seabed_and_fades_in_every_scene() -> void:
	for scene: Dictionary in GameData.load_file("scenes.json")["scenes"]:
		var layer := _make(50)
		layer.state.unlocked_scenes.append(scene["id"])
		layer.state.current_scene = scene["id"]
		layer.update_view(0.05)
		layer._until_sprinkle = 999.0
		var fading := false
		for i in 500:
			var before := layer._grains.duplicate(true)
			layer.update_view(0.05)
			for grain: Dictionary in layer._grains:
				if grain["rest"] > 0.0:
					fading = true
					var bottom: float = grain["at"].y + FeedLayer.GRAIN_HEIGHT
					check(bottom >= scene["seabed"][0] and bottom <= scene["seabed"][1], "%s 落在水底" % scene["id"])
			check(layer.count() == before.size() or before.any(func(grain: Dictionary) -> bool: return FeedLayer.alpha_at(grain["rest"]) < 0.05), "淡到看不見才消失")
		check(fading and layer.count() == 0, "%s 最後都會消失" % scene["id"])
		layer.free()
	check(FeedLayer.alpha_at(0.0) == 1.0 and FeedLayer.alpha_at(1.0) < 1.0 and FeedLayer.alpha_at(FeedLayer.FADE_SECONDS) == 0.0, "到底才開始淡化")


## 各階段的圖，最下面那一排就是噴口，要比人物走的地方低，也要在水面上
func test_outlet_matches_every_stage() -> void:
	for stage in [1, 2, 3, 4]:
		var used := SkinArt.equipment("feeder", stage, Wardrobe.FIRST).get_image().get_used_rect()
		var outlet := EquipmentLayer.feeder_outlet(stage) - EquipmentLayer.top_left_of("feeder", stage)
		check_equal(outlet.y, used.end.y - 1.0, "第 %d 階段的出口高度" % stage)
		check(absf(outlet.x - used.get_center().x) <= 1.0, "第 %d 階段的噴口在箱子正下方" % stage)
		var top := EquipmentLayer.feeder_outlet(stage).y - 6.0
		check(top > HeroLogic.SHORE_TOP + 48.0, "第 %d 階段的噴口比人物的腳低，不會踩到" % stage)
		check(EquipmentLayer.feeder_outlet(stage).y < EquipmentLayer.WATER_LINE, "第 %d 階段的噴口在水面上" % stage)


## 每款每個階段：噴口裡的飼料左右留白一樣、間距一樣，噴口在箱子正中間
func test_grains_in_nozzle_are_centered() -> void:
	for skin: String in SupplyArt.FEEDER_WINDOWS:
		for stage in [1, 2, 3, 4]:
			var title := "%s 第 %d 階段" % [skin, stage]
			var image := SkinArt.equipment("feeder", stage, skin).get_image()
			var bottom := image.get_used_rect().end.y
			var grains := _columns(image, bottom - 3, func(color: Color) -> bool: return color.is_equal_approx(Color8(214, 158, 52)))
			var hole := _columns(image, bottom - 2, func(color: Color) -> bool: return color.is_equal_approx(Color8(24, 16, 28)))
			var nozzle := _columns(image, bottom - 1, func(color: Color) -> bool: return color.a > 0.0)
			var base := _columns(image, bottom - 20, func(color: Color) -> bool: return color.a > 0.0)
			var gap := grains[1] - grains[0]
			for i in range(1, grains.size()):
				check_equal(grains[i] - grains[i - 1], gap, title + "間距")
			check_equal([grains[0] - hole[0], hole[-1] - grains[-1]], [gap - 1, gap - 1], title + "左右留白")
			check_equal(nozzle[0] + nozzle[-1], base[0] + base[-1], title + "噴口對齊箱子")


func _columns(image: Image, y: int, matches: Callable) -> Array[int]:
	var found: Array[int] = []
	for x in image.get_width():
		if matches.call(image.get_pixel(x, y)):
			found.append(x)
	return found
