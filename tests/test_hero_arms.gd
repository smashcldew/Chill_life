extends TestCase


## 轉一整圈，手臂長度都不能變
func test_arms_keep_same_length() -> void:
	var hands: Array[Vector2] = []
	for i in 24:
		hands.append(Hero.REEL_CENTER + Vector2.from_angle(TAU * i / 24.0) * Hero.HAND_CIRCLE)
	for hand in hands:
		_check_arm(Hero.FAR_SHOULDER, hand + Hero.WRIST)
	_check_arm(Hero.NEAR_SHOULDER, Hero.GRIP_PART.get_center() + Hero.GRIP_SHIFT + Hero.WRIST)


func _check_arm(shoulder: Vector2, wrist: Vector2) -> void:
	var elbow := Hero.elbow_position(shoulder, wrist)
	check(absf(shoulder.distance_to(elbow) - Hero.ARM_BONE) < 0.1, "上臂長度固定")
	check(absf(elbow.distance_to(wrist) - Hero.ARM_BONE) < 0.1, "前臂長度固定")
	check(elbow.y > (shoulder.y + wrist.y) / 2.0, "手肘往下彎")
