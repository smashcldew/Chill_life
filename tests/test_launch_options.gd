extends TestCase


func test_no_arguments() -> void:
	var options := LaunchOptions.parse(PackedStringArray())
	check_equal(options.screenshot_requested, false, "沒有參數時不截圖")
	check_equal(options.error, "", "沒有參數時沒有錯誤")


func test_path_and_seconds() -> void:
	var options := LaunchOptions.parse(PackedStringArray(["--screenshot=tests/a.png", "--seconds=2.5"]))
	check_equal(options.screenshot_requested, true, "要截圖")
	check_equal(options.screenshot_path, "tests/a.png", "路徑")
	check_equal(options.screenshot_seconds, 2.5, "秒數")
	check_equal(options.error, "", "沒有錯誤")


func test_default_seconds() -> void:
	var options := LaunchOptions.parse(PackedStringArray(["--screenshot=a.png"]))
	check_equal(options.screenshot_seconds, 5.0, "預設 5 秒")


func test_bad_arguments() -> void:
	for args: Array in [["--screenshot"], ["--screenshot="], ["--screenshot=a.txt"],
			["--screenshot=a.png", "--click=1,2"], ["--screenshot=a.png", "--speed=0"], ["--screenshot=a.png", "--click=x,hero"],
			["--screenshot=a.png", "--seconds=abc"], ["--screenshot=a.png", "--seconds=-1"]]:
		var options := LaunchOptions.parse(PackedStringArray(args))
		check(options.screenshot_requested and options.error != "", "應該回報錯誤：%s" % [args])


func test_clicks() -> void:
	var options := LaunchOptions.parse(PackedStringArray(["--screenshot=a.png", "--click=1,hero", "--click=2.5,30,40", "--click=3,fish"]))
	check_equal(options.clicks, [{"seconds": 1.0, "target": "hero"},
			{"seconds": 2.5, "position": Vector2(30, 40)}, {"seconds": 3.0, "target": "fish"}] as Array[Dictionary], "模擬點擊")
	check_equal(options.error, "", "沒有錯誤")


func test_save_folder() -> void:
	check_equal(LaunchOptions.parse(PackedStringArray()).save_folder, "user://", "一般執行會存檔")
	check_equal(LaunchOptions.parse(PackedStringArray(["--screenshot=a.png"])).save_folder, "", "截圖模式不動存檔")
	for args: Array in [["--screenshot=a.png", "--save-folder=C:/t"], ["--save-folder=C:/t", "--screenshot=a.png"]]:
		check_equal(LaunchOptions.parse(PackedStringArray(args)).save_folder, "C:/t", "可以指定資料夾")
