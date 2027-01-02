class_name LaunchOptions
extends RefCounted
## 解析遊戲自己的啟動參數（指令列中 "--" 後面的部分）。純邏輯，不依賴畫面。

const DEFAULT_SECONDS := 5.0
const CLICK_TARGETS: Array[String] = ["hero", "fish", "magnet", "house"]

var screenshot_requested := false
var screenshot_path := ""
var screenshot_seconds := DEFAULT_SECONDS
## 截圖模式時遊戲加快的倍數，用來檢查要等很久的畫面
var speed := 1
## 有沒有指定一開始的等級或金幣（只在截圖模式有效）
var progress_given := false
var level := 1
var coins := 0
## 截圖時直接從哪個場景開始；空字串 = 不指定
var scene := ""
## 存檔放在哪個資料夾；空字串代表不存檔也不讀檔。截圖模式預設不存，才不會動到真的進度
var save_folder := "user://"
## 截圖前要模擬的點擊。每筆有 seconds，以及 target（CLICK_TARGETS 其中之一）或 position（480x320 座標）。
var clicks: Array[Dictionary] = []
## 參數有錯時的說明；空字串代表沒有錯。
var error := ""


static func parse(args: PackedStringArray) -> LaunchOptions:
	var options := LaunchOptions.new()
	var save_folder_given := false
	for arg in args:
		if arg == "--screenshot" or arg.begins_with("--screenshot="):
			options.screenshot_requested = true
			if not save_folder_given:
				options.save_folder = ""
			options.screenshot_path = arg.trim_prefix("--screenshot").trim_prefix("=")
			if options.screenshot_path.get_extension().to_lower() != "png":
				options.error = "--screenshot 需要 .png 路徑，例如 --screenshot=tests/screenshots/main.png"
		elif arg.begins_with("--seconds="):
			var text := arg.trim_prefix("--seconds=")
			if text.is_valid_float() and text.to_float() >= 0.0:
				options.screenshot_seconds = text.to_float()
			else:
				options.error = "--seconds 需要 0 以上的數字，收到：%s" % text
		elif arg.begins_with("--speed="):
			var text := arg.trim_prefix("--speed=")
			if text.is_valid_int() and text.to_int() >= 1 and text.to_int() <= 100:
				options.speed = text.to_int()
			else:
				options.error = "--speed 需要 1 到 100 的整數，收到：%s" % text
		elif arg.begins_with("--save-folder="):
			save_folder_given = true
			options.save_folder = arg.trim_prefix("--save-folder=")
		elif arg.begins_with("--level="):
			options.progress_given = true
			options.level = options._parse_count(arg, "--level=", 1)
		elif arg.begins_with("--coins="):
			options.progress_given = true
			options.coins = options._parse_count(arg, "--coins=", 0)
		elif arg.begins_with("--scene="):
			options.scene = arg.trim_prefix("--scene=")
		elif arg.begins_with("--click="):
			options._parse_click(arg.trim_prefix("--click="))
	return options


func _parse_count(arg: String, prefix: String, minimum: int) -> int:
	var text := arg.trim_prefix(prefix)
	if text.is_valid_int() and text.to_int() >= minimum:
		return text.to_int()
	error = "%s 需要 %d 以上的整數，收到：%s" % [prefix, minimum, text]
	return minimum


## 格式：秒,x,y 或 秒,目標（目標見 CLICK_TARGETS）
func _parse_click(text: String) -> void:
	var parts := text.split(",")
	if parts.size() == 2 and parts[0].is_valid_float() and parts[1] in CLICK_TARGETS:
		clicks.append({"seconds": parts[0].to_float(), "target": parts[1]})
	elif parts.size() == 3 and parts[0].is_valid_float() and parts[1].is_valid_float() and parts[2].is_valid_float():
		clicks.append({"seconds": parts[0].to_float(), "position": Vector2(parts[1].to_float(), parts[2].to_float())})
	else:
		error = "--click 格式是 秒,x,y 或 秒,目標（hero、fish、magnet、house），收到：%s" % text
