extends TestCase
## 場景裡的小人：位置要和原尺寸的人物對得上，臉上的東西縮小後要落在同一格。


## 原尺寸的點縮小後在框裡的哪裡
func _shrunk(at: Vector2) -> Vector2:
	return Hero.FEET + (at - Hero.FEET) * Hero.SCALE


func test_line_starts_at_shrunk_rod_tip() -> void:
	check(_shrunk(HeroBody.ROD_TIP).distance_to(HeroLogic.ROD_TIP) < 1.0, "釣線從縮小後的竿尖開始")


func test_canvas_holds_every_pose() -> void:
	var canvas := Rect2(Vector2.ZERO, Hero.CANVAS / Hero.SCALE)
	var poses := {
		"站著": Rect2(Vector2.ZERO, HeroBody.SIZE),
		"釣竿": Rect2(HeroBody.ROD_TIP, Vector2(2, 2)),
		"舉高的釣竿": Rect2(HeroBody.RAISED_ROD_TIP, Vector2(2, 2)),
		"躺著的身體": Rect2(HeroBody.LYING_AT, HeroArt.LYING_SIZE),
		"躺著的腿": Rect2(HeroBody.LEGS_AT, HeroBody.LEGS_SIZE),
	}
	for pose: String in poses:
		var area: Rect2 = poses[pose]
		area.position += Hero.BODY_AT
		check(canvas.encloses(area), "%s 沒有超出畫布" % pose)


## 每種眼睛和嘴巴在小人臉上都畫得出來，而且正面兩隻眼睛左右對稱
func test_small_face_for_every_look() -> void:
	var looks := Looks.new(GameData.load_file("looks.json"))
	for item: Dictionary in looks.items("mouth"):
		check(HeroArt.SMALL_MOUTHS.has(item["id"]), "%s 有小人的嘴型" % item["name"])
	for part: String in ["eyes", "mouth"]:
		for item: Dictionary in looks.items(part):
			for pose in HeroBody.POSES:
				var used := HeroArt._small_part(part, pose, item["id"]).get_used_rect()
				check(used.has_area() and Rect2i(4, 14, 24, 14).encloses(used), "%s %s 畫在臉上" % [item["name"], pose])
	for item: Dictionary in looks.items("eyes"):
		var used := HeroArt._small_part("eyes", "idle", item["id"]).get_used_rect()
		check(absi(used.position.x - (32 - used.end.x)) <= 1, "%s 左右對稱" % item["name"])


## 換裝和捏角用的是原尺寸的臉，不會被小人的臉蓋掉
func test_full_size_picture_is_unchanged() -> void:
	var looks := Looks.new(GameData.load_file("looks.json"))
	var full := HeroArt.picture("default", "idle", looks).get_image().get_data()
	var small := HeroArt.small_picture("default", "idle", looks).get_image().get_data()
	check(full != small, "兩種臉不一樣")
	check(HeroArt.picture("default", "idle", looks).get_image().get_data() == full, "原尺寸的圖沒有變")


func test_click_area() -> void:
	var hero := Hero.new()
	hero.logic = HeroLogic.new(GameData.load_file("hero.json"), RandomNumberGenerator.new())
	hero.logic.x = 200.0
	hero.position = Vector2(200, HeroLogic.SHORE_TOP)
	check(hero.contains_point(Vector2(216, 100)), "點身體有反應")
	check(hero.contains_point(Vector2(216, 84)), "點頭有反應")
	check(not hero.contains_point(Vector2(216, 70)), "頭上空空的地方沒反應")
	hero.logic.has_chair = true
	hero.logic.is_resting = true
	hero.logic.rest_kind = HeroLogic.REST_LOUNGE
	check(hero.contains_point(Vector2(230, 100)), "躺著時點腿有反應")
	hero.free()
