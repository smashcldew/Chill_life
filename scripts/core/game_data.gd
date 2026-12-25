class_name GameData
extends RefCounted
## 讀取 data/ 裡的數值檔。


## 讀不到或格式錯誤時回報錯誤並回傳空的 Dictionary。
static func load_file(file_name: String) -> Dictionary:
	var path := "res://data".path_join(file_name)
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_error("數值檔讀取失敗：%s（第 %d 行 %s）" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data
