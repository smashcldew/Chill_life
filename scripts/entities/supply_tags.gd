class_name SupplyTags
extends Node2D
## 餵食器和撈網上方的剩餘量條，樣式和釣魚時的倒數條一樣。用完時變成按鈕，點了就花金幣補滿（2027-01-02 使用者決定）。
## 點擊由 main.gd 處理，和點魚、點房屋一樣是放開滑鼠才生效，按住拖曳不會觸發。

const IDS: Array[String] = ["feeder", "net"]
const BAR_SIZE := Vector2(32, 8)
## 按鈕和剩餘量條一樣寬，只寫價格和金幣，用途在新手教學介紹（2027-01-02 使用者決定）。點得到的範圍比看到的大一點
const BUTTON_SIZE := Vector2(32, 16)
const CLICK_GROW := 5.0
## 離設備最高的地方多遠
const GAP := 3.0
## 數字和金幣之間留幾個像素
const SPACE := 2.0
## 小金幣：照按鈕的大小重畫，不從大金幣縮小，才不會糊。o 外框、y 金色、w 亮面、d 暗面
const COIN: Array[String] = [
	"..oooooo..",
	".owwyyyyo.",
	"owyyyyyydo",
	"owyyddyydo",
	"oyyyddyydo",
	"oyyyddyydo",
	"oyyyddyydo",
	"oyyyyyyydo",
	".oyyyyddo.",
	"..oooooo..",
]
const COIN_COLORS := {"o": Color8(122, 74, 32), "y": Color8(248, 206, 80), "w": Color8(255, 242, 180), "d": Color8(206, 144, 44)}
## 金幣不夠時，金幣混進多少灰色
const COIN_FADE := 0.55
## 剩這麼少時條變成紅色，和撈網出現小洞、飼料見底的時候相同
const LOW_COLOR := UiTheme.PINK
## 畫面左右邊緣留的空間
const MARGIN := 4.0
const SCREEN_WIDTH := 480.0

var state: GameState
var mouse := Vector2(-100, -100)

## 每張設備圖片不透明的範圍
var _solid := {}


func update_view() -> void:
	queue_redraw()


## 用完了，而且不會馬上自動補，才需要按鈕。
static func needs_button(game: GameState, id: String) -> bool:
	var supplies := game.supplies
	if not game.is_unlocked(id) or not supplies.is_empty(id):
		return false
	return not (supplies.is_auto(id) and game.is_auto_open(id) and game.coins >= supplies.price(id))


## 這個位置的按鈕是哪一台設備的，沒有按鈕時回傳空字串。
func button_at(point: Vector2) -> String:
	for id in IDS:
		if needs_button(state, id) and button_rect(id).grow(CLICK_GROW).has_point(point):
			return id
	return ""


func bar_rect(id: String) -> Rect2:
	return _place(id, BAR_SIZE)


func button_rect(id: String) -> Rect2:
	return _place(id, BUTTON_SIZE)


## 放在設備正上方。設備的大小隨階段和外觀改變，所以看圖片實際的範圍。
func _place(id: String, size: Vector2) -> Rect2:
	var stage := state.upgrades.stage(state.upgrades.find_equipment(id))
	var texture := SkinArt.equipment(id, stage, state.wardrobe.using(id))
	if not _solid.has(texture):
		_solid[texture] = texture.get_image().get_used_rect()
	var solid: Rect2i = _solid[texture]
	var top := EquipmentLayer.top_left_of(id, stage) + Vector2(solid.get_center().x, solid.position.y)
	var at := (top - Vector2(size.x / 2.0, size.y + GAP)).round()
	at.x = clampf(at.x, MARGIN, SCREEN_WIDTH - MARGIN - size.x)
	return Rect2(at, size)


func _draw() -> void:
	for id in IDS:
		if not state.is_unlocked(id):
			continue
		if needs_button(state, id):
			_draw_button(id)
		else:
			_draw_bar(id)


func _draw_bar(id: String) -> void:
	var bar := bar_rect(id)
	var inside := bar.grow(-2)
	draw_rect(bar, Hero.BAR_FRAME)
	draw_rect(inside, Hero.BAR_EMPTY)
	var amount := state.supplies.amount(id)
	inside.size.x = ceilf(inside.size.x * amount)
	draw_rect(inside, LOW_COLOR if amount <= Supplies.HALF_ABOVE else Hero.BAR_FILL)


## 金幣不夠時是灰色的。
func _draw_button(id: String) -> void:
	var rect := button_rect(id)
	var can_buy := state.can_refill(id)
	var color := UiTheme.GRAY
	if can_buy:
		color = UiTheme.PINK_LIGHT if rect.grow(CLICK_GROW).has_point(mouse) else UiTheme.PINK
	# 四個角不畫，看起來才圓
	draw_rect(rect.grow_individual(-1, 0, -1, 0), UiTheme.INK)
	draw_rect(rect.grow_individual(0, -1, 0, -1), UiTheme.INK)
	draw_rect(rect.grow(-2), color)
	var price := str(state.supplies.price(id))
	var width := PixelText.width(price) + SPACE + COIN[0].length()
	var at := (rect.position + (rect.size - Vector2(width, PixelText.HEIGHT)) / 2.0).round()
	PixelText.draw(self, at, price, UiTheme.CREAM if can_buy else UiTheme.INK, false)
	_draw_coin(at + Vector2(width - COIN[0].length(), 0), 0.0 if can_buy else COIN_FADE)


func _draw_coin(at: Vector2, fade: float) -> void:
	for y in COIN.size():
		for x in COIN[y].length():
			if COIN[y][x] != ".":
				draw_rect(Rect2(at + Vector2(x, y), Vector2.ONE), (COIN_COLORS[COIN[y][x]] as Color).lerp(UiTheme.GRAY, fade))
