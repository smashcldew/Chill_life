class_name EquipmentPreview
extends Control
## 升級頁左邊的預覽：把設備放在遊戲場景裡，大小和實際一樣。
## 磁鐵會畫出範圍：實線是目前，虛線是升下一級之後。

const CAN: Texture2D = preload("res://assets/sprites/junk_can.png")
const BOTTLE: Texture2D = preload("res://assets/sprites/junk_bottle.png")
const FISH: Texture2D = preload("res://assets/sprites/fish_blue.png")
const LINE_COLOR := Color8(252, 239, 199)
const NEXT_COLOR := Color8(248, 206, 80)
const LOCKED_COLOR := Color(0, 0, 0, 0.55)
## 各設備要看的是場景的哪個位置（預覽框左上角對應的場景座標）
const VIEW_ORIGINS := {
	"magnet": Vector2(196, 102),
	"feeder": Vector2(234, 28),
	"net": Vector2(318, 28),
}

var state: GameState
var equipment_id := "magnet"
var water: WaterSurface

var _backdrop := Backdrop.new()
var _water_copy: Sprite2D
var _dock := Dock.new()
## 水面要夾在背景和設備中間，所以設備畫在另一層
var _front := Control.new()


func _ready() -> void:
	add_child(_backdrop)
	_water_copy = water.make_copy()
	add_child(_water_copy)
	add_child(_dock)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)


func update_view(backdrop_seconds: float) -> void:
	_backdrop.show_scene(state.current_scene)
	_dock.show_picture(state.find_scene(state.current_scene)["dock"])
	_backdrop.position = -_origin()
	_backdrop.update_view(backdrop_seconds)
	_water_copy.position = Vector2(0, WaterSurface.TOP) - _origin()
	_dock.position = Dock.POS - _origin()
	_front.queue_redraw()


func _origin() -> Vector2:
	return VIEW_ORIGINS[equipment_id]


func _draw_front() -> void:
	var stage := state.upgrades.stage(state.upgrades.find_equipment(equipment_id))
	var color := Color.WHITE if state.is_unlocked(equipment_id) else LOCKED_COLOR
	if equipment_id == "magnet":
		_draw_magnet(state.hero.magnet_center() - _origin(), SkinArt.equipment(equipment_id, stage))
	else:
		EquipmentLayer.draw_item(_front, equipment_id, stage, EquipmentLayer.picture_of(state, equipment_id), -_origin(), color)


func _draw_magnet(center: Vector2, texture: Texture2D) -> void:
	var upgrades := state.upgrades
	RangeCircle.draw(_front, center, upgrades.value("range") * GameState.RANGE_PIXELS, LINE_COLOR, Color(1, 1, 1, 0.16))
	if not upgrades.is_max("range"):
		RangeCircle.draw(_front, center, upgrades.next_value("range") * GameState.RANGE_PIXELS, NEXT_COLOR, Color.TRANSPARENT, true)
	for item: Array in [[CAN, Vector2(34, 164)], [BOTTLE, Vector2(124, 180)], [FISH, Vector2(36, 88)]]:
		var picture: Texture2D = item[0]
		_front.draw_texture(picture, (item[1] - picture.get_size() / 2.0).floor())
	_front.draw_rect(Rect2(center.x, 0, 1, center.y), LINE_COLOR)
	_front.draw_texture(texture, (center - texture.get_size() / 2.0).floor())
