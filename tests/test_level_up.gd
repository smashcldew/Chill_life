extends TestCase


func test_text_fits_screen() -> void:
	check(LevelUpLayer.text_width() <= 440, "大字放得進畫面，實際寬 %d" % LevelUpLayer.text_width())
	for letter in LevelUpLayer.TEXT:
		var rows: Array = LevelUpLayer.GLYPHS[letter]
		check_equal(rows.size(), 6, "%s 的高度" % letter)
		for row: String in rows:
			check_equal(row.length(), (rows[0] as String).length(), "%s 每一列一樣寬" % letter)


func test_appears_and_fades_away() -> void:
	var layer := LevelUpLayer.new()
	check_equal(layer.visible, false, "平常看不見")
	layer.play(7)
	layer.update_view(1.0)
	check_equal(layer.visible, true, "升級時出現")
	check_equal(LevelUpLayer.strength(1.0), 1.0, "中間最亮")
	layer.play(8)
	layer.update_view(1.0)
	check_equal(layer.visible, true, "連續升級會重新播放")
	layer.update_view(LevelUpLayer.SECONDS)
	check_equal(layer.visible, false, "播完就消失")
	check_equal(LevelUpLayer.strength(0.0), 0.0, "一開始是暗的")
	layer.free()
