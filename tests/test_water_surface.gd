extends TestCase


func test_ripple_calms_down() -> void:
	check_equal(WaterSurface.ripple_power(-1.0), 0.0, "平常沒有波浪")
	check_equal(WaterSurface.ripple_power(0.0), 1.0, "一開始最強")
	var last := 1.0
	for i in range(1, 30):
		var power := WaterSurface.ripple_power(i * 0.1)
		check(power <= last, "越來越平靜")
		last = power
	check_equal(last, 0.0, "最後完全平靜")
