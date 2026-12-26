class_name LeafLayer
extends Node2D
## 不時從樹上飄下來的落葉：順著風左右搖晃，落在草地上或水面上，過一會兒慢慢消失。只是畫面效果。

enum State { FALLING, ON_GRASS, ON_WATER }

## 落葉多寡調這裡：每隔幾秒掉一次、一次掉幾片
const WAIT_MIN := 2.0
const WAIT_MAX := 5.0
const COUNT_MIN := 2
const COUNT_MAX := 3
## 夠高的樹才會掉葉子
const TREE_HEIGHT_MIN := 36.0
const FALL_MIN := 8.0
const FALL_MAX := 12.0
const SWING_PIXELS := 8.0
const SWING_SECONDS := 2.8
## 風最強時，每秒把葉子往右吹幾個像素
const WIND_PUSH := 9.0
const GRASS_Y := Vector2(112, 117)
const WATER_Y := Vector2(136, 160)
const WATER_CHANCE := 0.45
const FLOAT_SPEED := 3.0
## 落下後待幾秒，再花幾秒消失
const REST_SECONDS := 4.0
const FADE_SECONDS := 2.5
const COLORS: Array[Color] = [Color8(232, 140, 70), Color8(248, 196, 92), Color8(206, 104, 62), Color8(172, 178, 84)]
## 葉子搖晃時的三種樣子：往右下斜、平的、往左下斜。1 = 亮面，2 = 暗面
const SHAPES := [
	["11...", "1121.", ".1221", "..222", "....2"],
	["..11..", "111112", ".2222."],
	["...11", ".1211", "1221.", "222..", "2...."],
]

var leaves: Array[Dictionary] = []

var _trees: Array = []
var _until_next := randf_range(0.5, WAIT_MIN)


func _init() -> void:
	_trees = GameData.load_file("backdrop_lake.json")["trees"].filter(
			func(tree: Array) -> bool: return tree[3] >= TREE_HEIGHT_MIN and tree[4] > 0.0)


## wind_seconds 是背景的時間，葉子和樹才會被同一陣風吹。
func update_view(delta: float, wind_seconds: float) -> void:
	_until_next -= delta
	if _until_next <= 0.0:
		_until_next = randf_range(WAIT_MIN, WAIT_MAX)
		for i in randi_range(COUNT_MIN, COUNT_MAX):
			_add_leaf()
	if leaves.is_empty():
		return
	for leaf in leaves:
		_advance_leaf(leaf, delta, wind_seconds)
	leaves = leaves.filter(func(leaf: Dictionary) -> bool: return leaf["rest"] < REST_SECONDS + FADE_SECONDS)
	queue_redraw()


func _add_leaf() -> void:
	var tree: Array = _trees.pick_random()
	var land := WATER_Y if randf() < WATER_CHANCE else GRASS_Y
	leaves.append({
		"state": State.FALLING,
		"x": tree[4] + tree[2] * randf_range(0.3, 0.7),
		"y": tree[5] + tree[3] * randf_range(0.12, 0.45),
		"land_y": randf_range(land.x, land.y),
		"on_water": land == WATER_Y,
		"fall": randf_range(FALL_MIN, FALL_MAX),
		"age": 0.0,
		"rest": 0.0,
		"side": [-1.0, 1.0].pick_random(),
		"color": COLORS.pick_random(),
	})


func _advance_leaf(leaf: Dictionary, delta: float, wind_seconds: float) -> void:
	if leaf["state"] == State.FALLING:
		leaf["age"] += delta
		leaf["x"] += (Backdrop.wind_at(leaf["x"], wind_seconds) + 0.4) * WIND_PUSH * delta
		# 晃到兩邊時慢一點，中間快一點，像真的葉子
		leaf["y"] += leaf["fall"] * (0.6 + 0.8 * absf(cos(_swing(leaf)))) * delta
		if leaf["y"] >= leaf["land_y"]:
			leaf["y"] = leaf["land_y"]
			leaf["state"] = State.ON_WATER if leaf["on_water"] else State.ON_GRASS
		return
	leaf["rest"] += delta
	if leaf["state"] == State.ON_WATER:
		leaf["x"] += FLOAT_SPEED * delta


func _swing(leaf: Dictionary) -> float:
	return leaf["age"] * TAU / SWING_SECONDS


static func alpha_at(rest: float) -> float:
	return clampf(1.0 - (rest - REST_SECONDS) / FADE_SECONDS, 0.0, 1.0)


func _draw() -> void:
	for leaf in leaves:
		var lean: float = sin(_swing(leaf)) * leaf["side"]
		var at := Vector2(leaf["x"] + lean * SWING_PIXELS, leaf["y"]).round()
		var shape := 1
		if leaf["state"] == State.FALLING:
			shape = int(roundf(lean * 1.2)) + 1
		elif leaf["state"] == State.ON_WATER:
			at.y += roundf(sin(leaf["rest"] * 2.0) * 0.6)
		var color: Color = leaf["color"]
		var alpha := alpha_at(leaf["rest"])
		var rows: Array = SHAPES[shape]
		at -= Vector2(rows[0].length() / 2, rows.size() / 2)
		for row in rows.size():
			for column in rows[row].length():
				var part: String = rows[row][column]
				if part != ".":
					draw_rect(Rect2(at + Vector2(column, row), Vector2.ONE), Color(color.darkened(0.3) if part == "2" else color, alpha))
