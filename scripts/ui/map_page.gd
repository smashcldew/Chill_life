class_name MapPage
extends MenuPage
## 地圖：五個場景各一張直的風景，解鎖後可以免費來回。

## 出發去某個場景，選單要關掉
signal travelled

const COIN: Texture2D = preload("res://assets/sprites/coin.png")
const CARD := Vector2(88, 256)
const CARD_STEP := 92.0
const VIEW := Rect2(3, 3, 82, 178)
## 每個場景最好看的是哪一段
const VIEW_FROM := {"lake": 128.0, "reef": 396.0, "aurora": 262.0, "ice": 300.0, "abyss": 390.0}
const VIEW_Y := 26.0
## 還沒解鎖的場景只看得到影子
const LOCKED_COLOR := Color(0.2, 0.2, 0.34)

var _cards: Array[Dictionary] = []
var _coins: Label
var _box_normal := UiTheme.box(UiTheme.CREAM_DARK)
var _box_here := UiTheme.box(UiTheme.PINK)


func _build() -> void:
	add_picture(self, Rect2(330, 12, 26, 26)).texture = COIN
	_coins = add_label(self, Rect2(360, 8, 72, 34))
	for i in state.scenes.size():
		var item: Dictionary = state.scenes[i]
		var box := add_box(self, Rect2(Vector2(12 + i * CARD_STEP, 52), CARD))
		var view := SceneryBox.add_to(box, VIEW, Vector2(VIEW_FROM[item["id"]], VIEW_Y))
		view.show_scene(item["id"])
		var need := add_label(box, Rect2(0, 62, CARD.x, 30), 22, HORIZONTAL_ALIGNMENT_CENTER)
		need.add_theme_color_override("font_color", UiTheme.CREAM)
		var name_label := add_label(box, Rect2(0, 184, CARD.x, 30), 19, HORIZONTAL_ALIGNMENT_CENTER)
		name_label.text = item["name"]
		_cards.append({"box": box, "view": view, "need": need, "name": name_label,
			"button": add_button(box, Rect2(4, 222, CARD.x - 8, 30), _press.bind(item["id"]), "", 16)})


func update_view() -> void:
	_coins.text = "%d" % state.coins
	var next := state.next_scene()
	for i in _cards.size():
		_update_card(_cards[i], state.scenes[i], next)


func _update_card(card: Dictionary, item: Dictionary, next: Dictionary) -> void:
	var id: String = item["id"]
	var is_here := state.current_scene == id
	var unlocked := id in state.unlocked_scenes
	card["box"].add_theme_stylebox_override("panel", _box_here if is_here else _box_normal)
	card["name"].add_theme_color_override("font_color", UiTheme.CREAM if is_here else UiTheme.INK)
	card["view"].modulate = Color.WHITE if unlocked else LOCKED_COLOR
	card["need"].visible = not unlocked
	card["need"].text = "Lv.%d" % item["unlock_level"]
	var button: Button = card["button"]
	if unlocked:
		button.text = "在這裡" if is_here else "出發"
		button.disabled = is_here
	else:
		# 要照順序解鎖，後面的先不顯示可以買
		button.text = "%d金幣" % item["unlock_cost"]
		button.disabled = next["id"] != id or not state.can_unlock_scene(id)


func _press(id: String) -> void:
	if state.unlock_scene(id) or state.travel_to(id):
		travelled.emit()
