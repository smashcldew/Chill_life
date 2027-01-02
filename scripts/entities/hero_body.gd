class_name HeroBody
extends Node2D
## 原尺寸的人物和釣竿，畫在 Hero 的小畫布上，再由 Hero 縮成小人。
## 這裡的座標都是原尺寸（32x48），人物左上角是 (0, 0)。一律面向右。

const SIZE := Vector2(32, 48)
const STEP_SECONDS := 0.18
const ROD_TIP := Vector2(52, -8)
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
const BAR_FRAME := Color8(42, 27, 45)
## 人物自己去釣時，倒數條是另一個顏色

## 休息動作用正面圖分成幾塊來畫：頭、身體、腿、鞋子
const HEAD_ROWS := 29
const SHOE_TOP := 43
const GROUND_SIT_DOWN := 5
## 坐在地上時腳往前伸：大腿和鞋底，左腳的位置和大小，單位是小人的格子，右腳對稱。MIDDLE 是身體正中間那一格
const SIT_LEG := Rect2(3, 25, 6, 4)
const SIT_SOLE := Rect2(1, 25, 5, 5)
const MIDDLE_CELL := 9.0
## 鞋底是鞋子的顏色混進這個淺棕色，外框是鞋底的顏色加深
const SOLE_LIGHT := Color8(222, 178, 132)
const SOLE_FRAME_DARK := 0.55
## 打瞌睡點頭時頭往下幾格，剛好是小人的 1 格
const NOD := 2.0
const NOD_SECONDS := 4.0
## 每隔幾秒伸一次懶腰、每次多久、舉手要多久
const STRETCH_EVERY := 7.0
const STRETCH_SECONDS := 4.0
const STRETCH_RAISE := 0.6
const STRETCH_HAND_LOW := Vector2(30, 33)
const STRETCH_HAND_HIGH := Vector2(33, 18)
## 放下時手往外畫半圓，花這麼久。角度以肩膀為中心，0 是往旁邊伸直，負的是往上
const STRETCH_LOWER := 1.4
const LOWER_FROM := -60.0
const LOWER_TO := 84.0
## 往旁邊張開時和垂在身旁時，肩膀到手腕多遠；過了這個角度才開始收短。手臂一路都是直的
const LOWER_OPEN := 13.9
const LOWER_DOWN := 6.0
const LOWER_SHORTEN_FROM := 20.0
## 垂下來時肩膀的位置，手臂才會剛好貼在身旁，和站著的圖接得起來
const LOWER_SHOULDER := Vector2(23, 30)
## 手腕到手的中心多遠；垂下來時手要往旁邊移一點，才會在袖子正下方
const WRIST_TO_HAND := 3.5
const HAND_UNDER_SLEEVE := Vector2(3.5, 0)
## 每隔幾秒喝一口、每次多久；杯子平常和喝的時候的位置（左上角）
const SIP_EVERY := 6.0
const SIP_SECONDS := 1.8
## 杯子照小人的格子畫，外框才會剛好 1 格、不會縮到不見。位置和大小的單位是小人的格子，連外框
const MUG_LOW := Vector2(6, 19)
const MUG_HIGH := Vector2(6, 13)
const MUG_SIZE := Vector2(6, 5)
## 小人的一格是這裡的幾個像素，和格線從哪裡開始（由 Hero 的縮小位置算出來）
const CELL := 5.0 / 3.0
const CELL_FROM := Vector2(1.0 / 6.0, -1.0 / 3.0)
const MUG_SHOULDER := Vector2(23, 31)
const SIP_SHOULDER := Vector2(23, 35)
const MUG_LIGHT := Color8(252, 239, 199)
## 杯子的外框用深棕色，不用接近黑色的框，才不會太重
const MUG_FRAME := Color8(128, 78, 70)
const MUG_BAND := Color8(232, 90, 122)

