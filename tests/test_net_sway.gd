extends TestCase


func test_still_above_water_and_sways_below() -> void:
	var left := 0.0
	var right := 0.0
	for i in 90:
		var seconds := i * 0.05
		check_equal(EquipmentLayer.net_sway(-20.0, seconds), 0.0, "水面上不動")
		check_equal(EquipmentLayer.net_sway(0.0, seconds), 0.0, "從水面開始，不會斷開")
		var bottom := EquipmentLayer.net_sway(EquipmentLayer.SWAY_DEPTH, seconds)
		left = minf(left, bottom)
		right = maxf(right, bottom)
		for depth in 80:
			var gap := absf(EquipmentLayer.net_sway(depth + 1.0, seconds) - EquipmentLayer.net_sway(depth, seconds))
			check(gap <= 1.0, "上下兩排最多差 1 像素，繩子不會斷掉")
	check_equal([left, right], [-EquipmentLayer.SWAY_PIXELS, EquipmentLayer.SWAY_PIXELS], "左右飄一樣遠")
