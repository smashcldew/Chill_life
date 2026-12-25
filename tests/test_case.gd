class_name TestCase
extends RefCounted
## 測試的基底類別。新測試：在 tests/ 建立 test_xxx.gd 並繼承它，方法名稱以 test_ 開頭。

var check_count := 0
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	check_count += 1
	if not condition:
		failures.append(message)


func check_equal(actual: Variant, expected: Variant, message: String) -> void:
	check(typeof(actual) == typeof(expected) and actual == expected,
			"%s（預期 %s，實際 %s）" % [message, expected, actual])
