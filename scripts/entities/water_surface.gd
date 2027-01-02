class_name WaterSurface
extends Sprite2D
## 岸邊的水面：岸上景物的倒影，加上水波和浪線。
## 倒影是把另一份岸上景物上下顛倒、高度壓成一半，畫在一張小圖上，再交給 water.gdshader 加水波。

const TOP := 128
const SIZE := Vector2i(480, 42)
## 一秒只重畫 5 次，看起來才像一格一格的像素動畫，也比較省電
const STEP_SECONDS := 0.2
## 水的顏色從背景圖的這個位置取，換場景時會跟著變
const WATER_COLOR_AT := Vector2i(6, 176)
## 垃圾拉出水面時的波浪：幾秒後平靜、每秒散開幾個像素
const RIPPLE_SECONDS := 2.6
const RIPPLE_SPEED := 62.0
## 波浪動得快，更新得比倒影密
const RIPPLE_STEP := 1.0 / 15.0

## 要倒映的景物放在這裡，座標和場景一樣
var shore := Node2D.new()

## 蓋在岸上景物的倒影前面，例如棧道，座標就是水面的座標
var near := Node2D.new()

var _viewport := SubViewport.new()
var _step_left := 0.0
var _steps := 0
## 波浪開始幾秒了；負數 = 沒有波浪
var _ripple_age := -1.0


func _init() -> void:
	_viewport.size = SIZE
	_viewport.disable_3d = true
	_viewport.gui_disable_input = true
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	shore.scale = Vector2(1, -0.5)
	# 差 0.25 讓取樣剛好落在像素正中間
	shore.position = Vector2(0, TOP * 0.5 - 0.25)
	_viewport.add_child(shore)
	_viewport.add_child(near)
	centered = false
	position = Vector2(0, TOP)
	texture = _viewport.get_texture()
	var water := ShaderMaterial.new()
	water.shader = preload("res://assets/shaders/water.gdshader")
	material = water


func set_background(background: Texture2D, foam := Color8(150, 219, 181)) -> void:
	(material as ShaderMaterial).set_shader_parameter("foam", foam)
	_step_left = 0.0
	var image := background.get_image()
	if image != null:
		(material as ShaderMaterial).set_shader_parameter("water", image.get_pixelv(WATER_COLOR_AT))


## 從 x 的位置往左右散開小波浪，附近的倒影跟著晃。
func ripple(x: float) -> void:
	_ripple_age = 0.0
	(material as ShaderMaterial).set_shader_parameter("ripple_x", x)


## 波浪剩多少力道：一開始是 1，慢慢平靜到 0。
static func ripple_power(age: float) -> float:
	if age < 0.0 or age >= RIPPLE_SECONDS:
		return 0.0
	return 1.0 - age / RIPPLE_SECONDS


func _advance_ripple(delta: float) -> void:
	if _ripple_age < 0.0:
		return
	_ripple_age += delta
	var age := snappedf(_ripple_age, RIPPLE_STEP)
	var water := material as ShaderMaterial
	water.set_shader_parameter("ripple_radius", age * RIPPLE_SPEED)
	water.set_shader_parameter("ripple_power", ripple_power(age))
	if age >= RIPPLE_SECONDS:
		_ripple_age = -1.0


## 該重畫倒影時回傳 true，這時要一起更新 shore 裡的景物。
func advance(delta: float) -> bool:
	_advance_ripple(delta)
	_step_left -= delta
	if _step_left > 0.0:
		return false
	_step_left = fposmod(_step_left, STEP_SECONDS)
	_steps += 1
	(material as ShaderMaterial).set_shader_parameter("step_time", float(_steps))
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true


## 另外放一片相同的水面，給升級頁的預覽用。
func make_copy() -> Sprite2D:
	var copy := Sprite2D.new()
	copy.centered = false
	copy.texture = texture
	copy.material = material
	return copy
