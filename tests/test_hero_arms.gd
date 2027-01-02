extends TestCase


## 轉一整圈，手臂長度都不能變
func test_arms_keep_same_length() -> void:
	var hands: Array[Vector2] = []
	for i in 24:
		hands.append(HeroBody.REEL_CENTER + Vector2.from_angle(TAU * i / 24.0) * HeroBody.HAND_CIRCLE)
	for hand in hands:
		_check_arm(HeroBody.FAR_SHOULDER, hand + HeroBody.WRIST)
	_check_arm(HeroBody.NEAR_SHOULDER, HeroBody.GRIP_PART.get_center() + HeroBody.GRIP_SHIFT + HeroBody.WRIST)


## 手臂從肩膀連到手腕，中間不能斷開
func test_arm_curve_has_no_gap() -> void:
	for i in 24:
		var wrist := (HeroBody.REEL_CENTER + Vector2.from_angle(TAU * i / 24.0) * HeroBody.HAND_CIRCLE).round() + HeroBody.WRIST
		_check_curve(HeroBody.FAR_SHOULDER, wrist)
	_check_curve(HeroBody.NEAR_SHOULDER, HeroBody.GRIP_PART.get_center() + HeroBody.GRIP_SHIFT + HeroBody.WRIST)
	_check_curve(HeroBody.RAISED_SHOULDER, HeroBody.RAISED_HAND + HeroBody.WRIST + Vector2(0, 2))


func _check_curve(shoulder: Vector2, wrist: Vector2) -> void:
	var points := HeroBody.arm_points(shoulder, wrist)
	check(points[0] == Vector2i(shoulder.round()), "手臂從肩膀開始")
	check(points.back() == Vector2i(wrist.round()), "手臂接到手腕")
	for i in points.size() - 1:
		var step := (points[i + 1] - points[i]).abs()
		check(maxi(step.x, step.y) == 1, "手臂中間沒有斷開")


func _check_arm(shoulder: Vector2, wrist: Vector2) -> void:
	var elbow := HeroBody.elbow_position(shoulder, wrist)
	check(absf(shoulder.distance_to(elbow) - HeroBody.ARM_BONE) < 0.1, "上臂長度固定")
	check(absf(elbow.distance_to(wrist) - HeroBody.ARM_BONE) < 0.1, "前臂長度固定")
	check(elbow.y > (shoulder.y + wrist.y) / 2.0, "手肘往下彎")


## 伸完懶腰手放下來：先往外張開再往下，一路順順的，最後收到身旁
func test_hands_come_down_in_outward_arc() -> void:
	var start := HeroBody.lowering_arm(0.0)
	check(start[1].distance_to(HeroBody.STRETCH_HAND_HIGH) < 1.5, "從舉高的地方開始")
	var widest := 0.0
	var last := start[1]
	for i in range(1, 85):
		var arm := HeroBody.lowering_arm(i / 84.0)
		check(arm[1].y >= last.y - 0.2, "只會往下")
		check(arm[1].distance_to(last) < 1.2, "每一格只移動一點點，實際 %.2f" % arm[1].distance_to(last))
		widest = maxf(widest, arm[1].x)
		last = arm[1]
	check(widest > HeroBody.STRETCH_HAND_HIGH.x + 5.0, "中間往外張開")
	check(last.x < HeroBody.STRETCH_HAND_HIGH.x - 3.0 and last.y > 36.0, "最後垂在身旁")
