extends TestCase


## 轉一整圈，手臂長度都不能變
func test_arms_keep_same_length() -> void:
	var hands: Array[Vector2] = []
	for i in 24:
		hands.append(Hero.REEL_CENTER + Vector2.from_angle(TAU * i / 24.0) * Hero.HAND_CIRCLE)
	for hand in hands:
		_check_arm(Hero.FAR_SHOULDER, hand + Hero.WRIST)
	_check_arm(Hero.NEAR_SHOULDER, Hero.GRIP_PART.get_center() + Hero.GRIP_SHIFT + Hero.WRIST)


## 手臂從肩膀連到手腕，中間不能斷開
func test_arm_curve_has_no_gap() -> void:
	for i in 24:
		var wrist := (Hero.REEL_CENTER + Vector2.from_angle(TAU * i / 24.0) * Hero.HAND_CIRCLE).round() + Hero.WRIST
		_check_curve(Hero.FAR_SHOULDER, wrist)
	_check_curve(Hero.NEAR_SHOULDER, Hero.GRIP_PART.get_center() + Hero.GRIP_SHIFT + Hero.WRIST)
	_check_curve(Hero.RAISED_SHOULDER, Hero.RAISED_HAND + Hero.WRIST + Vector2(0, 2))


func _check_curve(shoulder: Vector2, wrist: Vector2) -> void:
	var points := Hero.arm_points(shoulder, wrist)
	check(points[0] == Vector2i(shoulder.round()), "手臂從肩膀開始")
	check(points.back() == Vector2i(wrist.round()), "手臂接到手腕")
	for i in points.size() - 1:
		var step := (points[i + 1] - points[i]).abs()
		check(maxi(step.x, step.y) == 1, "手臂中間沒有斷開")


func _check_arm(shoulder: Vector2, wrist: Vector2) -> void:
	var elbow := Hero.elbow_position(shoulder, wrist)
	check(absf(shoulder.distance_to(elbow) - Hero.ARM_BONE) < 0.1, "上臂長度固定")
	check(absf(elbow.distance_to(wrist) - Hero.ARM_BONE) < 0.1, "前臂長度固定")
	check(elbow.y > (shoulder.y + wrist.y) / 2.0, "手肘往下彎")
