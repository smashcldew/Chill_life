class_name GameSettings
extends RefCounted
## 視窗設定，存在 settings.cfg。和遊戲進度分開，其中一個壞掉不會影響另一個。

const FILE_NAME := "settings.cfg"
const BASE_SIZE := Vector2i(480, 320)
## 舊版（畫面還是 240x160 時）的 ×3，不是現在的整數倍，會留黑邊
const OLD_TRIPLE_SIZE := Vector2i(720, 480)
const MAX_SIZE := Vector2i(7680, 4320)
## 標題列至少要有這麼寬在螢幕內，才抓得到視窗
const MIN_VISIBLE := 60
const TITLE_HEIGHT := 20

## 目前使用的存檔位置，1 到 SaveFile.SLOTS
var save_slot := 1
var always_on_top := true
var window_size := BASE_SIZE
var window_position := Vector2i.ZERO
## 讀到的大小不能用，已經換成別的大小
var size_changed := false
var has_position := false


static func read(folder: String) -> GameSettings:
	var settings := GameSettings.new()
	var path := folder.path_join(FILE_NAME)
	var config := ConfigFile.new()
	if not FileAccess.file_exists(path) or config.load(path) != OK:
		return settings
	var slot: Variant = config.get_value("save", "slot", 1)
	if slot is int and slot >= 1 and slot <= SaveFile.SLOTS:
		settings.save_slot = slot
	var on_top: Variant = config.get_value("window", "always_on_top", true)
	if on_top is bool:
		settings.always_on_top = on_top
	var size: Variant = config.get_value("window", "size", null)
	if size is Vector2i:
		settings.window_size = BASE_SIZE if size == OLD_TRIPLE_SIZE else size.clamp(BASE_SIZE, MAX_SIZE)
		settings.size_changed = settings.window_size != size
	var position: Variant = config.get_value("window", "position", null)
	if position is Vector2i:
		settings.window_position = position
		settings.has_position = true
	return settings


func write(folder: String) -> bool:
	var config := ConfigFile.new()
	config.set_value("save", "slot", save_slot)
	config.set_value("window", "always_on_top", always_on_top)
	config.set_value("window", "size", window_size)
	if has_position:
		config.set_value("window", "position", window_position)
	DirAccess.make_dir_recursive_absolute(folder)
	return config.save(folder.path_join(FILE_NAME)) == OK


## 上次的位置現在還抓得到視窗嗎？螢幕拔掉或解析度變小時會抓不到。
static func is_reachable(position: Vector2i, size: Vector2i, screens: Array[Rect2i]) -> bool:
	var title := Rect2i(position.x, position.y - TITLE_HEIGHT, size.x, TITLE_HEIGHT)
	for screen in screens:
		var visible_part := screen.intersection(title)
		if visible_part.size.x >= MIN_VISIBLE and visible_part.size.y >= TITLE_HEIGHT / 2:
			return true
	return false


## 把視窗移進螢幕裡。放不下時對齊左上角，標題列才看得到。
static func move_inside(rect: Rect2i, screen: Rect2i) -> Vector2i:
	var position := rect.position.min(screen.end - rect.size)
	return position.max(screen.position)
