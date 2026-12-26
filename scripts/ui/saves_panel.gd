class_name SavesPanel
extends MenuPage
## 存檔清單：3 個位置，可以載入、開新遊戲或刪除。刪除前會再問一次。

signal load_requested(slot: int)
signal delete_requested(slot: int)
signal closed

const ROW_HEIGHT := 68
const HINT := "切換前會先存好現在的進度"

var window_control: WindowControl
## 空字串代表不存檔（試玩）
var folder := ""

var _rows: Array[Dictionary] = []
var _hint: Label
var _files: Array[SaveFile] = []
## 正在問要不要刪除的位置，0 代表沒有
var _confirming := 0


func _build() -> void:
	visible = false
	add_button(self, Rect2(12, 50, 80, 30), closed.emit, "返回")
	_hint = add_label(self, Rect2(104, 50, 364, 30), 18, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.add_theme_color_override("font_color", UiTheme.GRAY_TEXT)
	for i in SaveFile.SLOTS:
		var slot := i + 1
		var box := add_box(self, Rect2(12, 88 + i * (ROW_HEIGHT + 6), 456, ROW_HEIGHT))
		var title := add_label(box, Rect2(16, 4, 240, 32), 22)
		var detail := add_label(box, Rect2(16, 34, 260, 28), 18)
		detail.add_theme_color_override("font_color", UiTheme.GRAY_TEXT)
		_rows.append({
			"title": title,
			"detail": detail,
			"load": add_button(box, Rect2(276, 18, 92, 32), _on_first_button.bind(slot)),
			"delete": add_button(box, Rect2(376, 18, 68, 32), _on_second_button.bind(slot)),
		})


func open() -> void:
	visible = true
	refresh()


## 重新讀清單。只在打開和刪除後讀，不用每一格畫面都讀檔。
func refresh() -> void:
	_confirming = 0
	_hint.text = "試玩不會存檔" if folder == "" else HINT
	_files.clear()
	for slot in range(1, SaveFile.SLOTS + 1):
		_files.append(SaveFile.new() if folder == "" else SaveFile.peek(folder, slot))
	update_view()


func show_message(text: String) -> void:
	_hint.text = text


func update_view() -> void:
	if not visible:
		return
	for i in _rows.size():
		_update_row(_rows[i], i + 1, _files[i])


func _update_row(row: Dictionary, slot: int, file: SaveFile) -> void:
	var is_current := folder != "" and slot == window_control.settings.save_slot
	var is_empty := file.status == SaveFile.Status.NEW_GAME and not is_current
	row["title"].text = "存檔 %d" % slot
	if is_current:
		row["detail"].text = "Lv.%d　%d 金幣" % [state.progress.level, state.coins]
	elif is_empty:
		row["detail"].text = "空的"
	elif file.status == SaveFile.Status.BROKEN:
		row["detail"].text = "壞掉了，載入時會備份"
	else:
		row["detail"].text = "Lv.%d　%d 金幣　%s" % [
			SaveReader.integer(file.data, "level", 1, SaveReader.MAX_LEVEL),
			SaveReader.integer(file.data, "coins", 0, SaveReader.MAX_COUNT),
			time_text(file.data.get("saved_at"))]
	if slot == _confirming:
		row["title"].text = "確定刪除存檔 %d？" % slot
		row["detail"].text = "刪掉就找不回來了"
		row["load"].text = "刪除"
		row["delete"].text = "取消"
	else:
		row["load"].text = "使用中" if is_current else ("新遊戲" if is_empty else "載入")
		row["delete"].text = "刪除"
	row["load"].disabled = folder == "" or (is_current and slot != _confirming)
	row["delete"].disabled = folder == "" or is_empty


## 存檔時間，例如 12/26 17:20。看不懂的內容不顯示。
static func time_text(saved_at: Variant) -> String:
	if not saved_at is String or saved_at.length() < 16 or saved_at[10] != "T":
		return ""
	return "%s/%s %s" % [saved_at.substr(5, 2), saved_at.substr(8, 2), saved_at.substr(11, 5)]


func _on_first_button(slot: int) -> void:
	if slot == _confirming:
		_confirming = 0
		delete_requested.emit(slot)
	else:
		load_requested.emit(slot)


## 正在問的時候是「取消」，平常是「刪除」。
func _on_second_button(slot: int) -> void:
	_confirming = 0 if slot == _confirming else slot
	update_view()
