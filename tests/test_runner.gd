extends Node
## 執行 tests/ 裡所有 test_*.gd。結束代碼 0 = 全部通過，1 = 有失敗。

const TEST_DIR := "res://tests"
const NOT_TESTS: Array[String] = ["test_runner.gd", "test_case.gd"]

var _catcher := ErrorCatcher.new()
var _passed := 0
var _failed := 0


func _ready() -> void:
	OS.add_logger(_catcher)
	for file_name in DirAccess.get_files_at(TEST_DIR):
		if file_name.begins_with("test_") and file_name.ends_with(".gd") and file_name not in NOT_TESTS:
			_run_file(file_name)
	OS.remove_logger(_catcher)

	if _passed + _failed == 0:
		_failed += 1
		print("[失敗] 沒有找到任何測試")
	print("測試結果：%d 個通過，%d 個失敗" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _run_file(file_name: String) -> void:
	var script := load(TEST_DIR.path_join(file_name)) as GDScript
	if script == null or not script.can_instantiate():
		_report(file_name, ["測試檔載入失敗"] + _catcher.take())
		return
	var found := false
	for method in script.get_script_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with("test_"):
			continue
		found = true
		# 每個測試用全新的物件，互不影響
		var instance: Variant = script.new()
		if not instance is TestCase:
			_report(file_name, ["測試檔必須繼承 TestCase"])
			return
		var test: TestCase = instance
		test.call(method_name)
		var problems: Array = test.failures + _catcher.take()
		if test.check_count == 0:
			problems.append("沒有做任何檢查")
		_report("%s / %s" % [file_name, method_name], problems)
	if not found:
		_report(file_name, ["檔案裡沒有 test_ 開頭的方法"])


func _report(label: String, problems: Array) -> void:
	if problems.is_empty():
		_passed += 1
		print("[通過] %s" % label)
		return
	_failed += 1
	print("[失敗] %s" % label)
	for problem in problems:
		print("       - %s" % problem)
