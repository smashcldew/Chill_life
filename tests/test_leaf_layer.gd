extends TestCase


func test_leaves_fall_land_and_vanish() -> void:
	var layer := LeafLayer.new()
	var most := 0
	var seen := 0
	var grass := 0
	var water := 0
	for i in 12000:
		layer.update_view(0.05, i * 0.05)
		most = maxi(most, layer.leaves.size())
		seen += layer.leaves.size()
		for leaf in layer.leaves:
			if leaf["state"] != LeafLayer.State.FALLING and leaf["rest"] <= 0.0:
				if leaf["state"] == LeafLayer.State.ON_WATER:
					water += 1
					check(leaf["y"] >= 136.0 and leaf["y"] <= 160.0, "落在水面上")
				else:
					grass += 1
					check(leaf["y"] >= 112.0 and leaf["y"] <= 117.0, "落在草地上")
	check(most >= 1 and most <= 24, "同時不會太多片，最多 %d" % most)
	check(grass > 10 and water > 10, "草地和水面都會落（草地 %d、水面 %d）" % [grass, water])
	check(seen / 12000.0 > 4.0 and seen / 12000.0 < 14.0, "平均看得到幾片，實際 %.1f" % (seen / 12000.0))
	layer.free()


func test_fades_after_resting() -> void:
	check_equal(LeafLayer.alpha_at(0.0), 1.0, "剛落下時看得清楚")
	check_equal(LeafLayer.alpha_at(LeafLayer.REST_SECONDS), 1.0, "先待一下")
	check_equal(LeafLayer.alpha_at(LeafLayer.REST_SECONDS + LeafLayer.FADE_SECONDS), 0.0, "慢慢消失")
