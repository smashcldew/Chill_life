class_name MacMinimize
extends RefCounted
## Mac 縮小視窗時會暫時把邊框加回來，這裡判斷什麼時候該再拿掉。純邏輯，不依賴畫面。

## 一直沒有縮小成功時，等這麼久就放棄，把邊框拿掉
const GIVE_UP_SECONDS := 3.0

var is_active := false

var _was_minimized := false
var _waited := 0.0


func start() -> void:
	is_active = true
	_was_minimized = false
	_waited = 0.0


## 回傳 true 代表視窗已經重新打開（或縮小失敗），現在該把邊框拿掉。
func update(is_minimized: bool, delta: float) -> bool:
	if not is_active:
		return false
	if is_minimized:
		_was_minimized = true
		return false
	# 縮小有動畫，一開始還不算縮小
	_waited += delta
	if not _was_minimized and _waited < GIVE_UP_SECONDS:
		return false
	is_active = false
	return true