## 躺在躺椅上時：頭朝屋子，臉朝上。頭和身體的左上角
const LYING_AT := Vector2(-26, -12)
## 手臂放鬆放在身側，手搭在大腿上
const LYING_SHOULDER := Vector2(13, 20)
const LYING_HAND := Vector2(26, 27)
## 腿的大腿根、膝蓋、腳踝。純側面看，兩條腿在同一個位置，遠的被近的擋住。位置以 LEGS_AT 為左上角
const LEGS_AT := Vector2(10, 14)
const LEGS_SIZE := Vector2i(50, 34)
const LEG: Array[Vector2] = [Vector2(8, 13), Vector2(25, 13), Vector2(33, 21)]
## 晃腳時腳尖往身體勾起來的角度
const FOOT_TILT := -0.4
const WIGGLE_EVERY := 5.0
const WIGGLE_SECONDS := 1.2

var logic: HeroLogic
## 磁鐵比竿尖低幾格，捲線器跟著這個距離轉
var line_length := 0.0

## 正在穿的衣服和長相，沒變就不用重新換圖
var _worn := ""
var _idle: Texture2D
var _side: Array[Texture2D] = []
var _fish: Texture2D
## 側身捲線：沒有垂著的手臂，手臂另外畫
var _crank: Texture2D
## 舉竿時張著嘴
var _shout: Texture2D
## 休息時：閉著眼睛、閉著眼睛打呵欠
var _doze: Texture2D
var _yawn: Texture2D
## 躺在躺椅上的腿，腳平常的樣子和勾起來的樣子
var _legs: Array[Texture2D] = []
var _lying: Texture2D
var _walk_time := 0.0
var _sleeve_color := Color.WHITE
## 條紋的另一個顏色。沒有條紋時和袖子同色
var _band_color := Color.WHITE
## 褲子和鞋底的顏色，坐在地上時用
var _pants_color := Color.WHITE
var _sole_color := Color.WHITE


## 換上正在穿的衣服和長相，所有姿勢一起換。
func wear(wardrobe: Wardrobe, looks: Looks) -> void:
	var outfit := wardrobe.using("hero")
	var worn := "%s %s" % [outfit, looks.key()]
	if worn == _worn:
		return
	_worn = worn
	_idle = HeroArt.small_picture(outfit, "idle", looks)
	_fish = HeroArt.small_picture(outfit, "fish", looks)
	_side = [HeroArt.picture(outfit, "side_2", looks), HeroArt.picture(outfit, "side_1", looks)]
	var item := wardrobe.find_item("hero", outfit)
	_sleeve_color = Color.html(item["sleeve"])
	_band_color = Color.html(item.get("sleeve_band", item["sleeve"]))
	var cloth := SIDE_CLOTH
	if item.has("back_x"):
		cloth = Rect2i(item["back_x"], SIDE_CLOTH.position.y, BACK_CLOTH_WIDTH, SIDE_CLOTH.size.y)
	_shout = HeroArt.small_picture(outfit, "fish", looks, Rect2i(), "open")
	_crank = HeroArt.small_picture(outfit, "side_1", looks, cloth)
	_doze = HeroArt.small_picture(outfit, "idle", looks, Rect2i(), "", "smile")
	_yawn = HeroArt.small_picture(outfit, "idle", looks, Rect2i(), "open", "smile")
	_lying = HeroArt.small_lying(outfit, looks, cloth)
	_pants_color = HeroArt.main_color(_idle, HeroArt.PANTS_ROWS)
	_sole_color = HeroArt.main_color(_idle, HeroArt.SHOE_ROWS).lerp(SOLE_LIGHT, 0.7)
	_legs = []
	for tilt: float in [0.0, FOOT_TILT]:
		_legs.append(HeroArt.leg_picture(LEG, LEGS_SIZE,
				_pants_color, HeroArt.main_color(_idle, HeroArt.SHOE_ROWS), tilt))


func update_view(delta: float) -> void:
	_walk_time = _walk_time + delta if logic.is_moving else 0.0
	queue_redraw()


