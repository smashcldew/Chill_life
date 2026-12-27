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
		check(layer.count() <= 10, "前一次的到底會消失，不會越來越多，實際 %d" % layer.count())
		for step in 199:
			layer.update_view(0.05)
	check_equal(seen.size(), 3, "3、4、5 顆都會出現")
	layer.free()


func test_sinks_slowly() -> void:
	var depth := FeedLayer.BOTTOM - FeedLayer.WATER_LINE
	check(depth / FeedLayer.SINK_SPEED.y > 11.0, "最快也要 11 秒才到底")
	check(depth / FeedLayer.SINK_SPEED.x < 18.0, "最慢 18 秒內到底")


func test_gets_more_transparent_near_bottom() -> void:
	check_equal(FeedLayer.alpha_at(150.0), 1.0, "水面上不透明")
	check(FeedLayer.alpha_at(200.0) > FeedLayer.alpha_at(260.0), "越深越透明")
	check_equal(FeedLayer.alpha_at(FeedLayer.BOTTOM), 0.0, "到水底完全看不見")


## 四種外觀的圖，最下面那一排就是出口
func test_outlet_matches_every_stage() -> void:
	for stage in [1, 2, 3, 4]:
		var used := SkinArt.equipment("feeder", stage, Wardrobe.FIRST).get_image().get_used_rect()
		var outlet := EquipmentLayer.feeder_outlet(stage) - EquipmentLayer.top_left_of("feeder", stage)
		check_equal(outlet.y, float(used.end.y + EquipmentLayer.FEEDER_PIPE_EXTRA), "第 %d 階段的出口高度" % stage)
		# 管子在圖的最右邊，開口寬 12 像素
		check_equal(outlet.x, used.end.x - 6.0, "第 %d 階段的出口位置" % stage)
		check_equal(EquipmentLayer.feeder_outlet(stage).y, EquipmentLayer.WATER_LINE, "第 %d 階段的管口貼著水面" % stage)
