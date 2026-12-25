class_name ErrorCatcher
extends Logger
## 收集執行中的錯誤。測試中途出錯時 GDScript 只會中斷該函式，不攔截的話會被誤判為通過。

var _errors: Array[String] = []
var _mutex := Mutex.new()


func _log_error(_function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return
	_mutex.lock()
	_errors.append("%s（%s:%d）" % [rationale if rationale != "" else code, file, line])
	_mutex.unlock()


func take() -> Array[String]:
	_mutex.lock()
	var result := _errors.duplicate()
	_errors.clear()
	_mutex.unlock()
	return result
