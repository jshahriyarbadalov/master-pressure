## Меню игры: главный экран, список заказов, настройки.
## Поверх игрового экрана (main.gd). Кнопки — в нижней части экрана
## (правило одной руки); список заказов, как и поле, — в нижних двух третях.
extends Control

signal play_requested(index: int)
signal settings_changed

const PixelArt = preload("res://game/ui/pixel_art.gd")
const GameTheme = preload("res://game/ui/game_theme.gd")
const Themes = preload("res://game/ui/themes.gd")
const GlassPipe = preload("res://game/ui/glass_pipe.gd")
const Gauge = preload("res://game/ui/gauge.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const Tour = preload("res://game/logic/tour.gd")
const Tools = preload("res://game/logic/tools.gd")
const Districts = preload("res://game/logic/districts.gd")
const Week = preload("res://game/logic/week.gd")
const SceneArt = preload("res://game/ui/scene_art.gd")
const Face = preload("res://game/ui/face.gd")
const ToolArt = preload("res://game/ui/tool_art.gd")
const GiftArt = preload("res://game/ui/gift_art.gd")
const Gifts = preload("res://game/logic/gifts.gd")
const Race = preload("res://game/logic/race.gd")
const CityView = preload("res://game/ui/city_view.gd")

const TILE := 112.0
const COLS := 5

var game = null  ## main.gd — источник прогресса и настроек
var screen := "home"
var _buttons: Array[Button] = []
var _tiles: Array[Button] = []
var _extras: Array[Control] = []  ## прочие элементы экрана (поле кода вызова)
var _t0 := 0.0


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP


func open(p_screen: String = "home") -> void:
	screen = p_screen
	visible = true
	_t0 = Time.get_ticks_msec() / 1000.0
	if p_screen != "home" and game.toast != null and game.toast.get_meta("home", false):
		game.toast.visible = false  # «Новое на главной» на других экранах мешает
	if game.UNLOCK.has(p_screen):
		game.mark_seen(p_screen)
	_rebuild()
	if p_screen == "home":
		game.announce_new()


func close() -> void:
	visible = false


func _process(_d: float) -> void:
	if visible and (screen == "home" or screen == "orders" or screen == "shop" or (screen == "winter_orders" and _winter_on())):
		queue_redraw()  # вода в трубе заголовка течёт, идёт снег
	if visible and (screen == "tour" or screen == "start"):
		for b in tour_cards:
			if is_instance_valid(b):
				b.queue_redraw()  # в плитках городов огни, паром, часы


## Свайп влево/вправо на экране заказов — соседняя глава. Ловим в _input, до кнопок-плиток:
## отпускание после свайпа помечаем обработанным, чтобы плитка не открылась.
func _input(e: InputEvent) -> void:
	if not visible or screen != "orders":
		return
	var pressed := false
	var released := false
	var pos := Vector2.ZERO
	if e is InputEventScreenTouch:
		pressed = e.pressed
		released = not e.pressed
		pos = e.position
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		pressed = e.pressed
		released = not e.pressed
		pos = e.position
	else:
		return
	if pressed:
		_swipe_from = pos
	elif released and _swipe_from.x >= 0.0:
		var d := pos - _swipe_from
		_swipe_from = Vector2(-1, -1)
		if absf(d.x) > 120.0 and absf(d.x) > absf(d.y) * 1.5:
			swipe_chapter(-1 if d.x > 0 else 1)
			get_viewport().set_input_as_handled()


func swipe_chapter(step: int) -> void:
	var cr := city_chapters()
	var c := clampi(chapter + step, cr.x, cr.y - 1)
	if c != chapter:
		chapter = c
		_rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible:
		_rebuild()


func _clear() -> void:
	for b in _buttons:
		b.queue_free()
	for t in _tiles:
		t.queue_free()
	for x in _extras:
		x.queue_free()
	_extras.clear()
	_buttons.clear()
	_tiles.clear()


## kind — вид кнопки из UiStyle (primary / water / hint…); по умолчанию normal или primary.
func _button(text: String, cb: Callable, primary := false, kind := "") -> Button:
	var b := Button.new()
	b.text = text
	var UiStyle = load("res://game/ui/ui_style.gd")
	UiStyle.apply(b, kind if kind != "" else ("primary" if primary else "normal"), "", 28)
	load("res://game/ui/main.gd").press_anim(b)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	add_child(b)
	_buttons.append(b)
	return b


## Кнопки столбиком снизу вверх: последняя в списке — у самого низа.
func _stack(buttons: Array) -> void:
	var h := 88.0  # ≈ 50 dp
	var pad := 14.0
	var y := size.y - pad - h
	for k in range(buttons.size() - 1, -1, -1):
		# элемент-массив — ряд кнопок поровну по ширине (чтобы всё влезло в нижнюю треть)
		var row: Array = buttons[k] if buttons[k] is Array else [buttons[k]]
		var bw := (size.x - pad * (row.size() + 1)) / row.size()
		for j in row.size():
			var b: Button = row[j]
			b.position = Vector2(pad + j * (bw + pad), y)
			b.size = Vector2(bw, h)
		y -= h + pad


func _rebuild() -> void:
	_clear()
	if game == null or size.x < 100:
		return
	match screen:
		"home": _build_home()
		"orders": _build_orders()
		"settings": _build_settings()
		"howto": _build_howto()
		"shop": _build_shop()
		"challenge": _build_challenge()
		"winter_orders": _build_winter()
		"reset": _build_reset()
		"tour": _build_tour()
		"start": _build_start()
		"map": _build_map()
		"race": _build_race()
		"story": _stack([_button(_t("btn_back"), func(): open("map"))])
		"lang": _build_lang()
	queue_redraw()


## T-63 (1.0.10): главный экран — ровно по макету, выбранному владельцем 13.12.
## Сверху вниз: шестерёнка и монеты; «ДАВЛЕНИЕ» + «мастер по вызову»; плитки события
## и заказа дня (иконка, две строки, текст слева); карточка «Мировой тур · Баку» с главой,
## «N/60» и полоской (тап — заказы, позже — карта); пустое место; широкая «▶ Продолжить»;
## ряд квадратных иконок с подписями под ними: Мастерская, Вызов, Гонка (T-104), Заказы.
const HOME_PAD := 14.0
var home_card: Button = null   ## карточка тура (для тестов и отрисовки)
var home_city_rect := Rect2()  ## пустое место между карточкой тура и «Продолжить» — картинка города (1.0.13)
var home_gear: Button = null
var home_map: Button = null   ## картинка города: вход на карту районов (T-99)
var home_icons: Array[Button] = []  ## нижний ряд: подпись — в meta "caption"


func _ui_icon(name: String, col: Color, scale := 3) -> Texture2D:
	return PixelArt.ui_icon_outlined(name, col, GameTheme.g("outline"), scale, 3)  # T-60: контур как у текста


## Плитка: иконка слева, две строки текста слева.
func _tile(icon: String, text: String, cb: Callable, kind: String) -> Button:
	var b := _button(text, cb, false, kind)
	b.icon = _ui_icon(icon, load("res://game/ui/ui_style.gd").text_color())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_constant_override("h_separation", 14)
	b.set_meta("fit_base", 24)
	b.remove_meta("fit_key")
	return b


## Квадрат с иконкой; подпись рисуется под ним (_draw_icon_captions).
func _icon_box(icon: String, caption: String, cb: Callable, id := "") -> Button:
	var b := _button("", cb)
	b.icon = _ui_icon(icon, load("res://game/ui/ui_style.gd").text_color(), 4)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.set_meta("caption", caption)
	b.set_meta("id", id)
	home_icons.append(b)
	return b


func _build_home() -> void:
	var W := size.x
	var pad := HOME_PAD
	var next: int = game.next_unsolved()
	home_icons.clear()
	# шестерёнка — Настройки (редкое действие — иконка в углу)
	home_gear = _icon_box("gear", "", func(): open("settings"))
	home_icons.erase(home_gear)
	home_gear.position = Vector2(pad, 22)
	home_gear.size = Vector2(72, 72)
	# плитки сразу под заголовком
	var y := _title_y() + 84.0
	var tile_h := 116.0
	var tiles: Array = []
	if _winter_on() and game.unlocked("winter"):
		var Winter = load("res://game/logic/winter.gd")
		var wt := _tile("snow", "%s\n%d / %d" % [_t("tile_winter"), Winter.done_count(game.daily), Winter.COUNT], func(): open("winter_orders"), "festive")
		wt.set_meta("level", 0.15 + 0.85 * float(Winter.done_count(game.daily)) / Winter.COUNT)  # T-60: жидкость = прогресс
		tiles.append(wt)
	if game.unlocked("daily"):  # T-107: у новичка на главной только главное
		tiles.append(_daily_button())
	var tw := (W - pad * (tiles.size() + 1)) / maxi(tiles.size(), 1)
	for k in tiles.size():
		var b: Button = tiles[k]
		b.position = Vector2(pad + k * (tw + pad), y)
		b.size = Vector2(tw, tile_h)
	# карточка «Мировой тур»: рисуется поверх своей кнопки (_draw_card)
	if not tiles.is_empty():
		y += tile_h + pad
	home_card = _button("", func(): open("tour"), false, "card")
	home_card.position = Vector2(pad, y)
	home_card.size = Vector2(W - 2 * pad, 128)
	home_card.draw.connect(_draw_card.bind(home_card))
	home_card.set_meta("no_clamps", true)  # хомут есть на трубке прогресса
	# низ: квадратные иконки с подписями, над ними — «Продолжить», самая крупная
	var box := 84.0
	var cap_h := 40.0
	var by := size.y - pad - cap_h - box
	var row := []
	if game.unlocked("shop"):
		row.append(_icon_box("wrench", _t("btn_shop"), _open_shop, "shop"))
	# новичка мог позвать друг: пока «Вызов» закрыт, на его месте — «Код друга»
	row.append(_icon_box("duel", _t("icon_challenge" if game.unlocked("challenge") else "race_code"), func(): open("challenge"), "challenge"))
	if game.unlocked("race"):
		row.append(_icon_box("race", _t("icon_race"), func(): open("race"), "race"))
	row.append(_icon_box("orders", _t("btn_orders"), func(): open("orders"), "orders"))
	var bw := (W - pad * (row.size() + 1)) / row.size()
	for k in row.size():
		row[k].position = Vector2(pad + k * (bw + pad), by)
		row[k].size = Vector2(bw, box)
	var cont_h := 140.0
	var cont := _button(_t("btn_continue"), func(): play_requested.emit(next), true)  # T-51: без номера заказа
	cont.set_meta("fit_base", 36)
	cont.remove_meta("fit_key")
	cont.position = Vector2(pad, by - pad - 8 - cont_h)
	cont.size = Vector2(W - 2 * pad, cont_h)
	var city_top := home_card.position.y + home_card.size.y + pad
	home_city_rect = Rect2(pad, city_top, W - 2 * pad, cont.position.y - pad - city_top)
	# T-99: картинка города — вход на карту районов; на низком экране, где картинки нет, входа тоже нет
	home_map = null
	if home_city_rect.size.y >= 150.0 and game.unlocked("map"):
		home_map = Button.new()  # не в ряду кнопок: это картинка, по которой можно нажать
		home_map.focus_mode = Control.FOCUS_NONE
		home_map.pressed.connect(func(): open("map"))
		add_child(home_map)
		_extras.append(home_map)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			home_map.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		home_map.position = home_city_rect.position
		home_map.size = home_city_rect.size
		home_map.draw.connect(_draw_map_banner.bind(home_map))
	cont.draw.connect(_draw_play_mark.bind(cont))
	cont.set_meta("live", true)  # T-60: живая вода — только в главной кнопке и полоске тура


## ▶ слева от текста «Продолжить» — вместе по центру, как в макете.
func _draw_play_mark(b: Button) -> void:
	if not is_instance_valid(b):
		return
	var font := b.get_theme_font("font")
	var fs := b.get_theme_font_size("font_size")
	var tw := font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var s := fs * 0.62
	var cx := b.size.x / 2.0 - tw / 2.0 - s - 10.0
	var cy := b.size.y / 2.0 + (4.0 if b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED] else 0.0)
	b.draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - s / 2), Vector2(cx + s * 0.9, cy), Vector2(cx, cy + s / 2)]), load("res://game/ui/ui_style.gd").text_color())


