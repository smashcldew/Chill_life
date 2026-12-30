class_name Hero
extends Node2D
## 人物的畫面：散步動畫、釣竿、釣線、磁鐵、集中力倒數條。規則在 HeroLogic。

const SIZE := Vector2(32, 48)
const STEP_SECONDS := 0.18
const ROD_TIP := HeroLogic.ROD_TIP
const MAGNET_SIZE := HeroLogic.MAGNET_SIZE
## 釣竿的尾端，從握竿的手下面露出一小截
const ROD_END := Vector2(26, 42)
## 捲線器，線每收這麼長就轉一圈
const REEL_CENTER := Vector2(37, 27)
const REEL_RADIUS := 5.0
const LINE_PER_TURN := 54.0
## 收釣到的垃圾時收得慢，每收這麼長就轉一圈
const HAUL_PER_TURN := 18.0
## 釣魚圖裡握著釣竿的手，全程不動。每套衣服的手都在同一個位置
const GRIP_PART := Rect2(24, 30, 8, 9)
## 轉捲線器和拿垃圾的是另一隻手，用同一個手的圖
const HAND_PART := Rect2(26, 29, 6, 10)
const HAND_CIRCLE := 2.5
## 側面圖裡，垂著的手臂旁邊的衣服。捲線時用它蓋掉手臂，見 HeroArt。
## 前後顏色不同的衣服（例如青蛙裝的肚子）在 skins.json 用 back_x 指定改取背後的顏色
const SIDE_CLOTH := Rect2i(18, 29, 3, 10)
const BACK_CLOTH_WIDTH := 2
## 側身時握竿的手往前伸一點，剛好包住釣竿
const GRIP_SHIFT := Vector2(2, 1)
## 兩隻手臂一樣長：上臂和前臂都固定這個長度，動作時只改變手肘的角度
const ARM_BONE := 7.0
## 袖子各層的筆刷：每一列左右各縮幾格。去掉四個角，袖子才會圓
const ARM_BRUSH: Dictionary = {6: [1, 0, 0, 0, 0, 1], 4: [1, 0, 0, 1], 3: [0, 0, 0], 1: [0]}
const ARM_CURVE_STEPS := 32
## 曲線把手肘往外拉多少，補回曲線切過彎角少掉的長度
const ELBOW_PULL := 0.35
## 手腕在手的中心的哪個位置
const WRIST := Vector2(-4, -1)
## 握竿的手臂在靠近我們這一側，不會動；轉捲線器的手臂在身體另一側
const NEAR_SHOULDER := Vector2(14, 30)
const FAR_SHOULDER := Vector2(22, 29)
## 把垃圾拉出水面時：人物跳一下，握竿的手舉高，釣竿跟著舉起來
const HOP_SECONDS := 0.3
const HOP_HEIGHT := 10.0
const RAISED_SHOULDER := Vector2(22, 31)
const RAISED_HAND := Vector2(34, 23)
const RAISED_ROD_END := Vector2(31, 31)
const RAISED_ROD_TIP := Vector2(47, -14)
const RAISED_REEL := Vector2(41, 15)
## 正面圖裡，身體右邊的手臂從這裡開始
const FRONT_ARM := Rect2(24, 29, 8, 11)
## 每套衣服有這幾張圖。側面圖畫的是面向右，往左走時翻轉
const POSES: Array[String] = ["idle", "fish", "side_1", "side_2"]
## 條紋袖子，每一條的寬度
const BAND_PIXELS := 2

const ROD_DARK := Color8(98, 58, 44)
const ROD_LIGHT := Color8(150, 100, 70)
const REEL_LIGHT := Color8(196, 200, 214)
const REEL_DARK := Color8(112, 116, 140)
const LINE_COLOR := Color8(252, 242, 214)
const BAR_FRAME := Color8(42, 27, 45)
const BAR_EMPTY := Color8(31, 63, 95)
const BAR_FILL := Color8(248, 206, 80)

var logic: HeroLogic
var magnet_y := 0.0
var magnet_texture: Texture2D
## 水面倒影裡不畫倒數條
var show_focus_bar := true

## 正在穿的衣服和長相，沒變就不用重新換圖
var _worn := ""
var _idle: Texture2D
var _side: Array[Texture2D] = []
var _fish: Texture2D
## 側身捲線：沒有垂著的手臂，手臂另外畫
var _crank: Texture2D
## 舉竿時張著嘴
var _shout: Texture2D
var _walk_time := 0.0
var _sleeve_color := Color.WHITE
## 條紋的另一個顏色。沒有條紋時和袖子同色
var _band_color := Color.WHITE


