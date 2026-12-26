class_name SaveFile
extends RefCounted
## 讀寫存檔。有 3 個位置：save.json、save_2.json、save_3.json。
## 壞檔會先備份再從新遊戲開始，不會讓遊戲當掉。

const VERSION := 1
const SLOTS := 3

enum Status { OK, NEW_GAME, BROKEN, UNREADABLE }

## 讀檔結果。UNREADABLE 代表存檔壞了又無法備份，這時不可以存檔，免得蓋掉它
var status := Status.NEW_GAME
var data := {}


static func file_name(slot: int) -> String:
	return "save.json" if slot == 1 else "save_%d.json" % slot


## 先寫到這裡，寫完才換成正式的檔名。寫到一半斷電時，原本的存檔還在。
static func temp_name(slot: int) -> String:
	return file_name(slot) + ".tmp"


## 只看內容，不備份也不改任何檔案。給存檔清單用。
static func peek(folder: String, slot: int) -> SaveFile:
	var result := SaveFile.new()
	for name: String in [file_name(slot), temp_name(slot)]:
		var content := _parse(folder.path_join(name))
		if not content.is_empty():
			result.data = content
			result.status = Status.OK
			return result
	if FileAccess.file_exists(folder.path_join(file_name(slot))):
		result.status = Status.BROKEN
	return result


## 讀檔。檔案壞掉時會先備份。
static func read(folder: String, slot: int) -> SaveFile:
	var result := peek(folder, slot)
	var path := folder.path_join(file_name(slot))
	if FileAccess.file_exists(path) and _parse(path).is_empty() \
			and DirAccess.copy_absolute(path, _backup_path(folder, slot)) != OK:
		result.status = Status.UNREADABLE
	return result


static func write(folder: String, slot: int, content: Dictionary) -> bool:
	content["version"] = VERSION
	content["saved_at"] = Time.get_datetime_string_from_system()
	DirAccess.make_dir_recursive_absolute(folder)
	var temp_path := folder.path_join(temp_name(slot))
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(content, "\t"))
	file.close()
	if not written:
		return false
	return DirAccess.rename_absolute(temp_path, folder.path_join(file_name(slot))) == OK


## 刪掉這個位置的存檔。暫存檔也要刪，不然下次會被當成存檔讀回來。
static func delete(folder: String, slot: int) -> bool:
	for name: String in [temp_name(slot), file_name(slot)]:
		var path := folder.path_join(name)
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			return false
	return true


## 讀不到、不是正確的格式、或是比較新的版本時，回傳空的。
static func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	var text := FileAccess.get_file_as_bytes(path).get_string_from_utf8()
	if text.is_empty() or json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var version: Variant = json.data.get("version")
	if not version is float or version < 1.0 or version > VERSION:
		return {}
	return json.data


static func _backup_path(folder: String, slot: int) -> String:
	var time := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "-")
	return folder.path_join("%s.broken-%s.json" % [file_name(slot).get_basename(), time])
