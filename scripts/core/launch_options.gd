class_name LaunchOptions
extends RefCounted
## 解析遊戲自己的啟動參數（指令列中 "--" 後面的部分）。純邏輯，不依賴畫面。

const DEFAULT_SECONDS := 5.0

var screenshot_requested := false
var screenshot_path := ""
var screenshot_seconds := DEFAULT_SECONDS
## 截圖前要模擬的點擊，每筆是 Vector3(第幾秒, x, y)，座標用 240x160 的原始畫面。
## x、y 都是 -1 代表點人物。
var clicks: Array[Vector3] = []
## 參數有錯時的說明；空字串代表沒有錯。
var error := ""


static func parse(args: PackedStringArray) -> LaunchOptions:
	var options := LaunchOptions.new()
	for arg in args:
		if arg == "--screenshot" or arg.begins_with("--screenshot="):
			options.screenshot_requested = true
			options.screenshot_path = arg.trim_prefix("--screenshot").trim_prefix("=")
			if options.screenshot_path.get_extension().to_lower() != "png":
				options.error = "--screenshot 需要 .png 路徑，例如 --screenshot=tests/screenshots/main.png"
		elif arg.begins_with("--seconds="):
			var text := arg.trim_prefix("--seconds=")
			if text.is_valid_float() and text.to_float() >= 0.0:
				options.screenshot_seconds = text.to_float()
			else:
				options.error = "--seconds 需要 0 以上的數字，收到：%s" % text
		elif arg.begins_with("--click="):
			options._parse_click(arg.trim_prefix("--click="))
	return options


## 格式：秒,x,y 或 秒,hero
func _parse_click(text: String) -> void:
	var parts := text.split(",")
	if parts.size() == 2 and parts[0].is_valid_float() and parts[1] == "hero":
		clicks.append(Vector3(parts[0].to_float(), -1, -1))
	elif parts.size() == 3 and parts[0].is_valid_float() and parts[1].is_valid_float() and parts[2].is_valid_float():
		clicks.append(Vector3(parts[0].to_float(), parts[1].to_float(), parts[2].to_float()))
	else:
		error = "--click 格式是 秒,x,y 或 秒,hero，收到：%s" % text