## 換上正在穿的衣服和長相，所有姿勢一起換。
func wear(wardrobe: Wardrobe, looks: Looks) -> void:
	var outfit := wardrobe.using("hero")
	var worn := "%s %s" % [outfit, looks.key()]
	if worn == _worn:
		return
	_worn = worn
	_idle = HeroArt.picture(outfit, "idle", looks)
	_fish = HeroArt.picture(outfit, "fish", looks)
	_side = [HeroArt.picture(outfit, "side_2", looks), HeroArt.picture(outfit, "side_1", looks)]
	var item := wardrobe.find_item("hero", outfit)
	_sleeve_color = Color.html(item["sleeve"])
	_band_color = Color.html(item.get("sleeve_band", item["sleeve"]))
	var cloth := SIDE_CLOTH
	if item.has("back_x"):
		cloth = Rect2i(item["back_x"], SIDE_CLOTH.position.y, BACK_CLOTH_WIDTH, SIDE_CLOTH.size.y)
	_shout = HeroArt.picture(outfit, "fish", looks, Rect2i(), "open")
	_crank = HeroArt.picture(outfit, "side_1", looks, cloth)


func update_view(delta: float) -> void:
	_walk_time = _walk_time + delta if logic.is_moving else 0.0
	position = Vector2(roundf(logic.x), roundf(logic.top()))
	queue_redraw()


## 點擊範圍比圖片大 4 像素，比較好點。
func contains_point(point: Vector2) -> bool:
	return Rect2(position, SIZE).grow(4).has_point(point)


func _draw() -> void:
	var has_line := logic.line_progress > 0.0 or logic.state == HeroLogic.State.FISHING
	var texture := _idle
	if logic.is_moving:
		texture = _side[int(_walk_time / STEP_SECONDS) % 2]
	if logic.toss_time > 0.0:
		_draw_toss()
	elif has_line:
		_draw_fishing()
	else:
		# 寬度為負值時 Godot 會水平翻轉圖片
		draw_texture_rect(texture, Rect2(Vector2.ZERO, Vector2(SIZE.x * logic.facing, SIZE.y)), false)
	# 垃圾在頭上時先不畫，才不會疊在一起
	if show_focus_bar and logic.state == HeroLogic.State.FISHING and logic.toss_time <= 0.0:
		_draw_focus_bar()


func _draw_fishing() -> void:
	var bottom := roundf(lerpf(ROD_TIP.y + HeroLogic.REELED_IN, magnet_y - position.y, logic.line_progress) - logic.lift)
	# 角度跟著線的長度走，所以線在收就會轉，線停就停，放線時反過來轉
	var turn := Vector2.from_angle(PI - (magnet_y - position.y - bottom) / (HAUL_PER_TURN if logic.is_hauling else LINE_PER_TURN) * TAU)
	# 收線的時候側身面向釣竿，用另一隻手轉捲線器
	var is_cranking := logic.is_hauling or logic.state != HeroLogic.State.FISHING
	var hand := (REEL_CENTER + turn * HAND_CIRCLE).round()
	if is_cranking:
		_draw_arm(FAR_SHOULDER, hand + WRIST, 0.06, BAR_FRAME)
		_draw_part(_crank, Rect2(Vector2.ZERO, SIZE))
	else:
		_draw_part(_fish, Rect2(Vector2.ZERO, SIZE))
	_draw_rod(ROD_END, ROD_TIP)
	_draw_reel(REEL_CENTER, turn)
	if is_cranking:
		_draw_part(_fish, HAND_PART, Rect2(hand - HAND_PART.size / 2.0, HAND_PART.size))
		_draw_arm(NEAR_SHOULDER, GRIP_PART.get_center() + GRIP_SHIFT + WRIST, 0.0, _sleeve_outline())
		_draw_part(_fish, GRIP_PART, Rect2(GRIP_PART.position + GRIP_SHIFT, GRIP_PART.size))
	else:
		# 手畫在釣竿前面，看起來才是握著
		# 連旁邊的袖子一起移，中間才不會留一條縫
		var part := GRIP_PART.grow_side(SIDE_LEFT, GRIP_SHIFT.x)
		_draw_part(_fish, part, Rect2(part.position + Vector2(GRIP_SHIFT.x, 0), part.size))
	draw_rect(Rect2(ROD_TIP, Vector2(1, bottom - ROD_TIP.y)), LINE_COLOR)
	# 大一點的磁鐵也以同一個中心點擺放
	var center := Vector2(ROD_TIP.x, bottom + MAGNET_SIZE.y / 2.0)
	draw_texture(magnet_texture, (center - magnet_texture.get_size() / 2.0).floor())


## 用力一拉：張嘴跳起來，釣竿舉高。這時線和磁鐵都收在竿尖，不畫出來。
func _draw_toss() -> void:
	var hop := sin(minf(logic.toss_time / HOP_SECONDS, 1.0) * PI) * HOP_HEIGHT
	draw_set_transform(Vector2(0, -roundf(hop)))
	_draw_part(_shout, Rect2(0, 0, SIZE.x, FRONT_ARM.position.y))
	_draw_part(_shout, Rect2(0, FRONT_ARM.position.y, FRONT_ARM.position.x, FRONT_ARM.size.y))
	_draw_part(_shout, Rect2(0, FRONT_ARM.end.y, SIZE.x, SIZE.y - FRONT_ARM.end.y))
	draw_rect(Rect2(FRONT_ARM.position + Vector2(0, 1), Vector2(1, FRONT_ARM.size.y - 1)), BAR_FRAME)
	_draw_rod(RAISED_ROD_END, RAISED_ROD_TIP)
	_draw_reel(RAISED_REEL, Vector2.LEFT)
	_draw_arm(RAISED_SHOULDER, RAISED_HAND + WRIST + Vector2(0, 2), 0.0, _sleeve_outline())
	_draw_part(_fish, HAND_PART, Rect2(RAISED_HAND - HAND_PART.size / 2.0, HAND_PART.size))


