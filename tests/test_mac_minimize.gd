extends TestCase


func test_border_removed_after_reopening() -> void:
	var minimize := MacMinimize.new()
	check(not minimize.update(false, 10.0), "沒有按縮小就不做事")
	minimize.start()
	check(not minimize.update(false, 0.5), "縮小動畫還在跑")
	check(not minimize.update(true, 0.1), "縮小中")
	check(not minimize.update(true, 1000.0), "縮小很久也一樣")
	check(minimize.update(false, 0.1), "重新打開就拿掉邊框")
	check(not minimize.is_active, "結束")
	check(not minimize.update(false, 0.1), "只做一次")


func test_gives_up_when_minimize_fails() -> void:
	var minimize := MacMinimize.new()
	minimize.start()
	check(not minimize.update(false, MacMinimize.GIVE_UP_SECONDS - 0.5), "還在等")
	check(minimize.update(false, 1.0), "等太久就放棄，不會一直留著邊框")
	minimize.start()
	check(not minimize.update(false, 0.5), "下次縮小重新計時")
