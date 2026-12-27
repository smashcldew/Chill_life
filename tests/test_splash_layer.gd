extends TestCase


func test_splash_calms_down() -> void:
	var layer := SplashLayer.new()
	check(layer.is_calm(), "一開始沒有水花")
	layer.splash(274.0)
	check(not layer.is_calm(), "拉出水面時有水花")
	var highest := 168.0
	var seconds := 0.0
	while not layer.is_calm() and seconds < 5.0:
		layer.update_view(0.02)
		seconds += 0.02
		for drop in layer._drops:
			highest = minf(highest, drop["at"].y)
	check(seconds < 1.6, "很快就平靜，實際 %.2f 秒" % seconds)
	check(highest > 118.0, "水滴不會噴太高，最高到 %.0f" % highest)
	layer.free()


func test_every_splash_looks_different() -> void:
	var layer := SplashLayer.new()
	layer.splash(100.0)
	layer.splash(100.0)
	check(layer._crowns[0]["tips"] != layer._crowns[1]["tips"], "水冠的形狀不一樣")
	layer.free()


func test_junk_drips_for_a_moment() -> void:
	var layer := SplashLayer.new()
	layer.update_view(0.02, Vector2(238, 62), 92.0)
	check(layer.is_calm(), "沒有剛拉出水面就不滴水")
	layer.splash(274.0)
	layer._drops.clear()
	layer.update_view(0.02, Vector2(238, 62), 92.0)
	check_equal(layer._drops.size(), 1, "離開水面後會滴水")
	layer.free()
