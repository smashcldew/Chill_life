class_name Hero
extends Node2D
## 場景裡的小人。HeroBody 先把人物和釣竿用原尺寸畫在一張看不見的小畫布上，再縮成 60% 顯示，
## 所以換裝和捏角用的圖不用另外畫一份。釣線、磁鐵、倒數條、z 和熱氣不縮小，畫在這裡。
## 位置是原尺寸的框（32x48）左上角，縮小時以腳底中央為準。規則在 HeroLogic。

const SCALE := 0.6
## 腳底中央在原尺寸的框的哪裡、在小人圖（20x29）的哪裡
const FEET := Vector2(16, 48)
const SMALL_FEET := Vector2(9.5, 29)
## 小畫布縮小後多大，以及人物的框在原尺寸畫布上的位置。四周要留給釣竿、舉高的手和躺著的身體
const CANVAS := Vector2(96, 72)
const BODY_AT := Vector2(44, 44)
## 小人圖的左上角在縮小後的畫布的哪裡
const MARGIN := Vector2(26, 26)
## 點得到的範圍：站著的時候、躺著的時候
const AREA := Rect2(6, 19, 20, 29)
const LYING_AREA := Rect2(-9, 12, 47, 34)
const MAGNET_SIZE := HeroLogic.MAGNET_SIZE
const ROD_TIP := HeroLogic.ROD_TIP
## 把垃圾拉出水面時，人物跳一下
const HOP_SECONDS := 0.3
const HOP_HEIGHT := 6.0
const SNORE_SECONDS := 1.6
## 打瞌睡時 z 從哪裡飄出來：坐著、躺著
const SNORE_FROM := Vector2(23, 23)
const SNORE_FROM_LYING := Vector2(8, 14)
const STEAM_FROM := Vector2(16, 38)
const BAR := Rect2(0, 6, 32, 8)

const LINE_COLOR := Color8(252, 242, 214)
const BAR_FRAME := Color8(42, 27, 45)
const BAR_EMPTY := Color8(31, 63, 95)
const BAR_FILL := Color8(248, 206, 80)
const BAR_FILL_AUTO := Color8(104, 194, 176)

var logic: HeroLogic:
	set(value):
		logic = value
		_body.logic = value
var magnet_y := 0.0
var magnet_texture: Texture2D
## 水面倒影裡不畫倒數條
var show_focus_bar := true

var _viewport := SubViewport.new()
var _body := HeroBody.new()
var _small := Node2D.new()


func _init() -> void:
	_viewport.size = Vector2i((CANVAS / SCALE).ceil()) + Vector2i.ONE
	_viewport.disable_3d = true
	_viewport.gui_disable_input = true
	_viewport.transparent_bg = true
	_viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_viewport)
	_body.position = BODY_AT
	_viewport.add_child(_body)
	var shrink := ShaderMaterial.new()
	shrink.shader = preload("res://assets/shaders/shrink.gdshader")
	shrink.set_shader_parameter("small_size", CANVAS)
	shrink.set_shader_parameter("step_size", 1.0 / SCALE)
	shrink.set_shader_parameter("origin", BODY_AT + FEET - (MARGIN + SMALL_FEET) / SCALE)
	_small.material = shrink
	_small.show_behind_parent = true
	_small.draw.connect(_draw_small)
	add_child(_small)


## 換上正在穿的衣服和長相。
func wear(wardrobe: Wardrobe, looks: Looks) -> void:
	_body.wear(wardrobe, looks)


func update_view(delta: float) -> void:
	position = Vector2(roundf(logic.x), roundf(logic.top()))
	_body.line_length = _magnet_top() - ROD_TIP.y
	_body.update_view(delta)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_small.position = Vector2(0, -_hop())
	_small.self_modulate.a = 1.0 - logic.hidden_ratio()
	_small.queue_redraw()
	queue_redraw()


## 點擊範圍比圖片大 4 像素，比較好點。在小木屋裡時點不到。
func contains_point(point: Vector2) -> bool:
	var area := LYING_AREA if logic.is_lying() else AREA
	return logic.hidden_ratio() < 1.0 and area.grow(4).has_point(point - position)


