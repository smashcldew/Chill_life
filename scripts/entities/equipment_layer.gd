class_name EquipmentLayer
extends Node2D
## 擺在岸邊的餵食器和撈網。解鎖後才出現，外觀隨階段變大。

const GROUND_Y := 55.0
const FEEDER_X := 88.0
const NET_X := 182.0
## 各階段圖片裡，對齊 (設備 x, 地面 y) 的點。和 art/make_art.py 回傳的地面錨點相同。
const FEEDER_ANCHORS: Array[Vector2] = [Vector2(7, 17), Vector2(8, 20), Vector2(10, 23), Vector2(12, 29)]
const NET_ANCHORS: Array[Vector2] = [Vector2(3, 16), Vector2(3, 20), Vector2(3, 26), Vector2(3, 30)]

## 圖要一直留著：只在畫的時候載入的話，畫完就被釋放，畫面上會變成白色方塊
static var _textures := {}

var state: GameState


## 設備某個階段的圖。介面的預覽圖也用這個。
static func texture_of(equipment_id: String, stage: int) -> Texture2D:
	var file := "magnet" if stage == 1 else "magnet_%d" % stage
	match equipment_id:
		"feeder":
			file = "feeder_%d" % stage
		"net":
			file = "auto_net_%d" % stage
	if not _textures.has(file):
		_textures[file] = load("res://assets/sprites/%s.png" % file)
	return _textures[file]


func update_view() -> void:
	queue_redraw()


func _draw() -> void:
	_draw_item("feeder", FEEDER_X, FEEDER_ANCHORS)
	_draw_item("net", NET_X, NET_ANCHORS)


func _draw_item(id: String, x: float, anchors: Array[Vector2]) -> void:
	if not state.is_unlocked(id):
		return
	var stage := state.upgrades.stage(state.upgrades.find_equipment(id))
	draw_texture(texture_of(id, stage), Vector2(x, GROUND_Y) - anchors[stage - 1])