func _draw() -> void:
	var has_line := logic.line_progress > 0.0 or logic.state == HeroLogic.State.FISHING
	var texture := _idle
	if logic.is_moving:
		texture = _side[int(_walk_time / STEP_SECONDS) % 2]
	if logic.toss_time > 0.0:
		_draw_toss()
	elif has_line:
		_draw_fishing()
	elif logic.is_resting and logic.rest_kind != HeroLogic.REST_HOUSE:
		_draw_rest()
	else:
		draw_texture(texture, Vector2.ZERO)


func _draw_rest() -> void:
	match logic.rest_kind:
		HeroLogic.REST_DOZE:
			_draw_dozing()
		"stretch":
			_draw_stretching()
		HeroLogic.REST_LOUNGE:
			_draw_lounging()
		"drink":
			_draw_drinking()


## 醒著躺在躺椅上，隔一陣子腳尖勾兩下。
func _draw_lounging() -> void:
	var step := int(fmod(logic.rest_time, WIGGLE_EVERY) / WIGGLE_SECONDS * 4.0)
	_draw_lying(step == 0 or step == 2)


## 躺在躺椅上。純側面只看得到近的那條腿。
func _draw_lying(is_foot_up := false) -> void:
	draw_texture(_legs[1 if is_foot_up else 0], LEGS_AT)
	draw_texture(_lying, LYING_AT)
	_draw_arm(LYING_SHOULDER, LYING_HAND + WRIST, 0.0, _sleeve_outline())
	_draw_part(_fish, HAND_PART, Rect2(LYING_HAND - HAND_PART.size / 2.0, HAND_PART.size))


## 坐在地上：身體往下移，兩腳往前伸，看得到鞋底。nod 是頭另外往下幾個像素。
func _draw_ground_sitting(texture: Texture2D, nod := 0.0, without_arm := false) -> void:
	var down := Vector2(0, GROUND_SIT_DOWN)
	var body := Rect2(0, HEAD_ROWS, SIZE.x, SHOE_TOP - HEAD_ROWS)
	if without_arm:
		body.size.x = FRONT_ARM.position.x
	_draw_part(texture, body, Rect2(body.position + down, body.size))
	if without_arm:
		draw_rect(Rect2(FRONT_ARM.position + down + Vector2(0, 1), Vector2(1, FRONT_ARM.size.y - 1)), BAR_FRAME)
	_draw_sitting_legs()
	_draw_part(texture, Rect2(0, 0, SIZE.x, HEAD_ROWS), Rect2(0, down.y + nod, SIZE.x, HEAD_ROWS))


func _draw_sitting_legs() -> void:
	for is_right: bool in [false, true]:
		var leg := _mirror_cells(SIT_LEG) if is_right else SIT_LEG
		var sole := _mirror_cells(SIT_SOLE) if is_right else SIT_SOLE
		_draw_cells(leg, _pants_color.darkened(0.45))
		_draw_cells(leg.grow_individual(-1, 0, -1, 0), _pants_color)
		# 鞋底：四個角不畫，看起來才圓；中間深一點的是鞋跟和鞋頭中間的凹處
		_draw_cells(sole.grow_individual(-1, 0, -1, 0), _sole_color.darkened(SOLE_FRAME_DARK))
		_draw_cells(sole.grow_individual(0, -1, 0, -1), _sole_color.darkened(SOLE_FRAME_DARK))
		_draw_cells(sole.grow(-1), _sole_color)
		_draw_cells(Rect2(sole.position + Vector2(1, 3), Vector2(3, 1)), _sole_color.darkened(0.18))


## 左腳的格子換成右腳的。
func _mirror_cells(cells: Rect2) -> Rect2:
	return Rect2(MIDDLE_CELL * 2.0 + 1.0 - cells.end.x, cells.position.y, cells.size.x, cells.size.y)


