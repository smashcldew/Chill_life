class_name AchievementPage
extends MenuPage
## 成就清單：名稱、條件、進度和金幣獎勵。達成時自動發獎勵，這裡只負責顯示。

const ROWS := 4
const COIN: Texture2D = preload("res://assets/sprites/coin.png")

var _rows: Array[Dictionary] = []
var _pager: Pager


func _build() -> void:
	for i in ROWS:
		var box := add_box(self, Rect2(12, 50 + i * 56, 456, 52))
		var coin := add_picture(box, Rect2(360, 12, 26, 26))
		coin.texture = COIN
		_rows.append({
			"box": box,
			"text": add_label(box, Rect2(12, 2, 340, 28), 18),
			"progress": add_label(box, Rect2(200, 2, 140, 28), 18, HORIZONTAL_ALIGNMENT_RIGHT),
			"bar": ProgressStrip.add_to(box, Rect2(12, 32, 328, 14)),
			"reward": add_label(box, Rect2(390, 10, 64, 30)),
		})
	_pager = Pager.new()
	add_child(_pager)
	_pager.position = Vector2((PAGE_SIZE.x - Pager.WIDTH) / 2.0, 280)


func update_view() -> void:
	var achievements := state.achievements
	_pager.update_view(ceili(achievements.items.size() / float(ROWS)))
	for i in ROWS:
		var row := _rows[i]
		var index := _pager.page * ROWS + i
		row["box"].visible = index < achievements.items.size()
		if index >= achievements.items.size():
			continue
		var item: Dictionary = achievements.items[index]
		var done := achievements.is_done(item["id"])
		var target := achievements.target(item, state)
		var current := target if done else achievements.current(item, state)
		row["text"].text = "%s：%s" % [item["name"], item["text"]]
		row["progress"].text = "完成" if done else _progress_text(item, current, target)
		row["progress"].add_theme_color_override("font_color", UiTheme.PINK if done else UiTheme.GRAY_TEXT)
		row["bar"].ratio = float(current) / target
		row["reward"].text = "+%d" % item["reward"]


static func _progress_text(item: Dictionary, current: int, target: int) -> String:
	if item["type"] == "fishing_minutes":
		return "%.1f/%d 小時" % [floorf(current / 6.0) / 10.0, target / 60]
	return "%d/%d" % [current, target]
