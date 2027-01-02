extends TestCase


func test_clouds_drift_right_and_loop() -> void:
	check_equal(Backdrop.cloud_x(57.0, 2.0, 76.0, 0.0), 57.0, "一開始在原來的位置")
	check_equal(Backdrop.cloud_x(57.0, 2.0, 76.0, 10.0), 77.0, "慢慢往右飄")
	var span := 480.0 + 76.0 + Backdrop.CLOUD_MARGIN
	check_equal(Backdrop.cloud_x(57.0, 2.0, 76.0, span / 2.0), 57.0, "繞一圈回到原來的位置")
	var last := 57.0
	for i in 3000:
		var x := Backdrop.cloud_x(57.0, 2.0, 76.0, i * 0.1)
		check(x >= -76.0 and x <= 480.0 + Backdrop.CLOUD_MARGIN, "不會飄到太遠")
		if x < last:
			check(last >= 480.0 and x <= -75.0, "只有整朵都在畫面外時才換邊")
		last = x


func test_wind_is_gentle() -> void:
	for i in 600:
		var wind := Backdrop.wind_at(i * 0.8, i * 0.1)
		check(absf(wind) <= 1.0, "風不會超過最強")
		check(absf(Backdrop.wind_at(i * 0.8, i * 0.1 + 0.1) - wind) < 0.1, "風慢慢變化，不會突然跳")


func test_tree_bends_only_at_top() -> void:
	for wind: float in [-1.0, 1.0]:
		check_equal(Backdrop.tree_bend(0.0, 82.0, wind), 0.0, "樹根不動")
		check_equal(Backdrop.tree_bend(0.3, 82.0, wind), 0.0, "樹幹下半部不動")
		check_equal(Backdrop.tree_bend(1.0, 82.0, wind), wind * 4.0, "最高的樹，樹梢歪 4 像素")
		for row in 82:
			var gap := absf(Backdrop.tree_bend((row + 1) / 82.0, 82.0, wind) - Backdrop.tree_bend(row / 82.0, 82.0, wind))
			check(gap <= 1.0, "上下兩排最多差 1 像素，樹不會斷開")


func test_plants_sway_from_fixed_root() -> void:
	var left := 0.0
	var right := 0.0
	for i in 70:
		var seconds := i * 0.1
		check_equal(Backdrop.plant_bend(0.0, 78.0, 100.0, seconds), 0.0, "根不動")
		var tip := Backdrop.plant_bend(1.0, 78.0, 100.0, seconds)
		left = minf(left, tip)
		right = maxf(right, tip)
		for row in 78:
			var gap := absf(Backdrop.plant_bend((row + 1) / 78.0, 78.0, 100.0, seconds) - Backdrop.plant_bend(row / 78.0, 78.0, 100.0, seconds))
			check(gap <= 1.0, "上下兩排最多差 1 像素，水草不會斷開")
	check_equal([left, right], [-8.0, 8.0], "葉尖左右飄一樣遠")


## 樹根和水草根要在岸上和水底，圖也要剛好放得下
func test_boxes_fit_sheets_in_every_scene() -> void:
	for scene: Dictionary in GameData.load_file("scenes.json")["scenes"]:
		var id: String = scene["id"]
		var loaded := Backdrop._load_scene(id)
		for name: String in ["trees", "plants"]:
			for box: Array in loaded["config"][name]:
				var size: Vector2 = loaded["art"][name].get_size()
				check(box[0] + box[2] <= size.x and box[1] + box[3] <= size.y, "%s 的 %s 在圖的範圍內" % [id, name])
				check(box[5] + box[3] == 112.0 if name == "trees" else box[5] + box[3] >= 300.0, "%s 的 %s 根在地上" % [id, name])
		for glow: Dictionary in loaded["config"].get("glows", []):
			check(Rect2(Vector2.ZERO, loaded["art"]["glow"].get_size()).encloses(
					Rect2(glow["rect"][0], glow["rect"][1], glow["rect"][2], glow["rect"][3])), "%s 的燈光在圖的範圍內" % id)


func test_snow_and_rain_stay_in_the_sky() -> void:
	for i in 60:
		for step in 200:
			var seconds := step * 1.7
			for at: Vector2 in [Backdrop.snow_at(i, seconds), Backdrop.rain_at(i, seconds)]:
				check(at.x >= 0.0 and at.x < 480.0 and at.y >= 0.0 and at.y < 117.0, "雪和雨只在水面以上")


func test_lights_never_go_past_limits() -> void:
	var glow := {"seconds": 5.0, "low": 0.6, "phase": 0.2}
	for i in 100:
		var light := Backdrop.glow_at(glow, i * 0.1)
		check(light >= 0.6 and light <= 1.0, "燈光在 0.6 到 1 之間")