## 打瞌睡：頭慢慢點。
func _draw_dozing() -> void:
	var nod := NOD if fmod(logic.rest_time, NOD_SECONDS) > NOD_SECONDS / 2.0 else 0.0
	if logic.is_lying():
		_draw_lying()
	else:
		_draw_ground_sitting(_doze, nod)


## 伸完懶腰，手從頭上往外畫半圓放到身旁（2027-01-02 使用者決定）。回傳手腕、手的中心、肩膀。
static func lowering_arm(lowered: float) -> Array[Vector2]:
	var degrees := lerpf(LOWER_FROM, LOWER_TO, smoothstep(0.0, 1.0, lowered))
	var toward := Vector2.from_angle(deg_to_rad(degrees))
	var down := clampf(inverse_lerp(LOWER_SHORTEN_FROM, LOWER_TO, degrees), 0.0, 1.0)
	var shoulder := RAISED_SHOULDER.lerp(LOWER_SHOULDER, down)
	var wrist := shoulder + toward * lerpf(LOWER_OPEN, LOWER_DOWN, down)
	# 一開始接著舉高的樣子，之後手都在手臂的延長線上
	var from_raised := STRETCH_HAND_HIGH - (STRETCH_HAND_HIGH + WRIST + Vector2(0, 2))
	return [wrist, wrist + from_raised.lerp(toward * WRIST_TO_HAND + HAND_UNDER_SLEEVE * down, minf(1.0, lowered * 3.0)), shoulder]


## 站著伸懶腰：雙手舉高，順便打個呵欠。
func _draw_stretching() -> void:
	var time := fmod(logic.rest_time, STRETCH_EVERY)
	var raised := clampf(time / STRETCH_RAISE, 0.0, 1.0)
	var lowered := clampf((time - STRETCH_SECONDS + STRETCH_LOWER) / STRETCH_LOWER, 0.0, 1.0)
	if raised <= 0.0 or lowered >= 1.0:
		_draw_part(_idle, Rect2(Vector2.ZERO, SIZE))
		return
	var texture := _yawn if raised >= 1.0 and lowered <= 0.0 else _doze
	var body := Rect2(SIZE.x - FRONT_ARM.position.x, FRONT_ARM.position.y, FRONT_ARM.position.x * 2 - SIZE.x, FRONT_ARM.size.y)
	_draw_part(texture, Rect2(0, 0, SIZE.x, FRONT_ARM.position.y))
	_draw_part(texture, body)
	_draw_part(texture, Rect2(0, FRONT_ARM.end.y, SIZE.x, SIZE.y - FRONT_ARM.end.y))
	var hand := STRETCH_HAND_LOW.lerp(STRETCH_HAND_HIGH, raised).round()
	var wrist := hand + WRIST + Vector2(0, 2)
	var shoulder := RAISED_SHOULDER
	var is_straight := false
	if lowered > 0.0:
		var arm := lowering_arm(lowered)
		wrist = arm[0].round()
		hand = arm[1].round()
		shoulder = arm[2].round()
		is_straight = true
	for mirrored: bool in [false, true]:
		if mirrored:
			draw_set_transform(Vector2(SIZE.x, 0), 0.0, Vector2(-1, 1))
		draw_rect(Rect2(FRONT_ARM.position + Vector2(-1, 1), Vector2(1, FRONT_ARM.size.y - 1)), BAR_FRAME)
		_draw_arm(shoulder, wrist, 0.0, _sleeve_outline(), is_straight)
		_draw_part(_fish, HAND_PART, Rect2(hand - HAND_PART.size / 2.0, HAND_PART.size))
	draw_set_transform(Vector2.ZERO)


## 0 = 捧著杯子，1 = 正在喝。
static func sip_ratio(rest_time: float) -> float:
	var time := fmod(rest_time, SIP_EVERY) - (SIP_EVERY - SIP_SECONDS)
	return clampf(minf(time, SIP_SECONDS - time) / 0.4, 0.0, 1.0)