## Карточка: «Мировой тур · Баку» ›, ниже «Глава 4 · Низами» и «34/60», полоска.
func _draw_card(b: Button) -> void:
	if not is_instance_valid(b):
		return
	var font := get_theme_default_font()
	var w := b.size.x
	var ch: int = game.next_unsolved() / 10
	var head := _t("tour_card", {"city": _t("city_" + game.shown_city())})
	var cr := city_chapters()
	var sp: Vector2i = game.shown_span()
	b.draw_texture_rect(_ui_icon("map", PixelArt.C["text"]), Rect2(22, 16, 36, 36), false)
	b.draw_string(font, Vector2(70, 44), head, HORIZONTAL_ALIGNMENT_LEFT, w - 120, 28, PixelArt.C["text"])
	b.draw_string(font, Vector2(w - 44, 46), "›", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, PixelArt.C["text_dim"])
	var sub := _t("chapter_title", {"n": ch - cr.x + 1, "name": game.chapter_name(ch)})
	var d := 0
	for k in game.done:
		if int(k) >= sp.x and int(k) < sp.y:
			d += 1
	var n: int = sp.y - sp.x
	var right := "%d/%d" % [d, n]
	var rw := font.get_string_size(right, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	b.draw_string(font, Vector2(24, 84), sub, HORIZONTAL_ALIGNMENT_LEFT, w - rw - 64, 24, PixelArt.C["text_dim"])
	b.draw_string(font, Vector2(w - rw - 24, 84), right, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, PixelArt.C["text_dim"])
	# T-60: полоска — стеклянная трубка, налитая водой до N/60, хомут на уровне воды
	var bar := Rect2(24, 96, w - 48, 20)
	var tube := StyleBoxFlat.new()
	tube.bg_color = GameTheme.g("glass")
	tube.border_color = GameTheme.g("outline")
	tube.set_border_width_all(3)
	tube.set_corner_radius_all(10)
	tube.anti_aliasing = true
	b.draw_style_box(tube, bar)
	var fw := (bar.size.x - 8) * (float(d) / maxf(1.0, n))
	if fw > 2.0:
		var water := StyleBoxFlat.new()
		water.bg_color = GameTheme.kit("primary", 0)
		water.set_corner_radius_all(6)
		water.anti_aliasing = true
		b.draw_style_box(water, Rect2(bar.position + Vector2(4, 4), Vector2(fw, bar.size.y - 8)))
		var t := Time.get_ticks_msec() / 1000.0
		var x := bar.position.x + 4 + fposmod(t * 40.0, 22.0) - 22.0
		while x < bar.position.x + 4 + fw - 8:
			if x > bar.position.x + 6:
				b.draw_line(Vector2(x, bar.get_center().y), Vector2(x + 7, bar.get_center().y), GameTheme.c("light", 0.55), 2.0)
			x += 22.0
		var cx := bar.position.x + 4 + fw
		b.draw_rect(Rect2(cx - 5, bar.position.y - 4, 10, bar.size.y + 8), GameTheme.g("outline"))
		b.draw_rect(Rect2(cx - 3, bar.position.y - 2, 6, bar.size.y + 4), GameTheme.g("copper"))
		if not b.get_tree().process_frame.is_connected(b.queue_redraw):
			b.get_tree().process_frame.connect(b.queue_redraw, CONNECT_ONE_SHOT)


## Подписи под квадратными иконками нижнего ряда.
func _draw_icon_captions(font: Font) -> void:
	for b in home_icons:
		if not is_instance_valid(b):
			continue
		var cap := String(b.get_meta("caption", ""))
		var fs := 22
		while fs > 14 and font.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > b.size.x:
			fs -= 1
		draw_string(font, Vector2(b.position.x, b.position.y + b.size.y + 30), cap, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, fs, PixelArt.C["text_dim"])
		var id := String(b.get_meta("id", ""))
		if (id == "shop" and game.can_craft()) or game.is_new(id) and game.UNLOCK.has(id):  # можно собрать инструмент или кнопка новая
			draw_circle(Vector2(b.position.x + b.size.x - 8, b.position.y + 4), 15.0, GameTheme.g("outline"))
			draw_circle(Vector2(b.position.x + b.size.x - 8, b.position.y + 4), 11.0, GameTheme.c("gold"))


## ---------- Новогоднее событие (T-52) ----------

func _winter_on() -> bool:
	var Winter = load("res://game/logic/winter.gd")
	var Daily = load("res://game/logic/daily.gd")
	return Winter.active(Daily.today_key())


## 7 заказов: 4 + 3 плитки, выполненные — с зелёной рамкой и звёздами.
func _build_winter() -> void:
	var Winter = load("res://game/logic/winter.gd")
	var gap := 14.0
	var cols := 4
	var tile := minf(160.0, (size.x - gap * (cols + 1)) / cols)
	var top := size.y * 0.30
	for k in Winter.COUNT:
		var row: int = k / cols
		var in_row: int = cols if row == 0 else int(Winter.COUNT) - cols
		var left: float = (size.x - (in_row * tile + (in_row - 1) * gap)) / 2.0
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(left + (k % cols) * (tile + gap), top + row * (tile + gap + 8))
		b.size = Vector2(tile, tile)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(func(): game.play_winter(k))
		add_child(b)
		_tiles.append(b)
	_stack([_button(_t("btn_back"), func(): open("home"))])


func _draw_winter(font: Font) -> void:
	var Winter = load("res://game/logic/winter.gd")
	_draw_header(font, _t("winter_title"), "")
	var all_done: bool = game.has_gift(Gifts.GLOBE)
	draw_multiline_string(font, Vector2(32, 150), _t("winter_sub_done" if all_done else "winter_sub"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 28, 2, PixelArt.C["text_dim"])
	var names: Array = game.texts.data["winter"]
	for k in _tiles.size():
		var r := Rect2(_tiles[k].position, _tiles[k].size)
		var rec: Dictionary = game.daily.get(Winter.key(k), {})
		var done := not rec.is_empty()
		_round(r, GameTheme.c("success") if done else GameTheme.c("tile_water"), 18)
		_round(r.grow(-4), GameTheme.g("glass_dark"), 15)
		var ws := r.size.x * 0.46
		GlassPipe.draw(self, r.position + Vector2(r.size.x / 2.0, 10 + ws / 2.0), ws, 0b0110, 1.0 if done else 0.0, PixelArt.water_color(0.85), 0b0100, Time.get_ticks_msec() / 1000.0)
		if not done:
			draw_texture_rect(PixelArt.ice(), Rect2(r.position + Vector2(r.size.x * 0.27, 10), r.size * 0.46), false)
		var nm := String(names[k]["name"])
		var fs := 18
		while fs > 12 and font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 12:
			fs -= 1
		draw_string(font, r.position + Vector2(6, r.size.y - 36), nm, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 12, fs, PixelArt.C["text"])
		draw_string(font, r.position + Vector2(8, r.size.y - 12), _t("winter_tile", {"n": k + 1}), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, 20, GameTheme.c("success") if done else PixelArt.C["text_dim"])
	# T-105: что ждёт в конце — подарок, который бывает только этой зимой
	var from: float = _tiles.back().position.y + _tiles.back().size.y + 20.0
	var room: float = _buttons.back().position.y - 24.0 - from
	if room >= 220.0:
		var gs := minf(room - 70.0, 260.0)
		GiftArt.draw(self, "globe", Vector2(size.x / 2.0, from + gs / 2.0), gs)
		draw_string(font, Vector2(0, from + gs + 28.0), _t("gift_globe"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, GameTheme.c("gold"))
		draw_string(font, Vector2(0, from + gs + 58.0), _t("winter_only"), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, PixelArt.C["text_dim"])
	_draw_snow()


## Снег: 40 пиксельных снежинок; положение — функция времени, без состояния.
func _draw_snow() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for k in 40:
		var speed := 30.0 + float((k * 37) % 50)
		var x0 := float((k * 173) % 1000) / 1000.0 * size.x
		var y := fmod(float((k * 311) % 1000) / 1000.0 * size.y + t * speed, size.y)
		var x := fposmod(x0 + sin(t * 0.7 + k) * 18.0, size.x)
		var s := 4.0 if k % 3 else 6.0
		draw_rect(Rect2(x, y, s, s), GameTheme.c("light", 0.55))


## Заказ дня: не сыгран — играть; сыгран — «готово · серия N», касание = поделиться.
func _daily_button() -> Button:
	var Daily = load("res://game/logic/daily.gd")
	var key: String = Daily.today_key()
	var n: int = Daily.number(key)
	var top := _t("btn_daily", {"n": n})
	if game.daily.has(key):
		return _tile("calendar", top + "\n" + _t("tile_daily_done", {"s": game.daily_streak()}), func(): game.share_daily(key), "water")
	var t := _tile("calendar", top + "\n" + _t("tile_daily_new"), func(): game.play_daily(key), "water")
	t.set_meta("level", 0.55)  # T-60: заказ дня не выполнен — налит наполовину
	return t


## Заказы по главам (T-46): 10 заказов главы — 5×2 плиток, листаются стрелками.
## Каждый 10-й — босс (золотая плитка с короной).
var chapter := -1
var _tile_idx: Array[int] = []


const PIPE_COLS := 3
const FLOW_SEG := 0.45  ## секунд на заливку одной трубы
var _seen_wet := {}     ## глава → сколько труб было мокрыми при прошлом показе
var _flow_from := 0
var _flow_t0 := 0.0
var _swipe_from := Vector2(-1, -1)


## Сколько труб между плитками главы мокрые: вода доходит до плитки после последнего
## выполненного подряд заказа (обучение считается выполненным, если его открывали).
func wet_segments() -> int:
	var w := 0
	for k in range(_tile_idx.size() - 1):
		if not _tile_done(_tile_idx[k]):
			break
		w += 1
	return w


func _tile_done(i: int) -> bool:
	if i < 0:
		return bool(game.settings.get("seen_howto", false)) or game.done.has(0)
	return game.done.has(i)


## Глава закрыта целиком (для капель-глав внизу).
func chapter_complete(c: int) -> bool:
	for i in range(c * 10, mini(c * 10 + 10, game.levels.size())):
		if not game.done.has(i):
			return false
	return true


func chapters_count() -> int:
	return ceili(float(game.levels.size()) / 10.0)


## Главы текущего города тура: [первая, после последней) (1.0.13).
func city_chapters() -> Vector2i:
	if game.shown_city() != String(game.city):  # T-96: пока игрок в своём городе — только его глава
		return Vector2i(0, 1)
	return Tour.chapters(String(game.city), game.levels.size())


func _build_orders() -> void:
	var n: int = game.levels.size()
	var cr := city_chapters()
	if chapter < cr.x or chapter >= cr.y:
		chapter = clampi(mini(game.next_unsolved(), n - 1) / 10, cr.x, cr.y - 1)
	_tile_idx.clear()
	# T-69: заказы — трубопровод. Плитки змейкой по 3 (0→2, ниже 5←3…), между ними
	# стеклянные трубы; босс — широкая плитка в конце трубы. Вода течёт до последнего выполненного.
	var first := -1 if chapter == 0 else 0  # в первой главе перед заказом 1 — «0 · Обучение»
	var ids: Array[int] = []
	for k in range(first, 10):
		if chapter * 10 + k < n:
			ids.append(chapter * 10 + k)
	var has_boss: bool = ids.size() > 0 and ids[-1] >= 0 and game.levels[ids[-1]].get("order", {}).has("boss")
	var normal := ids.size() - (1 if has_boss else 0)
	var rows := ceili(normal / float(PIPE_COLS))
	var top := 200.0
	var bottom := size.y - 14.0 - 88.0 - 64.0  # над кнопками и каплями глав
	var gx := 46.0  # место под трубу между плитками
	var gy := 40.0
	var all_rows := rows + (1 if has_boss else 0)
	var tile := minf((size.x - 56.0 - gx * (PIPE_COLS - 1)) / PIPE_COLS, (bottom - top - gy * (all_rows - 1)) / all_rows)
	tile = maxf(tile, 96.0)
	var grid_w := tile * PIPE_COLS + gx * (PIPE_COLS - 1)
	var left := (size.x - grid_w) / 2.0
	var y0 := top + maxf(0.0, (bottom - top - (tile * all_rows + gy * (all_rows - 1))) / 2.0)
	for slot in ids.size():
		var i: int = ids[slot]
		var r: Rect2
		if has_boss and slot == ids.size() - 1:
			r = Rect2(left, y0 + rows * (tile + gy), grid_w, tile)
		else:
			var row := slot / PIPE_COLS
			var col := slot % PIPE_COLS
			if row % 2 == 1:
				col = PIPE_COLS - 1 - col
			r = Rect2(left + col * (tile + gx), y0 + row * (tile + gy), tile, tile)
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = r.position
		b.size = r.size
		# кнопка только ловит касание; плитку рисует _draw_tiles
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.disabled = i >= 0 and not game.is_open(i)
		if i < 0:
			b.pressed.connect(func(): game.start_tutorial())
		else:
			b.pressed.connect(func(): play_requested.emit(i))
		add_child(b)
		_tiles.append(b)
		_tile_idx.append(i)
	# вода дотекает: если с прошлого показа главы выполнено больше — анимация заливки
	var wet := wet_segments()
	_flow_from = int(_seen_wet.get(chapter, wet))
	if _flow_from > wet:
		_flow_from = wet
	_flow_t0 = Time.get_ticks_msec() / 1000.0
	_seen_wet[chapter] = wet
	var prev := _button("◀", func():
		chapter = maxi(cr.x, chapter - 1)
		_rebuild())
	var back := _button(_t("btn_back"), func(): open("home"))
	var nxt := _button("▶", func():
		chapter = mini(cr.y - 1, chapter + 1)
		_rebuild())
	prev.disabled = chapter <= cr.x
	nxt.disabled = chapter >= cr.y - 1
	_stack([[prev, back, nxt]])


## Мастерская (T-32, T-84): вкладки «Трубы / Вода / Фон», сверху — живой образец поля.
## Касание по товару, на который не хватает монет, — примерка: образец показывает его.
const Shop = preload("res://game/logic/shop.gd")
const SHOP_TITLES := {"tool": "shop_tools", "pipe": "shop_pipes", "water": "shop_water", "board": "shop_boards", "gift": "shop_gifts"}
const SHOP_PREVIEW_Y := 128.0
## Образец: вода идёт слева направо, вокруг сухие трубы. [маска, мокрая, куда течёт]
const SHOP_SAMPLE := [
	[[0b1010, 1, 0b0010], [0b1010, 1, 0b0010], [0b1100, 1, 0b0100], [0b0110, 0, 0], [0b1010, 0, 0], [0b1100, 0, 0]],
	[[0b0110, 0, 0], [0b1001, 0, 0], [0b0011, 1, 0b0010], [0b1010, 1, 0b0010], [0b1010, 1, 0b0010], [0b1010, 1, 0b0010]],
]
var shop_tab := "pipe"
var shop_try := {}  ## примерка: вид -> id товара, который ещё не куплен
var _shop_ids := []


func _shop_preview_rect() -> Rect2:
	var w := minf(size.x - 28.0, 692.0)
	return Rect2((size.x - w) / 2.0, SHOP_PREVIEW_Y, w, w / 3.0 + 12.0)


func _build_shop() -> void:
	_shop_ids = []
	var gap := 12.0
	var pr := _shop_preview_rect()
	var y := pr.end.y + 14.0
	var tabs := ["gift"] + Shop.KINDS + ["tool"]  # «Ящик» (T-98) — первый слева, «Полка» (T-102) — вторая
	var tw := (pr.size.x - gap * (tabs.size() - 1)) / tabs.size()
	for k in tabs.size():
		var kind: String = tabs[k]
		var tb := _button(_t(SHOP_TITLES[kind]), func(): open_shop_tab(kind), kind == shop_tab)
		tb.position = Vector2(pr.position.x + ((k + 1) % tabs.size()) * (tw + gap), y)
		tb.size = Vector2(tw, 84)
	y += 84.0 + 16.0
	if shop_tab == "tool":
		_build_tools(y, pr)
		_stack([_button(_t("btn_back"), func(): open("home"))])
		return
	if shop_tab == "gift":
		_build_shelf(y, pr)
		_stack([_button(_t("btn_back"), func(): open("home"))])
		return
	var ids := Shop.ITEMS.filter(func(it): return it[1] == shop_tab).map(func(it): return it[0])
	var cols := 2 if shop_tab == "board" else 4  # фонов мало — образцы крупнее
	var tile := (pr.size.x - gap * (cols - 1)) / cols
	var rows := ceilf(ids.size() / float(cols))
	var th := minf(214.0, (size.y - 14.0 - 88.0 - 16.0 - y) / rows - gap) if shop_tab == "board" else minf(tile + 14.0, 176.0)
	for k in ids.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(pr.position.x + (k % cols) * (tile + gap), y + (k / cols) * (th + gap))
		b.size = Vector2(tile, th)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var id: String = ids[k]
		b.pressed.connect(func(): shop_pick(id))
		add_child(b)
		_tiles.append(b)
		_shop_ids.append(id)
	var back := _button(_t("btn_back"), func(): open("home"))
	_stack([back])


## Из главной: если деталей хватает на инструмент — сразу на нужную вкладку.
func _open_shop() -> void:
	if game.can_craft():
		shop_tab = "tool"
	open("shop")


func open_shop_tab(kind: String) -> void:
	shop_tab = kind
	shop_try = {}
	_rebuild()


## Касание по товару: купить, выбрать или — если не хватает монет — примерить.
func shop_pick(id: String) -> void:
	var res: String = game.shop_tap(id)
	shop_try = {Shop.kind(id): id} if res == "short" else {}
	queue_redraw()


## Что показать на образце: примерка важнее выбранного.
func _shop_look(kind: String) -> String:
	return String(shop_try.get(kind, game.look.get(kind, "steel")))


## Кусочек поля: клетки фона и трубы. s — клетка, sample — строки как SHOP_SAMPLE.
func _draw_shop_sample(at: Vector2, s: float, sample: Array, mat: String, wat: String, board: String) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for pas in 2:  # сначала все клетки, потом трубы: хомуты заходят на соседнюю клетку
		for y in sample.size():
			for x in sample[y].size():
				var r := Rect2(at + Vector2(x, y) * s, Vector2(s, s))
				var it: Array = sample[y][x]
				if pas == 0:
					_round(r.grow(-s * 0.03), GameTheme.b(1 if (x + y) % 2 == 0 else 2, board), int(s * 0.14))
				else:
					GlassPipe.draw(self, r.get_center(), s, it[0], float(it[1]), PixelArt.water_color(0.85, wat), it[2], t, true, mat)


## Вкладка «Полка» (T-102): подарки боссов; чего ещё нет — силуэт. Касание — от кого и за что.
const SHELF_COLS := 5
var shelf_sel := -1
var _shelf_have := []
var _shelf_top := 0.0


func open_shelf() -> void:
	shop_tab = "gift"
	shop_try = {}
	shelf_sel = -1
	open("shop")


func _build_shelf(y: float, pr: Rect2) -> void:
	var ids: Array = game.shelf_ids()
	_shelf_have = ids.filter(func(id): return game.has_gift(id))
	_shelf_top = y
	if not ids.has(shelf_sel):  # самый свежий подарок, а если их нет — первый будущий
		shelf_sel = _shelf_have.back() if not _shelf_have.is_empty() else (ids.front() if not ids.is_empty() else -1)
	var rows := ceili(ids.size() / float(SHELF_COLS))
	var top := y + 64.0
	var w := pr.size.x / SHELF_COLS
	var h := minf((size.y - 14.0 - 88.0 - 20.0 - top) / maxi(rows, 1), 190.0)
	for k in ids.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(pr.position.x + (k % SHELF_COLS) * w, top + (k / SHELF_COLS) * h)
		b.size = Vector2(w, h)
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		var id: int = ids[k]
		b.pressed.connect(func():
			shelf_sel = id
			queue_redraw())
		add_child(b)
		_tiles.append(b)
		_shop_ids.append(id)


func _draw_shelf(font: Font) -> void:
	var pr := _shop_preview_rect()
	_round(pr.grow(4), GameTheme.g("outline"), 20)
	_round(pr, GameTheme.g("glass_dark"), 16)
	if shelf_sel < 0:
		return
	var got := _shelf_have.has(shelf_sel)
	GiftArt.draw(self, Gifts.kind(shelf_sel), pr.position + Vector2(118, pr.size.y / 2.0), 180.0, got)
	var g: Dictionary = game.gift_info(shelf_sel)
	var x := pr.position.x + 226.0
	var w := pr.size.x - 226.0 - 18.0
	var y := pr.position.y + 50.0
	draw_string(font, Vector2(x, y), String(g["name"]) if got else _t("gift_empty"), HORIZONTAL_ALIGNMENT_LEFT, w, 32, GameTheme.c("gold") if got else PixelArt.C["text"])
	var note: String = "«%s»" % g["line"] if got else String(g["goal"])
	draw_multiline_string(font, Vector2(x, y + 38), note, HORIZONTAL_ALIGNMENT_LEFT, w, 23, 3, PixelArt.C["text"])
	y += 38.0 + font.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, w, 23, 3).y + 8.0
	draw_multiline_string(font, Vector2(x, y), g["from"], HORIZONTAL_ALIGNMENT_LEFT, w, 20, 3, PixelArt.C["text_dim"])
	var n: Vector2i = game.shelf_count()
	var goal := _t("shelf_done") if n.x >= n.y else _t("shelf_goal", {"k": n.x, "n": n.y})
	var fs := 24
	while fs > 18 and font.get_string_size(goal, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > pr.size.x:
		fs -= 1
	draw_string(font, Vector2(pr.position.x, _shelf_top + 32), goal, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, fs, GameTheme.c("gold"))
	for k in _tiles.size():
		var r := Rect2(_tiles[k].position, _tiles[k].size)
		var id: int = _shop_ids[k]
		if k % SHELF_COLS == 0:  # доска под всем рядом
			var plank := Rect2(pr.position.x, r.end.y - 20.0, pr.size.x, 12.0)
			_round(plank.grow(3), GameTheme.g("outline"), 6)
			_round(plank, GameTheme.g("copper"), 4)
		var s := minf(r.size.y - 34.0, r.size.x - 24.0)
		var c := Vector2(r.get_center().x, r.end.y - 23.0 - s * 0.47)
		if id == shelf_sel:
			_round(Rect2(c - Vector2(s, s) * 0.56, Vector2(s, s) * 1.08), GameTheme.g("shine", 0.13), 16)
		GiftArt.draw(self, Gifts.kind(id), c, s, _shelf_have.has(id))


## Вкладка «Инструменты» (T-98): две карточки — собрать из деталей или купить.
var tool_rects := {}


func _build_tools(y: float, pr: Rect2) -> void:
	tool_rects = {}
	var gap := 16.0
	var h := minf((size.y - 14.0 - 88.0 - 20.0 - y - gap) / Tools.KINDS.size(), 320.0)
	for k in Tools.KINDS.size():
		var kind: String = Tools.KINDS[k]
		var r := Rect2(pr.position.x, y + k * (h + gap), pr.size.x, h)
		tool_rects[kind] = r
		var bw := (r.size.x - 16.0 * 3) / 2.0
		var make := _button(_t("tool_make", {"n": Tools.PARTS[kind]}), _tool_get.bind(kind, false), game.parts >= int(Tools.PARTS[kind]))
		var buy := _button(OrderTexts.money(int(Tools.PRICE[kind])), _tool_get.bind(kind, true))
		make.position = Vector2(r.position.x + 16, r.end.y - 84 - 14)
		make.size = Vector2(bw, 84)
		buy.position = Vector2(make.position.x + bw + 16, make.position.y)
		buy.size = make.size


func _tool_get(kind: String, coins: bool) -> void:
	game.get_tool(kind, coins)
	_rebuild()


func _draw_tools(font: Font) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	var pr := _shop_preview_rect()
	_round(pr.grow(4), GameTheme.g("outline"), 20)
	_round(pr, GameTheme.g("glass_dark"), 16)
	ToolArt.gear(self, pr.position + Vector2(112, pr.size.y / 2.0), 62.0, t)
	draw_string(font, pr.position + Vector2(216, 82), _t("parts_have", {"n": int(game.parts)}), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 236, 40, PixelArt.C["text"])
	draw_multiline_string(font, pr.position + Vector2(216, 124), _t("parts_hint"), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 236, 24, 3, PixelArt.C["text_dim"])
	for kind in tool_rects:
		var r: Rect2 = tool_rects[kind]
		_round(r.grow(3), GameTheme.g("outline"), 20)
		_round(r, GameTheme.g("glass_dark"), 17)
		var art := r.size.y - 112.0
		ToolArt.draw(self, kind, r.position + Vector2(92, 12 + art / 2.0), minf(art, 150.0), t)
		var x := r.position.x + 186.0
		var w := r.size.x - 186.0 - 20.0
		var have := _t("tool_have", {"n": int(game.tools[kind])})
		var hw := font.get_string_size(have, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(font, Vector2(x, r.position.y + 46), _t("tool_" + kind), HORIZONTAL_ALIGNMENT_LEFT, w - hw - 12, 30, PixelArt.C["text"])
		draw_string(font, Vector2(x + w - hw, r.position.y + 46), have, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GameTheme.c("gold") if int(game.tools[kind]) > 0 else PixelArt.C["text_dim"])
		draw_multiline_string(font, Vector2(x, r.position.y + 84), _t("tool_%s_text" % kind), HORIZONTAL_ALIGNMENT_LEFT, w, 22, int((art - 60.0) / 28.0), PixelArt.C["text_dim"])


func _draw_shop(font: Font) -> void:
	if shop_tab == "tool":
		_draw_tools(font)
		return
	if shop_tab == "gift":
		_draw_shelf(font)
		return
	var names: Dictionary = game.texts.data["ui"]["items"]
	var pr := _shop_preview_rect()
	_round(pr.grow(4), GameTheme.g("outline"), 20)
	_round(pr, GameTheme.b(0, _shop_look("board")), 16)
	_draw_shop_sample(pr.position + Vector2(6, 6), (pr.size.x - 12.0) / 6.0, SHOP_SAMPLE, _shop_look("pipe"), _shop_look("water"), _shop_look("board"))
	for k in _tiles.size():
		var b := _tiles[k]
		var id: String = _shop_ids[k]
		var kind := Shop.kind(id)
		var r := Rect2(b.position, b.size)
		var sel: bool = game.look.get(kind, "steel") == id
		var have: bool = game.owned.has(id)
		var tried: bool = shop_try.get(kind, "") == id
		_round(r, GameTheme.c("gold") if sel else (GameTheme.c("light", 0.9) if tried else (GameTheme.c("success") if have else GameTheme.c("locked"))), 18)
		_round(r.grow(-4), GameTheme.g("glass_dark"), 15)
		# образец — на том фоне, на котором игрок и увидит трубу
		var win := Rect2(r.position + Vector2(8, 8), Vector2(r.size.x - 16, r.size.y - 76))
		var board: String = id if kind == "board" else String(game.look.get("board", "steel"))
		_round(win, GameTheme.b(0, board), 11)
		var n := 3 if kind == "board" else 2
		var ps := minf(win.size.y - 4.0, (win.size.x - 4.0) / n)
		var row := [[0b1010, 1, 0b0010], [0b1100, 0, 0]] if kind == "pipe" else [[0b1010, 1, 0b0010], [0b1010, 1, 0b0010]]
		if n == 3:
			row.append([0b1100, 0, 0])
		var mat: String = id if kind == "pipe" else String(game.look["pipe"])
		var wat: String = id if kind == "water" else String(game.look["water"])
		_draw_shop_sample(win.get_center() - Vector2(n, 1) * ps / 2.0, ps, [row], mat, wat, board)
		var plain: bool = have and not sel and Shop.price(id) == 0  # бесплатное: «куплено» не пишем
		draw_string(font, r.position + Vector2(8, r.size.y - (26 if plain else 40)), names[id], HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, 22, PixelArt.C["text"])
		var label := _t("shop_selected") if sel else (_t("shop_owned") if have else ((_t("shop_by_gifts") if id == Gifts.PRIZE else _t("shop_egg")) if Shop.secret(id) else OrderTexts.money(Shop.price(id))))
		if plain:
			label = ""
		var col := GameTheme.c("gold") if sel else (GameTheme.c("success") if have else (PixelArt.C["text"] if game.money >= Shop.price(id) else GameTheme.c("short")))
		draw_string(font, r.position + Vector2(8, r.size.y - 13), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16, 22, col)


## Вызов другу (T-40): новый вызов или код друга.
var code_edit: LineEdit


func _build_challenge() -> void:
	var neu := _button(_t("challenge_new"), func(): game.new_challenge(), true)
	code_edit = LineEdit.new()
	code_edit.placeholder_text = _t("challenge_hint")
	code_edit.add_theme_font_size_override("font_size", 32)
	code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var es := StyleBoxFlat.new()
	es.bg_color = GameTheme.c("paper_light")
	es.set_corner_radius_all(26)
	es.set_border_width_all(4)
	es.border_color = GameTheme.c("edge")
	es.content_margin_left = 16
	es.content_margin_right = 16
	for k in ["normal", "focus", "read_only"]:
		code_edit.add_theme_stylebox_override(k, es)
	code_edit.add_theme_color_override("font_color", GameTheme.c("edge"))
	code_edit.add_theme_color_override("font_placeholder_color", GameTheme.c("field_hint"))
	code_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	code_edit.text_submitted.connect(func(t): game.play_challenge(t))
	add_child(code_edit)
	_extras.append(code_edit)
	var play := _button(_t("challenge_play"), func(): game.play_challenge(code_edit.text))
	var back := _button(_t("btn_back"), func(): open("home"))
	_stack([neu, play, back])
	# поле кода — над кнопкой «Играть по коду»
	code_edit.size = Vector2(size.x - 32, 90)
	code_edit.position = Vector2(16, play.position.y - 106)
	neu.position.y = code_edit.position.y - 126
	if game.pgs != null and game.pgs.has_week_board():  # T-100: живые игроки
		var tb := _button(_t("week_board" if game.pgs.signed_in else "pgs_sign_in"), func(): game.pgs.show_week())
		tb.position = Vector2(neu.position.x, neu.position.y - 102)
		tb.size = neu.size


## Гонка на время (T-104): разряд и рейтинг, лестница соперников, кнопки.
func _build_race() -> void:
	var stack := [[_button(_t("race_bot"), func(): game.new_race(true), true), _button(_t("race_five"), func(): game.new_five(), true)],
		[_button(_t("race_invite"), func(): game.new_race(false)), _button(_t("race_code"), func(): open("challenge"))]]
	if game.pgs != null and game.pgs.has_rating_board():
		stack.append(_button(_t("race_board" if game.pgs.signed_in else "pgs_sign_in"), func(): game.pgs.show_rating()))
	stack.append(_button(_t("btn_back"), func(): open("home")))
	_stack(stack)


func _draw_race(font: Font) -> void:
	var r: Dictionary = game.race
	var rating := int(r["r"])
	var names: Array = game.texts.ui_list("race_ranks")
	var k := Race.rank(rating)
	var pr := Rect2(20, 140, size.x - 40, 220)
	_round(pr.grow(4), GameTheme.g("outline"), 20)
	_round(pr, GameTheme.g("glass_dark"), 16)
	draw_string(font, pr.position + Vector2(28, 54), names[k], HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 240, 36, GameTheme.c("gold"))
	draw_string(font, pr.position + Vector2(28, 98), _t("race_score", {"w": int(r["w"]), "n": int(r["n"])}), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 240, 24, PixelArt.C["text_dim"])
	draw_string(font, pr.position + Vector2(28, 72), str(rating), HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x - 56, 60, PixelArt.C["text"])
	draw_string(font, pr.position + Vector2(28, 102), _t("race_row_rating"), HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x - 56, 22, PixelArt.C["text_dim"])
	var bar := Rect2(pr.position + Vector2(28, 134), Vector2(pr.size.x - 56, 22))
	_round(bar.grow(3), GameTheme.g("outline"), 13)
	_round(bar, GameTheme.g("glass"), 10)
	var part := Race.rank_part(rating)
	if part > 0.02:
		_round(Rect2(bar.position, Vector2(maxf(bar.size.x * part, 20.0), bar.size.y)), GameTheme.kit("primary", 0), 10)
	var next := _t("race_top") if k + 1 >= names.size() else _t("race_next", {"rank": names[k + 1], "d": int(Race.RANKS[k + 1]) - rating})
	draw_string(font, pr.position + Vector2(28, 194), next, HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 56, 24, PixelArt.C["text"])
	# лестница: кого уже перерос — с зелёной рамкой
	var y := pr.end.y + 48.0
	draw_string(font, Vector2(24, y), _t("race_ladder"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 24, PixelArt.C["text_dim"])
	var bots: Array = game.texts.ui_list("race_bots")
	var w := (size.x - 40.0) / 4.0
	for i in Race.BOTS.size():
		var c := Vector2(20.0 + (i % 4 + 0.5) * w, y + 76.0 + (i / 4) * 172.0)
		var over := rating >= int(Race.BOTS[i][1])
		draw_circle(c, 52.0, GameTheme.c("success") if over else GameTheme.g("outline"))
		Face.draw(self, c, 46, Race.BOTS[i][0], "upset" if over else "calm", Time.get_ticks_msec() / 1000.0, GameTheme.g("tile_b").lightened(0.35), GameTheme.g("outline"))
		draw_string(font, Vector2(c.x - w / 2.0, c.y + 78), bots[i], HORIZONTAL_ALIGNMENT_CENTER, w, 22, PixelArt.C["text"])
		draw_string(font, Vector2(c.x - w / 2.0, c.y + 102), str(Race.BOTS[i][1]), HORIZONTAL_ALIGNMENT_CENTER, w, 20, GameTheme.c("success") if over else PixelArt.C["text_dim"])
	if size.y >= 1180.0 and not (game.pgs != null and game.pgs.has_rating_board()):
		draw_multiline_string(font, Vector2(24, y + 384), _t("race_hint"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 48, 22, 2, PixelArt.C["text_dim"])


func _build_settings() -> void:
	var s: Dictionary = game.settings
	var lang := _button(_t("set_lang", {"v": _t("lang_name")}), func(): open("lang"))
	var snd := _button(_t("set_sound", {"v": _t("on" if s["sound"] else "off")}), func(): _toggle("sound"))
	var vib := _button(_t("set_vibration", {"v": _t("on" if s["vibration"] else "off")}), func(): _toggle("vibration"))
	var hand := _button(_t("set_hand", {"v": _t("hand_left" if s["left_hand"] else "hand_right")}), func(): _toggle("left_hand"))
	var scn := _button(_t("set_scenes", {"v": _t("on" if s["scenes"] else "off")}), func(): _toggle("scenes"))
	var num := _button(_t("set_numbers", {"v": _t("on" if s["numbers"] else "off")}), func(): _toggle("numbers"))
	var how := _button(_t("btn_tutorial"), func(): game.start_tutorial())
	var reset := _button(_t("btn_reset_progress"), func(): open("reset"))
	var back := _button(_t("btn_back"), func(): open("home"))
	var learn: Variant = how
	if game.pgs != null and game.pgs.available():  # Play Games — только в сборке из Google Play
		learn = [how, _button(_t("pgs_achievements" if game.pgs.signed_in else "pgs_sign_in"), func(): game.pgs.press())]
	var last: Variant = reset
	if game.ads != null and game.ads.privacy_required:  # Google требует эту кнопку в Европе
		last = [reset, _button(_t("ads_privacy"), func(): game.ads.open_privacy())]
	_stack([lang, [snd, vib], hand, scn, num, learn, last, back])


## «Как играть»: показывается при первом запуске и из настроек.
func _build_howto() -> void:
	var ok := _button(_t("btn_ok"), _howto_done, true)
	_stack([ok])


func _howto_done() -> void:
	var first: bool = not game.settings.get("seen_howto", false)
	game.settings["seen_howto"] = true
	game.save_progress()
	if first:
		play_requested.emit(game.next_unsolved())
	else:
		open("settings")


func _t(key: String, args: Dictionary = {}) -> String:
	return game.texts.ui(key, args)


## Выбор языка списком (1.0.13, просьба владельца): языков стало четыре, по кругу неудобно.
## Каждый язык подписан на самом себе; текущий — с галочкой и подсвечен.
var lang_buttons: Array[Button] = []


func _build_lang() -> void:
	lang_buttons.clear()
	var rows := []
	# «Как в телефоне» — язык системы, а незнакомый — английский. Так и при первом запуске;
	# пункт нужен, чтобы вернуться к этому после ручного выбора (1.0.13)
	var chosen := String(game.settings["lang"])
	var auto := _button(("✓ " if chosen == "" else "") + _t("lang_auto"), _pick_lang.bind(""), chosen == "")
	auto.set_meta("lang", "")
	lang_buttons.append(auto)
	rows.append(auto)
	for l in OrderTexts.LANGS:
		var own: String = OrderTexts.new(l).ui("lang_name")
		var cur: bool = l == chosen
		var b := _button(("✓ " if cur else "") + own, _pick_lang.bind(l), cur)
		b.set_meta("lang", l)
		lang_buttons.append(b)
		rows.append(b)
	rows.append(_button(_t("btn_back"), func(): open("settings")))
	_stack(rows)


func _pick_lang(l: String) -> void:
	if l != String(game.settings["lang"]):
		game.set_lang(l)
		game.save_progress()
		settings_changed.emit()
	open("settings")


func _toggle(key: String) -> void:
	game.settings[key] = not game.settings[key]
	game.apply_settings()
	game.save_progress()
	settings_changed.emit()
	_rebuild()


## T-63: сброс — отдельное окно с объяснением и двумя кнопками (вместо второго нажатия).
func _build_reset() -> void:
	var cancel := _button(_t("btn_cancel"), func(): open("settings"), true)
	var ok := _button(_t("btn_reset_do"), _reset, false, "restart")
	_stack([[cancel, ok]])


func _reset() -> void:
	game.reset_progress()
	open("start")  # T-96: можно начать в другом городе


func _draw() -> void:
	draw_rect(Rect2(Vector2(0, -position.y), size + Vector2(0, position.y)), GameTheme.g("field"))  # фон и под вырезом камеры
	if game == null:
		return
	var font := get_theme_default_font()
	match screen:
		"home":
			CityView.draw(self, home_city_rect, game.shown_city(), Time.get_ticks_msec() / 1000.0)
			if home_map != null:  # T-99: чем меньше домов с водой, тем темнее город
				draw_rect(home_city_rect, GameTheme.g("field", 0.5 * (1.0 - city_water())))
			_draw_title(font)
			if _winter_on():
				_draw_snow()
		"winter_orders":
			_draw_winter(font)
		"orders":
			var cd := 0
			for i in _tile_idx:
				if game.done.has(i):
					cd += 1
			_draw_header(font, _t("chapter_title", {"n": chapter - city_chapters().x + 1, "name": game.chapter_name(chapter)}), _t("chapter_sub", {"d": cd}))
			_draw_pipeline()
			_draw_tiles(font)
			_draw_chapter_drops()
		"settings":
			_draw_header(font, _t("btn_settings"), "")
			_draw_settings_card(font)
		"reset":
			_draw_wallet(font)
			draw_multiline_string(font, Vector2(32, 150), _t("reset_title"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 48, 2, PixelArt.C["text"])
			draw_multiline_string(font, Vector2(32, 290), _t("reset_text"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 32, 4, PixelArt.C["text_dim"])
		"howto":
			_draw_howto(font)
		"challenge":
			_draw_header(font, _t("challenge_title"), "")
			draw_multiline_string(font, Vector2(32, 170), _t("challenge_sub"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 30, 3, PixelArt.C["text_dim"])
			if game.pgs != null and game.pgs.has_week_board():
				var pts := Week.points(game.week, Week.now_id())
				draw_string(font, Vector2(32, 330), _t("week_points", {"n": pts}), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 40, GameTheme.c("gold"))
				draw_multiline_string(font, Vector2(32, 372), _t("week_hint"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 24, 3, PixelArt.C["text_dim"])
		"shop":
			_draw_header(font, _t("btn_shop"), "")
			_draw_wallet(font)
			_draw_shop(font)
		"lang":
			_draw_header(font, _t("lang_title"), "")
		"start":
			draw_string(font, Vector2(32, 92), _t("start_title"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 48, PixelArt.C["text"])
			draw_multiline_string(font, Vector2(32, 134), _t("start_sub"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 24, 2, PixelArt.C["text_dim"])
		"map":
			var cr := city_chapters()  # счёт — как на главной: по текущему городу
			_draw_header(font, _t("map_title"), _t("map_sub", {"city": _t("city_" + game.shown_city()), "k": Districts.owned(game.done, cr.x, cr.y).size(), "n": cr.y - cr.x}))
			draw_multiline_string(font, Vector2(32, 172), _t("map_hint", {"n": Districts.NEED}), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 20, 2, PixelArt.C["text_dim"])
		"race":
			_draw_header(font, _t("race_title"), "")
			_draw_race(font)
		"story":
			_draw_header(font, _t("btn_story"), "")
			_draw_story(font)
		"tour":
			_draw_header(font, _t("tour_title"), "")
			_draw_wallet(font)


func _draw_header(font: Font, title: String, sub: String) -> void:
	# длинное название главы не налезает на кошелёк: шрифт уменьшается до 36
	# 48, длинное название уменьшается до 34 и не налезает на кошелёк
	var fs := 48
	var room := size.x - 32.0 - 190.0
	while fs > 34 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 2
	draw_string(font, Vector2(32, 92), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PixelArt.C["text"])
	if sub != "":
		draw_string(font, Vector2(32, 136), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, PixelArt.C["text_dim"])
	_draw_wallet(font)


func _draw_wallet(font: Font) -> void:
	var txt := "%d" % int(game.money)  # монета нарисована слева
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	draw_texture_rect(Themes.small("coin"), Rect2(size.x - w - 76, 40, 32, 32), false)
	draw_string(font, Vector2(size.x - w - 32, 68), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, PixelArt.C["text"])


## Заголовок «ДАВЛЕНИЕ» и подпись «мастер по вызову» (T-63: без трубы — как в макете).
## Пасхалка «Мастер»: 7 касаний по заголовку — секретный заказ.
## После третьего касания заголовок «наливается водой» — намёк, что тут что-то есть.
var _gauge_taps := 0


## Базовая линия заголовка.
## Настройки: пустой верх занимает карточка мастера — название игры и итог работы.
func _draw_settings_card(font: Font) -> void:
	var top := 130.0
	var bottom := size.y - 7 * (88.0 + 14.0) - 14.0 - 24.0
	if bottom - top < 200.0:
		return
	var c := Vector2(size.x / 2.0, (top + bottom) / 2.0)
	var title := _t("app_title")
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
	draw_string(font, Vector2(c.x - tw / 2 + 4, c.y - 36 + 4), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, PixelArt.C["pipe_dark"])
	draw_string(font, Vector2(c.x - tw / 2, c.y - 36), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, PixelArt.C["copper_ui"])
	var sub := _t("app_subtitle")
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(font, Vector2(c.x - sw / 2, c.y + 4), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, PixelArt.C["text_dim"])
	var stars := 0
	for k in game.done:
		stars += int(game.done[k])
	var st := _t("settings_stats", {"d": game.done.size(), "n": game.levels.size(), "s": stars})
	var stw := font.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	draw_string(font, Vector2(c.x - stw / 2, c.y + 56), st, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, PixelArt.C["text"])


func _title_y() -> float:
	return 150.0 + size.y * 0.02


## Прямоугольник заголовка — сюда нужно касаться для пасхалки.
func gauge_rect() -> Rect2:
	var font := get_theme_default_font()
	var tw := font.get_string_size(_t("app_title"), HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
	return Rect2((size.x - tw) / 2.0, _title_y() - 64.0, tw, 76.0)


func _gui_input(e: InputEvent) -> void:
	if screen != "home":
		return
	var pressed: bool = (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed)
	if pressed and gauge_rect().grow(16).has_point(e.position):
		_gauge_taps += 1
		game.play("plink")
		queue_redraw()
		if _gauge_taps >= 7:
			_gauge_taps = 0
			game.play_secret()


func _draw_title(font: Font) -> void:
	_draw_wallet(font)
	var title := _t("app_title")
	var fs := 72
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ty := _title_y()
	var col: Color = PixelArt.C["copper_ui"] if _gauge_taps < 3 else PixelArt.water_color(1.0)
	draw_string(font, Vector2((size.x - tw) / 2 + 4, ty + 4), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PixelArt.C["pipe_dark"])
	draw_string(font, Vector2((size.x - tw) / 2, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	var sub := _t("app_subtitle")
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	draw_string(font, Vector2((size.x - sw) / 2, ty + 44), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, PixelArt.C["text_dim"])
	_draw_icon_captions(font)


func _mini_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(ang), sin(ang)) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, col)


func _round(r: Rect2, c: Color, radius: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 8
	sb.anti_aliasing = true
	sb.draw(get_canvas_item(), r)


## Плитки заказов: номер, иконка помещения, отметка ✓ / ★ / замок.
func _draw_tiles(font: Font) -> void:
	for ti in _tiles.size():
		var b := _tiles[ti]
		var i: int = _tile_idx[ti] if ti < _tile_idx.size() else ti
		var r := Rect2(b.position, b.size)
		if i < 0:  # «0 · Обучение»
			_round(r, GameTheme.c("success") if game.settings.get("seen_howto", false) else GameTheme.c("gold"), 18)
			_round(r.grow(-4), GameTheme.c("success_dark"), 15)
			draw_string(font, r.position + Vector2(10, r.size.y - 12), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, GameTheme.c("light"))
			var cap := r.get_center() + Vector2(0, -10)  # шапочка выпускника
			draw_colored_polygon(PackedVector2Array([cap + Vector2(-26, 0), cap + Vector2(0, -12), cap + Vector2(26, 0), cap + Vector2(0, 12)]), GameTheme.c("light"))
			draw_rect(Rect2(cap + Vector2(-14, 4), Vector2(28, 14)), GameTheme.c("light"))
			continue
		var boss: bool = game.levels[i].get("order", {}).has("boss")
		var room: String = game.room_of(i)
		var locked := b.disabled
		var status0: int = game.level_status(i)
		var border := GameTheme.c("gold") if boss else (GameTheme.c("success") if status0 >= 1 else GameTheme.c("locked"))
		# скруглённая плитка: цветная рамка, внутри — цвет помещения (в мультяшном стиле)
		_round(r, border, 18)
		var UiStyle = load("res://game/ui/ui_style.gd")
		# T-60: плитка — стекло, налитое цветом помещения; уровень = звёзды заказа
		var inner := r.grow(-4)
		_round(inner, GameTheme.g("glass_dry") if locked else GameTheme.g("glass_dark"), 15)
		if not locked:
			var lvl := 0.25 + 0.25 * clampf(float(status0), 0.0, 3.0)
			var lr := Rect2(inner.position.x, inner.end.y - inner.size.y * lvl, inner.size.x, inner.size.y * lvl)
			var liq := StyleBoxFlat.new()
			liq.bg_color = Color(UiStyle.room(room), 0.9)
			liq.set_corner_radius_all(15)
			if lvl < 0.95:
				liq.corner_radius_top_left = 4
				liq.corner_radius_top_right = 4
			liq.corner_detail = 8
			liq.anti_aliasing = true
			liq.draw(get_canvas_item(), lr)
			if lvl < 0.95:  # линия воды — блик сверху жидкости
				draw_line(lr.position + Vector2(6, 2), Vector2(lr.end.x - 6, lr.position.y + 2), GameTheme.c("light", 0.45), 3.0)
		var icon_col := GameTheme.c("light", 0.35) if locked else GameTheme.c("light")
		var isz := minf(r.size.x, r.size.y) * 0.5
		draw_texture_rect(Themes.icon(room), Rect2(r.position + Vector2((r.size.x - isz) / 2.0, r.size.y * 0.12), Vector2(isz, isz)), false, icon_col)
		if not locked and status0 == 0:  # текущий заказ «дышит»: ободок воды и пузырьки
			var t := Time.get_ticks_msec() / 1000.0
			var pulse := 0.5 + 0.5 * sin(t * 3.2)
			var ring := StyleBoxFlat.new()
			ring.bg_color = GameTheme.c("shade", 0.0)
			ring.border_color = Color(PixelArt.water_color(1.0), 0.35 + 0.45 * pulse)
			ring.set_border_width_all(4)
			ring.set_corner_radius_all(22)
			ring.anti_aliasing = true
			ring.draw(get_canvas_item(), r.grow(5.0 + 4.0 * pulse))
			for bi in 4:
				var ph := fmod(t * 0.6 + bi * 0.27, 1.0)
				var bp := Vector2(r.position.x + r.size.x * (0.2 + 0.2 * bi), r.end.y - 10.0 - ph * r.size.y * 0.35)
				draw_circle(bp, 3.0 + bi % 2, GameTheme.c("light", 0.5 * (1.0 - ph)))
		if boss:  # золотой вентиль босса: золотой — найден, серый — ещё нет
			var vc := Vector2(r.end.x - 40.0, r.get_center().y)
			var found: bool = game.valves.has(int(game.levels[i]["order"]["boss"]))
			var vcol := GameTheme.c("gold") if found else GameTheme.c("light", 0.25)
			draw_circle(vc, 20.0, GameTheme.g("outline"))
			draw_arc(vc, 14.0, 0.0, TAU, 24, vcol, 5.0, true)
			for sp in 4:
				var ang := sp * PI / 2.0 + PI / 4.0
				draw_line(vc, vc + Vector2(cos(ang), sin(ang)) * 14.0, vcol, 4.0)
			draw_circle(vc, 5.0, vcol)
		if boss:  # корона босса
			var cx := r.position + Vector2(r.size.x / 2, -2)
			draw_colored_polygon(PackedVector2Array([cx + Vector2(-18, 8), cx + Vector2(-18, -6), cx + Vector2(-9, 2), cx + Vector2(0, -10), cx + Vector2(9, 2), cx + Vector2(18, -6), cx + Vector2(18, 8)]), GameTheme.c("gold"))
		var num := str(i + 1)
		draw_string(font, r.position + Vector2(10, r.size.y - 12), num, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, PixelArt.C["text"] if not locked else PixelArt.C["text_dim"])
		var status: int = game.level_status(i)
		if status >= 1:  # звёзды заказа: 1–3
			for si in 3:
				var sc := r.position + Vector2(r.size.x - 14 - (2 - si) * 18, 16)
				_mini_star(sc, 8.0, GameTheme.c("star") if si < status else GameTheme.c("shade", 0.3))
		elif locked:
			draw_rect(Rect2(r.position + Vector2(r.size.x - 34, r.size.y - 36), Vector2(20, 16)), PixelArt.C["text_dim"])
			draw_arc(r.position + Vector2(r.size.x - 24, r.size.y - 38), 7, PI, TAU, 8, PixelArt.C["text_dim"], 3)


## T-69: стеклянные трубы между плитками главы. Мокрые — до плитки после последнего
## выполненного заказа; новые мокрые заливаются по очереди (вода «дотекает»).
func _draw_pipeline() -> void:
	if _tiles.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	var water := PixelArt.water_color(0.85, String(game.look.get("water", "")))
	var wet := wet_segments()
	# вход главы: короткая труба сверху в первую плитку — вода приходит, если глава открыта
	var f := Rect2(_tiles[0].position, _tiles[0].size)
	_glass_seg(f.get_center() - Vector2(0, f.size.y / 2.0 + 34.0), f.get_center(), 0.0 if _tiles[0].disabled else 1.0, water, now)
	for k in range(_tiles.size() - 1):
		var a := Rect2(_tiles[k].position, _tiles[k].size)
		var b := Rect2(_tiles[k + 1].position, _tiles[k + 1].size)
		var pa := a.get_center()
		var pb := b.get_center()
		if b.size.x > b.size.y * 1.5:  # широкая плитка босса: труба падает прямо вниз
			pb = Vector2(pa.x, b.get_center().y)
		var amt := 0.0
		if k < _flow_from:
			amt = 1.0
		elif k < wet:
			amt = clampf((now - _flow_t0) / FLOW_SEG - float(k - _flow_from), 0.0, 1.0)
		_glass_seg(pa, pb, amt, water, now)


## Стеклянная труба от a до b: контур, стекло, вода (доля amt — от a), бегущие блики, хомуты.
func _glass_seg(a: Vector2, b: Vector2, amt: float, water: Color, t: float) -> void:
	var w := 30.0
	var dir := (b - a).normalized()
	var nrm := Vector2(-dir.y, dir.x)
	draw_line(a, b, GameTheme.g("outline"), w + 10.0)
	draw_line(a, b, GameTheme.g("glass") if amt > 0.0 else GameTheme.g("glass_dry"), w)
	if amt > 0.0:
		var e := a.lerp(b, amt)
		draw_line(a, e, water, w * 0.62)
		var len := a.distance_to(e)
		var off := fmod(t * 60.0, 28.0)
		var d := off
		while d + 10.0 < len:  # блики бегут по течению
			draw_line(a + dir * d, a + dir * (d + 10.0), GameTheme.c("light", 0.55), 3.0)
			d += 28.0
		if amt < 1.0:  # фронт воды — пузырёк
			draw_circle(e, w * 0.34, water.lightened(0.25))
	draw_line(a + nrm * (w * 0.28), b + nrm * (w * 0.28), GameTheme.g("shine", 0.35), 2.0)
	# медный хомут посередине видимой части трубы (между плитками)
	var c := (a + b) / 2.0
	var p0 := c - nrm * (w / 2.0 + 7.0)
	var p1 := c + nrm * (w / 2.0 + 7.0)
	draw_line(p0, p1, GameTheme.g("outline"), 14.0)
	draw_line(p0, p1, GameTheme.g("copper"), 8.0)
	draw_line(p0 + dir * 2.0, p1 + dir * 2.0, GameTheme.g("copper_hi"), 2.0)


## Капли глав над кнопками: залитая — глава закрыта, обведённая — открытая сейчас.
func _draw_chapter_drops() -> void:
	var cr := city_chapters()
	var n := cr.y - cr.x
	var step := 44.0
	var y := size.y - 14.0 - 88.0 - 34.0
	var x0 := size.x / 2.0 - step * (n - 1) / 2.0
	var water := PixelArt.water_color(0.85, String(game.look.get("water", "")))
	for c in range(cr.x, cr.y):
		var p := Vector2(x0 + (c - cr.x) * step, y)
		var pts := PackedVector2Array()
		for a in 24:  # капля: круг с острием вверх
			var ang := TAU * a / 24.0
			var rr := 11.0
			var q := p + Vector2(cos(ang), sin(ang)) * rr
			if sin(ang) < -0.6:
				q = q.lerp(p + Vector2(0, -20), (-sin(ang) - 0.6) / 0.4)
			pts.append(q)
		var outline := PackedVector2Array(pts)
		outline.append(pts[0])
		draw_colored_polygon(pts, water if chapter_complete(c) else GameTheme.g("glass_dry"))
		draw_polyline(outline, GameTheme.c("light") if c == chapter else GameTheme.g("outline"), 4.0 if c == chapter else 3.0, true)


## Картинки к пяти правилам; тексты — ui.howto в файле языка.
const HOWTO_PICS := ["tank_pipe_gauge", "corner", "gauge", "drop", "star"]


func _draw_howto(font: Font) -> void:
	draw_string(font, Vector2(32, 90), _t("btn_howto"), HORIZONTAL_ALIGNMENT_LEFT, -1, 56, PixelArt.C["text"])
	var y := 150.0
	var row := 150.0
	var lines: Array = game.texts.ui_list("howto")
	for k in HOWTO_PICS.size():
		var pic: String = HOWTO_PICS[k]
		var r := Rect2(32, y + 10, 96, 96)
		match pic:
			"tank_pipe_gauge":
				var s3 := 48.0
				var rr := Rect2(24, y + 34, s3, s3)
				draw_texture_rect(PixelArt.pipe(0b0010), rr, false)
				draw_texture_rect(PixelArt.channel(0b0010), rr, false, PixelArt.water_color(1.0))
				draw_texture_rect(PixelArt.tank(), rr, false)
				rr.position.x += s3
				GlassPipe.draw(self, rr.get_center(), s3, 0b1010, 1.0, PixelArt.water_color(0.7), 0b0010)
				rr.position.x += s3
				Gauge.draw(self, rr.get_center(), s3, "ok", 0.8)
			"corner":
				GlassPipe.draw(self, r.get_center(), r.size.x, 0b0110, 1.0, PixelArt.water_color(0.5), 0b0100)
			"gauge":
				Gauge.draw(self, r.get_center(), r.size.x, "ok", 0.8)
			"drop":
				GlassPipe.draw(self, r.get_center(), r.size.x, 0b0101, 0.0, PixelArt.water_color(0.5))
				draw_texture_rect(PixelArt.drop(), Rect2(r.get_center() + Vector2(-12, -64), Vector2(24, 30)), false)
			"star":
				draw_texture_rect(Themes.small("star"), Rect2(r.position + Vector2(16, 16), Vector2(64, 64)), false)
		var tx := 176.0 if pic != "tank_pipe_gauge" else 176.0
		draw_multiline_string(font, Vector2(tx, y + 50), String(lines[k]), HORIZONTAL_ALIGNMENT_LEFT, size.x - tx - 32, 28, 3, PixelArt.C["text"])
		y += row


## ---------- Карта районов (T-99, 1.1.0) ----------

var map_tiles: Array[Button] = []
const MAP_COLS := 3


## Доля домов текущего города, куда вернулась вода.
func city_water() -> float:
	var sp: Vector2i = game.shown_span()
	var n := 0
	for i in range(sp.x, sp.y):
		if game.done.has(i):
			n += 1
	return float(n) / maxf(1.0, sp.y - sp.x)


## Полоска на картинке города: сколько районов твоих. С неё игрок узнаёт про карту.
func _draw_map_banner(b: Button) -> void:
	if not is_instance_valid(b):
		return
	var font := get_theme_default_font()
	var cr := city_chapters()
	var txt := _t("map_banner", {"k": Districts.owned(game.done, cr.x, cr.y).size(), "n": cr.y - cr.x}) + "  ›"
	var fs := 26
	while fs > 18 and font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > b.size.x - 120.0:
		fs -= 1
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 88.0
	var r := Rect2((b.size.x - w) / 2.0, b.size.y - 62.0, w, 50.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = GameTheme.g("glass_dark", 0.94)
	sb.border_color = GameTheme.g("copper")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(25)
	sb.anti_aliasing = true
	b.draw_style_box(sb, r)
	b.draw_texture_rect(_ui_icon("map", PixelArt.C["text"]), Rect2(r.position + Vector2(18, 9), Vector2(32, 32)), false)
	b.draw_string(font, r.position + Vector2(62, 34), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PixelArt.C["text"])


func _build_map() -> void:
	map_tiles.clear()
	var n: int = game.levels.size() / 10
	var pad := 20.0
	var gap := 14.0
	var top := 214.0
	var rows := ceili(n / float(MAP_COLS))
	var w := floorf((size.x - 2 * pad - gap * (MAP_COLS - 1)) / MAP_COLS)
	var h := minf(w * 1.2, (size.y - 14.0 - 88.0 - 16.0 - top - gap * (rows - 1)) / rows)
	for ch in n:
		var b := _button("", _map_tap.bind(ch), false, "card")
		b.position = Vector2(pad + (ch % MAP_COLS) * (w + gap), top + (ch / MAP_COLS) * (h + gap))
		b.size = Vector2(w, h)
		b.clip_contents = true
		b.set_meta("no_clamps", true)
		b.draw.connect(_draw_district.bind(b, ch))
		map_tiles.append(b)
	_stack([[_button(_t("btn_story"), func(): open("story")), _button(_t("btn_back"), func(): open("home"))]])


## Район открытого города — его заказы; закрытого — карта тура, где продаётся билет.
func _map_tap(ch: int) -> void:
	var id := Tour.city_of(ch * 10)
	if not game.has_ticket(id):
		open("tour")
		return
	game.set_city(id)
	chapter = ch
	open("orders")


## История (T-101): всё, что уже узнал; дальше — сколько районов до продолжения.
func _draw_story(font: Font) -> void:
	var lines: Array = game.texts.ui_list("story")
	var open_n := mini(game.story_open(), lines.size())
	var y := 150.0
	var w := size.x - 64.0 - 52.0
	var room := size.y - 120.0 - y
	draw_multiline_string(font, Vector2(32, y + 24), _t("story_start"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 24, 4, PixelArt.C["text"])
	y += font.get_multiline_string_size(_t("story_start"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 64, 24).y + 26.0
	var fs := 24
	while fs > 16 and _story_height(font, lines, w, fs) > room - (y - 150.0):  # на всех языках должно влезть целиком
		fs -= 1
	for k in lines.size():
		var known: bool = k < open_n
		var txt: String = lines[k] if known else (_t("story_next") if k == open_n else "")
		if txt == "":
			break
		var h := font.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
		draw_circle(Vector2(48, y + fs * 0.62), 19, GameTheme.g("outline"))
		draw_circle(Vector2(48, y + fs * 0.62), 16, GameTheme.g("copper") if known else GameTheme.g("glass"))
		draw_string(font, Vector2(28, y + fs * 0.62 + 7), str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, 40, 20, PixelArt.C["text"])
		draw_multiline_string(font, Vector2(84, y + fs * 0.92), txt, HORIZONTAL_ALIGNMENT_LEFT, w, fs, -1, PixelArt.C["text"] if known else PixelArt.C["text_dim"])
		y += h + 14.0


static func _story_height(font: Font, lines: Array, w: float, fs: int) -> float:
	var h := 0.0
	for t in lines:
		h += font.get_multiline_string_size(String(t), HORIZONTAL_ALIGNMENT_LEFT, w, fs).y + 14.0
	return h


func _draw_district(b: Button, ch: int) -> void:
	if not is_instance_valid(b):
		return
	var font := get_theme_default_font()
	var w := b.size.x
	var h := b.size.y
	var foot := 66.0
	var ph := h - foot
	var open_city: bool = game.has_ticket(Tour.city_of(ch * 10))
	var mine: bool = Districts.mine(game.done, ch)
	var won := Districts.beaten(game.done, ch)
	# рисунок района из сценок: чем больше домов с водой, тем светлее
	b.draw_rect(Rect2(0, 0, w, ph), GameTheme.g("field").lerp(GameTheme.g("glass"), 0.5))
	var k := minf(w / 560.0, ph / 380.0)
	b.draw_set_transform(Vector2(w / 2.0 + 70.0 * k, ph - 6.0), 0.0, Vector2(k, k))
	SceneArt.district(b, Tour.chapters(game.home, game.levels.size()).x if ch == 0 and game.skinned() else ch, 0.8)  # T-96: первый район — в своём городе
	b.draw_set_transform(Vector2.ZERO)
	var dark := 0.78 * (1.0 - Districts.water(game.done, ch) / 10.0) if open_city else 0.82
	b.draw_rect(Rect2(0, 0, w, ph), GameTheme.g("field", dark))
	b.draw_rect(Rect2(0, ph - 6.0, w, foot + 6.0), GameTheme.g("glass_dark"))
	b.draw_line(Vector2(0, ph - 6.0), Vector2(w, ph - 6.0), GameTheme.g("outline"), 4.0)
	# чей район
	if open_city:
		Face.draw(b, Vector2(34, 34), 24, Face.MASTER if mine else "rauf", "happy" if mine else "calm", 1.0,
			GameTheme.g("tile_b").lightened(0.35), GameTheme.c("success") if mine else GameTheme.c("danger"))
	# название и счёт
	var name: String = game.chapter_name(ch)
	var fs := 22
	while fs > 14 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w - 24:
		fs -= 1
	b.draw_string(font, Vector2(12, ph + 18), name, HORIZONTAL_ALIGNMENT_LEFT, w - 24, fs, PixelArt.C["text"] if open_city else PixelArt.C["text_dim"])
	if mine:
		b.draw_string(font, Vector2(12, ph + 46), _t("map_mine"), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 20, GameTheme.c("success"))
	elif open_city:
		var seg := (w - 24.0 - 5.0 * (Districts.NEED - 1)) / Districts.NEED  # шесть делений до района
		for q in Districts.NEED:
			var r := Rect2(12 + q * (seg + 5.0), ph + 32, seg, 14)
			b.draw_rect(r.grow(2), GameTheme.g("outline"))
			b.draw_rect(r, GameTheme.g("copper") if q < won else GameTheme.g("glass"))
	else:
		b.draw_string(font, Vector2(12, ph + 46), _t("city_" + Tour.city_of(ch * 10)), HORIZONTAL_ALIGNMENT_LEFT, w - 24, 20, PixelArt.C["text_dim"])
	var frame := GameTheme.g("outline")
	if mine:
		frame = GameTheme.c("success")
	elif ch == int(game.next_unsolved()) / 10:
		frame = GameTheme.c("gold")
	b.draw_rect(Rect2(2, 2, w - 4, h - 4), frame, false, 5.0)


## Мировой тур: сетка квадратных плиток-городов (1.0.12, просьба владельца 20.12 — «как грид»).
## В плитке — картинка города (CityView: Пламенные башни, Айя-София, Кремль), снизу название и
## состояние. Тап: открытый город — переезд и его заказы; закрытый — купить билет за монеты
## (если в Баку выполнено достаточно); «скоро» — не нажать.
var tour_cards: Array[Button] = []
const TOUR_COLS := 2


func _build_tour() -> void:
	tour_cards.clear()
	var pad := 32.0
	var gap := 24.0
	var side := floorf((size.x - 2 * pad - gap * (TOUR_COLS - 1)) / TOUR_COLS)
	var top := 150.0
	var rows := ceili(Tour.CITIES.size() / float(TOUR_COLS))
	# три ряда городов: на широком экране (планшет) плитки ниже, чтобы не залезть на «Назад»
	var h := minf(side, (size.y - 14.0 - 88.0 - 16.0 - top - gap * (rows - 1)) / rows)
	for k in Tour.CITIES.size():
		var c: Dictionary = Tour.CITIES[k]
		var id := String(c["id"])
		var b := _button("", _tour_tap.bind(id), false, "card")
		b.position = Vector2(pad + (k % TOUR_COLS) * (side + gap), top + (k / TOUR_COLS) * (h + gap))
		b.size = Vector2(side, h)
		b.set_meta("no_clamps", true)
		b.set_meta("city", id)
		b.disabled = c.get("soon", false) or int(c.get("first", 0)) >= game.levels.size()
		b.draw.connect(_draw_tour_card.bind(b, id))
		tour_cards.append(b)
	_stack([_button(_t("btn_back"), func(): open("home"))])


## T-96: первый экран новой игры — откуда начать. Город языка телефона стоит первым.
func _build_start() -> void:
	tour_cards.clear()
	var pad := 32.0
	var gap := 20.0
	var side := floorf((size.x - 2 * pad - gap * (TOUR_COLS - 1)) / TOUR_COLS)
	var ids := Tour.start_order(game.texts.lang)
	var rows := ceili(ids.size() / float(TOUR_COLS))
	var top := 190.0
	var h := minf(side, (size.y - top - pad - gap * (rows - 1)) / rows)  # низкий экран — плитки ниже, но все видны
	for k in ids.size():
		var id := String(ids[k])
		var b := _button("", _start_tap.bind(id), false, "card")
		b.position = Vector2(pad + (k % TOUR_COLS) * (side + gap), top + (k / TOUR_COLS) * (h + gap))
		b.size = Vector2(side, h)
		b.set_meta("no_clamps", true)
		b.set_meta("city", id)
		b.draw.connect(_draw_start_card.bind(b, id))
		tour_cards.append(b)


func _start_tap(id: String) -> void:
	game.choose_home(id)
	open("home")
	game._maybe_tutorial()


func _draw_start_card(b: Button, id: String) -> void:
	if not is_instance_valid(b):
		return
	var w := b.size.x
	var h := b.size.y
	var pic := Rect2(10, 10, w - 20, h - 70)
	b.draw_rect(pic, GameTheme.c("bg"))
	CityView.draw(b, pic, id, Time.get_ticks_msec() / 1000.0)
	b.draw_rect(pic, GameTheme.g("outline"), false, 3.0)
	b.draw_string(get_theme_default_font(), Vector2(16, h - 22), _t("city_" + id), HORIZONTAL_ALIGNMENT_LEFT, w - 32, 32, PixelArt.C["text"])


func _tour_tap(id: String) -> void:
	match tour_state(id):
		"start":  # первые заказы своего города
			game.set_city("baku")
			chapter = 0
			open("orders")
			return
		"after":
			game.show_toast(_t("tour_after_start", {"city": _t("city_" + String(game.home))}))
			return
	if not game.has_ticket(id):
		var res: String = game.buy_ticket(id)
		if res == "need":
			game.show_toast(_t("tour_need", {"n": Tour.need(id)}))
			return
		if res != "bought":
			return
	game.set_city(id)
	chapter = -1
	open("orders")


## Состояние карточки города: "here" / "open" / "buy" / "need" / "soon",
## а пока не пройдены первые заказы своего города — "start" у него и "after" у Баку.
func tour_state(id: String) -> String:
	var c := Tour.get_city(id)
	if c.get("soon", false) or int(c.get("first", 0)) >= game.levels.size():
		return "soon"
	if game.start_left():  # T-96: игрок ещё в своём городе, Баку — следующая остановка
		if id == String(game.home):
			return "start"
		if id == "baku":
			return "after"
	if game.has_ticket(id):
		return "here" if String(game.city) == id else "open"
	return "buy" if game.baku_done() >= Tour.need(id) else "need"


## Подпись плитки: длинная («Bakü'de 50 siparişten sonra») мельче, а не обрезана.
static func tour_sub_size(font: Font, sub: String, room: float) -> int:
	var fs := 22
	while fs > 15 and font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	return fs


func _draw_tour_card(b: Button, id: String) -> void:
	if not is_instance_valid(b):
		return
	var font := get_theme_default_font()
	var w := b.size.x
	var h := b.size.y
	var st := tour_state(id)
	var dim := st == "soon" or st == "need" or st == "after"
	# картинка города в верхней части плитки
	var pic := Rect2(10, 10, w - 20, h - 96)
	b.draw_rect(pic, GameTheme.c("bg"))
	CityView.draw(b, pic, id, Time.get_ticks_msec() / 1000.0)
	if dim:
		b.draw_rect(pic, GameTheme.c("bg", 0.62))  # закрытый город — в тени
	b.draw_rect(pic, GameTheme.g("outline"), false, 3.0)
	# название и состояние
	var col: Color = PixelArt.C["text_dim"] if dim else PixelArt.C["text"]
	b.draw_string(font, Vector2(16, h - 52), _t("city_" + id), HORIZONTAL_ALIGNMENT_LEFT, w - 32, 32, col)
	var sub := ""
	var sub_col: Color = PixelArt.C["text_dim"]
	match st:
		"here", "open", "start":
			var sp: Vector2i = game.shown_span() if st == "start" else Tour.span(id, game.levels.size())
			var d := 0
			for k in game.done:
				if int(k) >= sp.x and int(k) < sp.y:
					d += 1
			sub = "%s · %d/%d" % [_t("tour_go") if st == "open" else _t("tour_here"), d, sp.y - sp.x]
			sub_col = GameTheme.c("success") if st != "open" else PixelArt.C["text"]
		"buy":
			sub = _t("tour_ticket", {"cost": game.ticket_price(id)}) if game.ticket_price(id) > 0 else _t("tour_home_free")
			sub_col = GameTheme.c("gold")
		"need":
			sub = _t("tour_need", {"n": Tour.need(id)})
		"after":
			sub = _t("tour_after_start", {"city": _t("city_" + String(game.home))})
		"soon":
			sub = _t("tour_soon")
	b.draw_string(font, Vector2(16, h - 18), sub, HORIZONTAL_ALIGNMENT_LEFT, w - 28, tour_sub_size(font, sub, w - 28), sub_col)
	# текущий город — зелёная рамка; закрытый — замочек в углу картинки
	if st == "here" or st == "start":
		b.draw_rect(Rect2(3, 3, w - 6, h - 6), GameTheme.c("success"), false, 5.0)
	if dim:
		var lc: Color = PixelArt.C["text"]
		var cc := Vector2(pic.end.x - 40, pic.position.y + 30)
		b.draw_arc(cc + Vector2(0, -12), 16.0, PI, TAU, 14, lc, 6.0)
		b.draw_line(cc + Vector2(-16, -12), cc + Vector2(-16, 0), lc, 6.0)
		b.draw_line(cc + Vector2(16, -12), cc + Vector2(16, 0), lc, 6.0)
		b.draw_rect(Rect2(cc.x - 26, cc.y, 52, 38), lc)
