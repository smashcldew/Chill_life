class_name LaunchOptions
extends RefCounted
## 解析遊戲自己的啟動參數（指令列中 "--" 後面的部分）。純邏輯，不依賴畫面。

const DEFAULT_SECONDS := 5.0

var screenshot_requested := false
var screenshot_path := ""
var screenshot_seconds := DEFAULT_SECONDS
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
	return options