## 坐在地上捧著熱飲，隔一陣子喝一口。
func _draw_drinking() -> void:
	var sip := sip_ratio(logic.rest_time)
	_draw_ground_sitting(_doze if sip >= 1.0 else _idle, 0.0, true)
	draw_set_transform(Vector2(0, GROUND_SIT_DOWN))
	var mug := MUG_LOW.lerp(MUG_HIGH, sip).round()
	_draw_cells(Rect2(mug, MUG_SIZE), MUG_FRAME)
	_draw_cells(Rect2(mug + Vector2.ONE, MUG_SIZE - Vector2(2, 2)), MUG_LIGHT)
	_draw_cells(Rect2(mug + Vector2(1, 2), Vector2(MUG_SIZE.x - 2, 1)), MUG_BAND)
	var hand := (CELL_FROM + mug * CELL + Vector2(MUG_SIZE.x * CELL + 2.0, 5)).round()
	if sip > 0.0:
		# 舉杯時手肘彎的地方會露出身體的邊線，先用袖子的顏色蓋掉
		draw_rect(Rect2(FRONT_ARM.position + Vector2(0, 1), Vector2(2, 6)), _sleeve_color)
	_draw_arm(MUG_SHOULDER.lerp(SIP_SHOULDER, sip).round(), hand + WRIST + Vector2(3, 1), 0.0, _sleeve_outline())
	_draw_part(_fish, HAND_PART, Rect2(hand - HAND_PART.size / 2.0, HAND_PART.size))
	draw_set_transform(Vector2.ZERO)


## 照小人的格子塗滿一塊。
func _draw_cells(cells: Rect2, color: Color) -> void:
	draw_rect(Rect2(CELL_FROM + cells.position * CELL, cells.size * CELL), color)


func _draw_fishing() -> void:
	# 角度跟著線的長度走，所以線在收就會轉，線停就停，放線時反過來轉
	var turn := Vector2.from_angle(PI + line_length / (HAUL_PER_TURN if logic.is_hauling else LINE_PER_TURN) * TAU)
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


## 用力一拉：張嘴，釣竿舉高。
func _draw_toss() -> void:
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


## 手肘的位置：上臂和前臂一樣長，手肘往下彎。is_straight 是手臂伸直，不彎手肘。
static func elbow_position(shoulder: Vector2, wrist: Vector2, is_straight := false) -> Vector2:
	var half := (wrist - shoulder) / 2.0
	if is_straight:
		return shoulder + half
	var bend := sqrt(maxf(0.0, ARM_BONE * ARM_BONE - half.length_squared()))
	return shoulder + half + half.normalized().orthogonal() * -bend


## 肩膀到手腕經過的像素點，手肘用曲線帶過，才不會有稜角。
static func arm_points(shoulder: Vector2, wrist: Vector2, is_straight := false) -> Array[Vector2i]:
	var elbow := elbow_position(shoulder, wrist, is_straight)
	var control := elbow + (elbow - (shoulder + wrist) / 2.0) * ELBOW_PULL
	var points: Array[Vector2i] = []
	for i in ARM_CURVE_STEPS + 1:
		var t := float(i) / ARM_CURVE_STEPS
		var point := Vector2i(shoulder.lerp(control, t).lerp(control.lerp(wrist, t), t).round())
		if points.is_empty() or points.back() != point:
			points.append(point)
	return points


## 畫一條袖子，shade 越大顏色越暗。顏色和圖上的衣服一致。
func _draw_arm(shoulder: Vector2, wrist: Vector2, shade: float, outline: Color, is_straight := false) -> void:
	var points := arm_points(shoulder, wrist, is_straight)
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


func _draw_pixel_line(from: Vector2i, to: Vector2i, color: Color, width: int) -> void:
	for point in Geometry2D.bresenham_line(from, to):
		draw_rect(Rect2(point, Vector2(width, width)), color)