## 把垃圾拉出水面時，跳起來多高。
func _hop() -> float:
	if logic.toss_time > 0.0:
		return roundf(sin(minf(logic.toss_time / HOP_SECONDS, 1.0) * PI) * HOP_HEIGHT)
	return 0.0


func _draw_small() -> void:
	# 面向左時整張翻過來，腳底中央那一格要留在原地。寬度為負值時 Godot 會水平翻轉圖片
	var is_left := logic.is_moving and logic.facing < 0
	var feet := (MARGIN + SMALL_FEET).floor()
	var corner := FEET - Vector2(CANVAS.x - 1.0 - feet.x if is_left else feet.x, feet.y)
	_small.draw_texture_rect(_viewport.get_texture(), Rect2(corner, CANVAS * Vector2(-1 if is_left else 1, 1)), false)


func _draw() -> void:
	if logic.toss_time > 0.0:
		return
	if logic.line_progress > 0.0 or logic.state == HeroLogic.State.FISHING:
		_draw_line()
		if show_focus_bar and logic.state == HeroLogic.State.FISHING:
			_draw_focus_bar()
	elif logic.is_resting and logic.rest_kind == HeroLogic.REST_DOZE:
		_draw_snore(SNORE_FROM_LYING if logic.is_lying() else SNORE_FROM)
	elif logic.is_resting and logic.rest_kind == "drink" and HeroBody.sip_ratio(logic.rest_time) <= 0.0:
		_draw_steam()


## 磁鐵上緣現在的高度，相對於框的上緣。
func _magnet_top() -> float:
	return roundf(lerpf(ROD_TIP.y + HeroLogic.REELED_IN, magnet_y - position.y, logic.line_progress) - logic.lift)


func _draw_line() -> void:
	var bottom := _magnet_top()
	draw_rect(Rect2(ROD_TIP, Vector2(1, bottom - ROD_TIP.y)), LINE_COLOR)
	# 大一點的磁鐵也以同一個中心點擺放
	var center := Vector2(ROD_TIP.x, bottom + MAGNET_SIZE.y / 2.0)
	draw_texture(magnet_texture, (center - magnet_texture.get_size() / 2.0).floor())


func _draw_snore(from: Vector2) -> void:
	for i in 2:
		var age := fposmod(logic.rest_time / SNORE_SECONDS / 2.0 + i * 0.5, 1.0)
		_draw_z((from + Vector2(age * 8.0 + sin(age * TAU) * 1.5, age * -16.0)).round(), 3 + int(age * 3.0),
				minf(1.0, (1.0 - age) * 3.0))


func _draw_z(at: Vector2, width: int, alpha: float) -> void:
	var dots: Array[Vector2] = []
	for i in width:
		dots.append(at + Vector2(i, 0))
		dots.append(at + Vector2(width - 1 - i, i))
		dots.append(at + Vector2(i, width - 1))
	for dot in dots:
		draw_rect(Rect2(dot - Vector2.ONE, Vector2(3, 3)), Color(BAR_FRAME, alpha))
	for dot in dots:
		draw_rect(Rect2(dot, Vector2.ONE), Color(LINE_COLOR, alpha))


func _draw_steam() -> void:
	for i in 2:
		var age := fposmod(logic.rest_time / 2.0 + i * 0.5, 1.0)
		var at := STEAM_FROM + Vector2(i * 2 + sin(age * TAU) * 0.8, age * -6.0)
		draw_rect(Rect2(at.round(), Vector2(1, 2)), Color(1, 1, 1, 0.8 * (1.0 - age)))


func _draw_focus_bar() -> void:
	var inside := BAR.grow(-2)
	draw_rect(BAR, BAR_FRAME)
	draw_rect(inside, BAR_EMPTY)
	inside.size.x = ceilf(inside.size.x * logic.focus_ratio())
	draw_rect(inside, BAR_FILL_AUTO if logic.is_auto else BAR_FILL)
