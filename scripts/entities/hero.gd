class_name Hero
extends Node2D
## 人物的畫面：散步動畫、釣竿、釣線、磁鐵、集中力倒數條。規則在 HeroLogic。

const SIZE := Vector2(16, 24)
const GROUND_TOP := 32.0
const DOCK_TOP := 30.0
const STEP_SECONDS := 0.18
const ROD_TIP := HeroLogic.ROD_TIP
const MAGNET_SIZE := HeroLogic.MAGNET_SIZE
## 磁鐵收到最高時，離竿尖的距離
const REELED_IN := 5.0

const ROD_DARK := Color8(98, 58, 44)
const ROD_LIGHT := Color8(150, 100, 70)
const LINE_COLOR := Color8(252, 242, 214)
const BAR_FRAME := Color8(42, 27, 45)
const BAR_EMPTY := Color8(31, 63, 95)
const BAR_FILL := Color8(248, 206, 80)

var logic: HeroLogic
var magnet_y := 0.0
var magnet_texture: Texture2D
## 碼頭左右緣，站在上面時要高一點
var dock_left := 0.0
var dock_right := 0.0

var _idle: Texture2D = preload("res://assets/sprites/hero_idle.png")
## 側面圖畫的是面向右，往左走時翻轉
var _side: Array[Texture2D] = [
	preload("res://assets/sprites/hero_side_2.png"),
	preload("res://assets/sprites/hero_side_1.png"),
]
var _fish: Texture2D = preload("res://assets/sprites/hero_fish.png")
var _walk_time := 0.0


func update_view(delta: float) -> void:
	_walk_time = _walk_time + delta if logic.is_moving else 0.0
	var center := logic.x + SIZE.x / 2.0
	var on_dock := center >= dock_left and center <= dock_right
	position = Vector2(roundf(logic.x), DOCK_TOP if on_dock else GROUND_TOP)
	queue_redraw()


## 點擊範圍比圖片大 2 像素，比較好點。
func contains_point(point: Vector2) -> bool:
	return Rect2(position, SIZE).grow(2).has_point(point)


func _draw() -> void:
	var has_line := logic.line_progress > 0.0 or logic.state == HeroLogic.State.FISHING
	var texture := _idle
	if has_line:
		texture = _fish
	elif logic.is_moving:
		texture = _side[int(_walk_time / STEP_SECONDS) % 2]
	# 寬度為負值時 Godot 會水平翻轉圖片
	draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2(SIZE.x * logic.facing, SIZE.y)), false)
	if has_line:
		_draw_fishing_line()
	if logic.state == HeroLogic.State.FISHING:
		_draw_focus_bar()


func _draw_fishing_line() -> void:
	_draw_pixel_line(Vector2i(15, 17), Vector2i(ROD_TIP), ROD_DARK)
	_draw_pixel_line(Vector2i(15, 16), Vector2i(ROD_TIP) + Vector2i(-1, 0), ROD_LIGHT)
	var bottom := roundf(lerpf(ROD_TIP.y + REELED_IN, magnet_y - position.y, logic.line_progress))
	draw_rect(Rect2(ROD_TIP, Vector2(1, bottom - ROD_TIP.y)), LINE_COLOR)
	# 大一點的磁鐵也以同一個中心點擺放
	var center := Vector2(ROD_TIP.x, bottom + MAGNET_SIZE.y / 2.0)
	draw_texture(magnet_texture, (center - magnet_texture.get_size() / 2.0).floor())


func _draw_focus_bar() -> void:
	draw_rect(Rect2(-2, -7, 20, 5), BAR_FRAME)
	draw_rect(Rect2(-1, -6, 18, 3), BAR_EMPTY)
	draw_rect(Rect2(-1, -6, ceilf(18.0 * logic.focus_ratio()), 3), BAR_FILL)


func _draw_pixel_line(from: Vector2i, to: Vector2i, color: Color) -> void:
	for point in Geometry2D.bresenham_line(from, to):
		draw_rect(Rect2(point, Vector2.ONE), color)
