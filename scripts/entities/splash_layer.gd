class_name SplashLayer
extends Node2D
## 垃圾被拉出水面時的水花：中間一道水柱，兩旁噴出水滴。

const SECONDS := 0.5
## 水花由幾根往上噴的水柱組成：離中心多遠、最高多高、底部多寬
const SPIKES: Array[Vector3] = [
	Vector3(-15, 13, 9), Vector3(15, 15, 9), Vector3(-8, 22, 10), Vector3(9, 26, 10), Vector3(0, 32, 12),
]
const DROPS := 12
const GRAVITY := 420.0
const FOAM := Color8(244, 252, 240)
const FOAM_SHADE := Color8(168, 222, 206)

var _splashes: Array[Dictionary] = []


func splash(at: Vector2) -> void:
	var drops: Array[Vector2] = []
	for i in DROPS:
		drops.append(Vector2(randf_range(-75.0, 75.0), randf_range(-140.0, -70.0)))
	_splashes.append({"at": at, "drops": drops, "age": 0.0})


func update_view(delta: float) -> void:
	if _splashes.is_empty():
		return
	for item in _splashes:
		item["age"] += delta
	_splashes = _splashes.filter(func(item: Dictionary) -> bool: return item["age"] < SECONDS)
	queue_redraw()


func _draw() -> void:
	for item in _splashes:
		var age: float = item["age"]
		var at: Vector2 = item["at"]
		# 很快噴到最高，再慢慢落下
		var height := minf(age / 0.06, 1.0) * (1.0 - pow(age / SECONDS, 2.0))
		for spike in SPIKES:
			_draw_spike(at, spike, height, 2.0, FOAM_SHADE)
		for spike in SPIKES:
			_draw_spike(at, spike, height, 0.0, FOAM)
		for speed: Vector2 in item["drops"]:
			var point := at + speed * age + Vector2(0, GRAVITY * age * age / 2.0)
			if point.y < at.y:
				draw_rect(Rect2(point.round(), Vector2(2, 2)), FOAM)


## 底部寬、頂端尖的水柱，越上面越往外斜。一排一排畫，邊緣才會是像素。
func _draw_spike(at: Vector2, spike: Vector3, height: float, border: float, color: Color) -> void:
	var tall := int(spike.y * height + border)
	for row in tall:
		var up := float(row) / tall
		var width := roundf((spike.z + border) * (1.0 - up * up))
		var x := at.x + spike.x * (1.0 + up * 0.5)
		draw_rect(Rect2(roundf(x - width / 2.0), at.y - row - 1, width, 1), color)
