extends TestCase


func test_small_move_is_still_a_click() -> void:
	var drag := WindowDrag.new()
	drag.press(Vector2i(500, 400), Vector2i(300, 200))
	check(not drag.move(Vector2i(503, 402)), "手抖一下不算拖曳")
	check(not drag.is_dragging, "還是點擊")
	drag.release()
	check(not drag.move(Vector2i(900, 900)), "放開後移動滑鼠不會拖")


func test_window_follows_mouse() -> void:
	var drag := WindowDrag.new()
	drag.press(Vector2i(500, 400), Vector2i(300, 200))
	check(drag.move(Vector2i(510, 400)), "移動夠遠就開始拖")
	check(not drag.move(Vector2i(520, 400)), "只有開始的那一刻回傳 true")
	check_equal(drag.window_position(Vector2i(450, 470)), Vector2i(250, 270), "視窗跟著滑鼠走")
	check(drag.is_dragging, "拖回原點附近也還是拖曳")
	drag.release()
	check(not drag.is_dragging and not drag.is_pressed, "放開就結束")