func _draw_rod(end: Vector2, tip: Vector2) -> void:
	_draw_pixel_line(Vector2i(end), Vector2i(tip), ROD_DARK, 2)
	_draw_pixel_line(Vector2i(end) - Vector2i.ONE, Vector2i(tip) - Vector2i.ONE, ROD_LIGHT, 1)


## 把圖的一部分畫到 to；沒給 to 就畫在原來的位置。
func _draw_part(texture: Texture2D, part: Rect2, to := Rect2()) -> void:
	draw_texture_rect_region(texture, to if to.has_area() else part, part)


## 手臂疊在衣服上時，邊線用深一點的衣服色，不用黑色。
func _sleeve_outline() -> Color:
	return _sleeve_color.darkened(0.36)


## 手肘的位置：上臂和前臂一樣長，手肘往下彎。
static func elbow_position(shoulder: Vector2, wrist: Vector2) -> Vector2:
	var half := (wrist - shoulder) / 2.0
	var bend := sqrt(maxf(0.0, ARM_BONE * ARM_BONE - half.length_squared()))
	return shoulder + half + half.normalized().orthogonal() * -bend


## 肩膀到手腕經過的像素點，手肘用曲線帶過，才不會有稜角。
static func arm_points(shoulder: Vector2, wrist: Vector2) -> Array[Vector2i]:
	var elbow := elbow_position(shoulder, wrist)
	var control := elbow + (elbow - (shoulder + wrist) / 2.0) * ELBOW_PULL
	var points: Array[Vector2i] = []
	for i in ARM_CURVE_STEPS + 1:
		var t := float(i) / ARM_CURVE_STEPS
		var point := Vector2i(shoulder.lerp(control, t).lerp(control.lerp(wrist, t), t).round())
		if points.is_empty() or points.back() != point:
			points.append(point)
	return points


## 畫一條袖子，shade 越大顏色越暗。顏色和圖上的衣服一致。
func _draw_arm(shoulder: Vector2, wrist: Vector2, shade: float, outline: Color) -> void:
	var points := arm_points(shoulder, wrist)
	# 先畫完整條手臂的外框再上色，手肘的地方才不會有一條線
	var base := _sleeve_color.darkened(shade)
	var band := _band_color.darkened(shade)
	_draw_arm_layer(points, Vector2i(0, -2), outline, outline, 6)
	_draw_arm_layer(points, Vector2i(1, -1), base.darkened(0.12), band.darkened(0.12), 4)
	_draw_arm_layer(points, Vector2i(1, -1), base, band, 3)
	_draw_arm_layer(points, Vector2i(1, -1), base.lightened(0.18), band.lightened(0.18), 1)


func _draw_arm_layer(points: Array[Vector2i], offset: Vector2i, color: Color, band: Color, width: int) -> void:
	for step in points.size():
		var is_band := step / BAND_PIXELS % 2 == 1
		for row in width:
			var cut: int = ARM_BRUSH[width][row]
			var corner := points[step] + offset + Vector2i(cut, row)
			draw_rect(Rect2(corner, Vector2(width - cut * 2, 1)), band if is_band else color)


func _draw_reel(center: Vector2, turn: Vector2) -> void:
	_draw_ball(center, REEL_RADIUS, BAR_FRAME)
	_draw_ball(center, REEL_RADIUS - 1.0, REEL_DARK)
	_draw_ball(center, REEL_RADIUS - 3.0, REEL_LIGHT)
	# 盤面上的亮點跟著轉
	draw_rect(Rect2((center - turn * 3.0).round(), Vector2.ONE), REEL_LIGHT)


func _draw_ball(center: Vector2, radius: float, color: Color) -> void:
	for y in range(-int(radius), int(radius) + 1):
		var half := roundf(sqrt(radius * radius - y * y) - 0.2)
		draw_rect(Rect2(center + Vector2(-half, y), Vector2(half * 2 + 1, 1)), color)


func _draw_focus_bar() -> void:
	draw_rect(Rect2(-4, -14, 40, 10), BAR_FRAME)
	draw_rect(Rect2(-2, -12, 36, 6), BAR_EMPTY)
	draw_rect(Rect2(-2, -12, ceilf(36.0 * logic.focus_ratio()), 6), BAR_FILL)


func _draw_pixel_line(from: Vector2i, to: Vector2i, color: Color, width: int) -> void:
	for point in Geometry2D.bresenham_line(from, to):
		draw_rect(Rect2(point, Vector2(width, width)), color)
