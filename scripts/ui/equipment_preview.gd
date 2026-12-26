class_name EquipmentPreview
extends Control
## 升級頁左邊的預覽：把設備放在遊戲場景裡，大小和實際一樣。
## 磁鐵會畫出範圍：實線是目前，虛線是升下一級之後。

const BACKGROUND: Texture2D = preload("res://assets/sprites/background.png")
const CAN: Texture2D = preload("res://assets/sprites/junk_can.png")
const BOTTLE: Texture2D = preload("res://assets/sprites/junk_bottle.png")
const FISH: Texture2D = preload("res://assets/sprites/fish_blue.png")
const LINE_COLOR := Color8(252, 239, 199)
const NEXT_COLOR := Color8(248, 206, 80)
const LOCKED_COLOR := Color(0, 0, 0, 0.55)
## 各設備要看的是場景的哪個位置（預覽框左上角對應的場景座標）
const VIEW_ORIGINS := {
	"magnet": Vector2(125, 51),
	"feeder": Vector2(47, 14),
	"net": Vector2(155, 14),
}

var state: GameState
var equipment_id := "magnet"


func _draw() -> void:
	var origin: Vector2 = VIEW_ORIGINS[equipment_id]
	draw_texture_rect_region(BACKGROUND, Rect2(Vector2.ZERO, size), Rect2(origin, size))
	var stage := state.upgrades.stage(state.upgrades.find_equipment(equipment_id))
	var texture := EquipmentLayer.texture_of(equipment_id, stage)
	var color := Color.WHITE if state.is_unlocked(equipment_id) else LOCKED_COLOR
	if equipment_id == "magnet":
		_draw_magnet(state.hero.magnet_center() - origin, texture)
	else:
		draw_texture(texture, EquipmentLayer.top_left_of(equipment_id, stage) - origin, color)


func _draw_magnet(center: Vector2, texture: Texture2D) -> void:
	var upgrades := state.upgrades
	RangeCircle.draw(self, center, upgrades.value("range"), LINE_COLOR, Color(1, 1, 1, 0.16))
	if not upgrades.is_max("range"):
		RangeCircle.draw(self, center, upgrades.next_value("range"), NEXT_COLOR, Color.TRANSPARENT, true)
	for item: Array in [[CAN, Vector2(17, 82)], [BOTTLE, Vector2(62, 90)], [FISH, Vector2(18, 36)]]:
		var picture: Texture2D = item[0]
		draw_texture(picture, (item[1] - picture.get_size() / 2.0).floor())
	draw_rect(Rect2(center.x, 0, 1, center.y), LINE_COLOR)
	draw_texture(texture, (center - texture.get_size() / 2.0).floor())
