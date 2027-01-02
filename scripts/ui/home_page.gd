class_name HomePage
extends MenuPage
## 選單首頁：左邊點人物換裝，右邊點房屋換外觀，下面是其他功能。

signal opened(page_id: String)

const HOVER_LIGHT := Color(1.12, 1.12, 1.12)

var _hero: TextureRect
var _house: TextureRect
var _badge: NewBadge
## 目前場景的風景：人物後面、房屋後面、地圖按鈕上
var _views: Array[SceneryBox] = []
var _book_title: Label


func _build() -> void:
	_hero = _add_scene("hero", Rect2(12, 12, 136, 196), Vector2(236, 22), Rect2(20, 20, 96, 144), 3, "換裝")
	_house = _add_scene("house", Rect2(156, 12, 272, 196), Vector2(70, 22), Rect2(38, 14, 196, 144), 2, "房屋和設備")
	_book_title = _add_group("book", Rect2(12, 216, 116, 92), "圖鑑", ["fish_blue", "junk_boot"])
	_add_group("upgrade", Rect2(134, 216, 150, 92), "升級", ["magnet", "feeder_1", "auto_net_1"])
	var map_rect := Rect2(290, 216, 92, 92)
	_add_group("map", map_rect, "地圖", [])
	var frame := add_box(self, Rect2(map_rect.position + Vector2(8, 34), Vector2(76, 50)))
	_views.append(SceneryBox.add_to(frame, Rect2(2, 2, 72, 46), Vector2(282, 68)))
	add_button(self, Rect2(388, 216, 80, 42), opened.emit.bind("achievement"), "成就", 22)
	add_button(self, Rect2(388, 266, 80, 42), opened.emit.bind("settings"), "設定", 22)
	_badge = NewBadge.new()
	_badge.place(Vector2(106, 9))
	_book_title.add_child(_badge)


func update_view() -> void:
	_hero.texture = HeroArt.picture(state.wardrobe.using("hero"), "idle", state.looks)
	_house.texture = SkinArt.house(state.wardrobe.using("house"), state.find_scene(state.current_scene)["has_snow"])
	for view in _views:
		view.show_scene(state.current_scene)
	# 有 NEW 標記時標題往左讓開
	_book_title.position.x = -22.0 if state.collection.has_new else 0.0
	_badge.update_view(get_process_delta_time(), state.collection.has_new)


## 一格風景，上面站著人物或房屋，整格都可以點。滑鼠移上去會變亮並出現粉紅框。
## from 是看場景的哪個位置。
func _add_scene(page_id: String, rect: Rect2, from: Vector2, picture_rect: Rect2, zoom: int, title: String) -> TextureRect:
	var frame := add_button(self, rect, opened.emit.bind(page_id))
	for style in ["normal", "hover", "pressed"]:
		frame.add_theme_stylebox_override(style, UiTheme.box(UiTheme.CREAM_DARK))
	_views.append(SceneryBox.add_to(frame, Rect2(Vector2(2, 2), rect.size - Vector2(4, 4)), from, 2))
	var picture := add_picture(frame, picture_rect, zoom)
	var tag_width := 40.0 + title.length() * 18.0
	var tag := add_box(frame, Rect2((rect.size.x - tag_width) / 2.0, 164, tag_width, 28), UiTheme.PINK)
	var label := add_label(tag, Rect2(0, 0, tag_width, 28), 18, HORIZONTAL_ALIGNMENT_CENTER)
	label.text = title
	label.add_theme_color_override("font_color", UiTheme.CREAM)
	var ring := add_box(frame, Rect2(Vector2.ZERO, rect.size))
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = UiTheme.PINK
	style.set_border_width_all(3)
	style.anti_aliasing = false
	ring.add_theme_stylebox_override("panel", style)
	var show_hover := func(is_over: bool) -> void:
		ring.visible = is_over
		picture.modulate = HOVER_LIGHT if is_over else Color.WHITE
		tag.add_theme_stylebox_override("panel", UiTheme.box(UiTheme.PINK_LIGHT if is_over else UiTheme.PINK))
	frame.mouse_entered.connect(show_hover.bind(true))
	frame.mouse_exited.connect(show_hover.bind(false))
	show_hover.call(false)
	return picture


## 大按鈕，標題下面排幾個小圖。回傳標題。
func _add_group(page_id: String, rect: Rect2, title: String, sprites: Array[String]) -> Label:
	var button := add_button(self, rect, opened.emit.bind(page_id))
	var label := add_label(button, Rect2(0, 4, rect.size.x, 28), 22, HORIZONTAL_ALIGNMENT_CENTER)
	label.text = title
	label.add_theme_color_override("font_color", UiTheme.CREAM)
	var spacing := (rect.size.x - 16) / sprites.size()
	var cell := Vector2(spacing - 4, rect.size.y - 42)
	for i in sprites.size():
		var box := add_box(button, Rect2(Vector2(10 + i * spacing, 34), cell))
		add_picture(box, Rect2(Vector2.ZERO, cell)).texture = _icon(sprites[i], cell - Vector2(8, 6))
	return label


## 去掉圖四周的空白，比格子大的縮小。
static func _icon(sprite: String, limit: Vector2) -> Texture2D:
	var image := (load("res://assets/sprites/%s.png" % sprite) as Texture2D).get_image()
	image = image.get_region(image.get_used_rect())
	var ratio := minf(limit.x / image.get_width(), limit.y / image.get_height())
	if ratio < 1.0:
		image.resize(int(image.get_width() * ratio), int(image.get_height() * ratio), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)
