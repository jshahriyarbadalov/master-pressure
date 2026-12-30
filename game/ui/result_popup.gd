## Окна по итогам заказа (T-45):
##   «Заказ выполнен!» — звёзды по очереди, монеты летят в кошелёк, сумма считается вверх;
##     кнопки «Ещё раз» и «Дальше» (в заказе дня и вызове — «Поделиться» и «В меню»);
##   «Почти!» — вода дошла, но условие клиента нарушено: что не так и что делать.
extends Control

const PixelArt = preload("res://game/ui/pixel_art.gd")
const GameTheme = preload("res://game/ui/game_theme.gd")
const Themes = preload("res://game/ui/themes.gd")
const UiStyle = preload("res://game/ui/ui_style.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const Face = preload("res://game/ui/face.gd")
const GiftArt = preload("res://game/ui/gift_art.gd")
const ToolArt = preload("res://game/ui/tool_art.gd")
const TOOL_ROW := 168.0  ## строка инструмента в окне ящика (T-103)

signal action(name: String)

var kind := ""          ## "win" / "almost"
var title := ""
var line := ""          ## реплика клиента или что не так
var face := ""          ## лицо клиента над окном (T-61)
var gift := ""          ## рисунок подарка (T-102)
var gift_name := ""
var items := []         ## строки ящика: [{kind, name, have, note}]
var purse := ""         ## сколько у игрока монет и деталей
var good := true         ## итог гонки: победа или нет (T-104)
var bad := false        ## line — про нехватку, красным
var _slots := []        ## место кнопки в строке ящика: [строка, номер, всего] или []
var stars := 0          ## 1–3
var rows := []          ## [[подпись, сумма]] — оплата, премия, ночная смена
var total := 0
var coin_target := Vector2.ZERO  ## куда летят монеты (кошелёк на карточке)
var _t0 := 0.0
var _buttons: Array[Button] = []
var _main  ## для фабрики кнопок


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout_buttons)


## Окно открылось до раскладки экрана (size = 0) — поставить кнопки на место.
func ensure_layout() -> void:
	if _buttons.is_empty():
		return
	var y: float = _buttons[0].position.y
	if y < 0.0 or y + 92.0 > size.y:
		_layout_buttons()


## Кнопки внизу панели. Пересчёт и при смене размера: окно могло открыться
## до раскладки экрана (size = 0), тогда кнопки уезжали за верх экрана.
func _layout_buttons() -> void:
	var n := _buttons.size()
	if n == 0:
		return
	var pr := panel_rect()
	var gap := 14.0
	if kind == "tools":
		for i in n:
			var s: Array = _slots[i]
			if s.is_empty():  # «Закрыть» — внизу во всю ширину
				_buttons[i].position = Vector2(pr.position.x + 20, pr.end.y - 20 - 84)
				_buttons[i].size = Vector2(pr.size.x - 40, 84)
				continue
			var r := tool_row(int(s[0]))
			var room := r.size.x - 170.0 - 16.0
			var w := room if int(s[2]) == 1 else (room - gap) * (0.42 if int(s[1]) == 0 else 0.58)  # цена короче, чем «Собрать»
			_buttons[i].position = Vector2(r.position.x + 170.0 + (0.0 if int(s[1]) == 0 else (room - gap) * 0.42 + gap), r.end.y - 84 - 12)
			for pas in 2:  # крупный шрифт не даёт кнопке сжаться: подогнать и поставить ещё раз
				_buttons[i].size = Vector2(w, 84)
				UiStyle.fit(_buttons[i])
		return
	var bw := (pr.size.x - 40 - gap * (n - 1)) / n
	for i in n:
		_buttons[i].position = Vector2(pr.position.x + 20 + i * (bw + gap), pr.end.y - 20 - 92)
		_buttons[i].size = Vector2(bw, 92)


## Строка инструмента в окне ящика.
func tool_row(i: int) -> Rect2:
	var pr := panel_rect()
	return Rect2(pr.position.x + 16, pr.position.y + 212 + i * (TOOL_ROW + 12), pr.size.x - 32, TOOL_ROW)


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func panel_rect() -> Rect2:
	# высота по содержимому: шапка, звёзды, реплика, строки оплаты, итог, кнопки — без пустоты
	var h := 446.0 + 32.0 * rows.size() if kind == "win" else 400.0
	if kind == "win" and total == 0:
		h -= 44.0  # повтор без оплаты — итога «+0» нет
	if kind == "gift":
		h = 640.0
	elif kind == "race_end":
		h = 380.0 + 36.0 * rows.size()
	elif kind == "tools":
		h = 212.0 + items.size() * (TOOL_ROW + 12.0) + 8.0 + 84.0 + 20.0
	return Rect2(28, size.y - h - 40, size.x - 56, h)


## Иконка кнопки окна по действию.
const ICONS := {"menu": "menu", "again": "restart", "restart": "restart", "next": "next", "winter_next": "next",
	"share": "share", "hint": "hint", "fix": "wrench",
	"race_go": "race", "race_again": "race", "race_menu": "menu", "race_share": "share", "map": "map", "shelf": "shelf", "tool_pump": "pump", "tool_torch": "torch"}


## buttons: [[текст, действие, "primary"|"normal"|"hint"|иконка-цвет]]
func open(k: String, data: Dictionary, buttons: Array) -> void:
	kind = k
	title = data.get("title", "")
	line = data.get("line", "")
	face = String(data.get("face", ""))
	gift = String(data.get("gift", ""))
	gift_name = String(data.get("gift_name", ""))
	items = data.get("tools", [])
	purse = String(data.get("purse", ""))
	bad = bool(data.get("bad", false))
	good = bool(data.get("good", true))
	_slots = buttons.map(func(s): return s.slice(3))
	stars = int(data.get("stars", 0))
	rows = data.get("rows", [])
	total = int(data.get("total", 0))
	coin_target = data.get("coin_target", Vector2(size.x - 60, 40))
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	var n := buttons.size()
	for i in n:
		var spec: Array = buttons[i]
		var b: Button = _main._button(String(spec[0]), func(): action.emit(String(spec[1])))
		b.reparent(self)
		# T-60: как нижняя полоса — иконка с контуром над подписью, у подсказки ценник
		var act := String(spec[1])
		if kind == "tools":  # в строках — только подпись: цена и «Собрать»
			UiStyle.apply(b, String(spec[2]), "", 28)
			_buttons.append(b)
			continue
		_main.dress_icon_button(b, String(ICONS.get(act, "next")), String(spec[2]), 24 if n < 3 else 21)
		# цвет «Меню» / «Ещё раз» берётся по иконке (menu, restart) — как у spec[3]
		_buttons.append(b)
	_layout_buttons()
	visible = true
	_t0 = _now()
	queue_redraw()


func close() -> void:
	visible = false


func _process(_d: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	ensure_layout()
	var t := _now() - _t0
	var a := clampf(t / 0.2, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), GameTheme.c("shade", 0.55 * a))
	# панель «выпрыгивает» снизу
	var pr := panel_rect()
	var k := clampf(t / 0.35, 0.0, 1.0)
	var off := 60.0 * pow(1.0 - k, 3)
	pr.position.y += off
	var shadow := UiStyle.panel("card")
	shadow.bg_color = UiStyle.col("card_shadow")
	shadow.draw(get_canvas_item(), Rect2(pr.position + Vector2(0, 8), pr.size))
	# лицо клиента выглядывает из-за верхнего края окна: рад, недоволен или (босс) ждёт
	if Face.has(face):
		var fk := clampf((t - 0.12) / 0.35, 0.0, 1.0)
		var fc := Vector2(pr.get_center().x, pr.position.y - 48.0 + 90.0 * pow(1.0 - fk, 3))
		Face.draw(self, fc, 68, face, {"win": "happy", "gift": "happy", "race": "calm", "race_end": "upset" if good else "happy", "almost": "upset", "rival": "calm", "district": "upset", "tools": "calm"}.get(kind, "worried"), _now(), GameTheme.g("tile_b").lightened(0.35), GameTheme.g("outline"))
	var panel := UiStyle.panel("card")
	panel.set_border_width_all(4)
	panel.border_color = UiStyle.col("card_border")
	panel.draw(get_canvas_item(), pr)
	var font := get_theme_default_font()
	var ink := UiStyle.col("ink")
	# T-51: шапка окна в цветах кнопок игры — медь (выполнен), кирпич (босс), латунь (почти)
	var head := GameTheme.kit("primary", 0) if kind == "win" or kind == "district" or kind == "gift" or kind == "race" or (kind == "race_end" and good) else (GameTheme.kit("restart", 0) if kind == "boss" or kind == "rival" or kind == "race_end" else GameTheme.kit("hint", 0))
	var band := UiStyle.panel("card")
	band.bg_color = head
	band.corner_radius_bottom_left = 0
	band.corner_radius_bottom_right = 0
	band.draw(get_canvas_item(), Rect2(pr.position + Vector2(4, 4), Vector2(pr.size.x - 8, 76)))
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	draw_string(font, Vector2(pr.get_center().x - tw / 2, pr.position.y + 56), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, GameTheme.c("light"))
	var y := pr.position.y + 110
	if kind == "win":
		# три звезды: заработанные выпрыгивают по очереди
		for i in 3:
			var c := Vector2(pr.get_center().x + (i - 1) * 96, y + 30)
			var st := clampf((t - 0.3 - i * 0.25) / 0.3, 0.0, 1.0)
			var got := i < stars
			var r := 34.0 * (1.0 + 0.4 * sin(st * PI)) if got and st > 0.0 else 34.0
			_star(c, r, GameTheme.c("edge"))
			_star(c, r - 6, GameTheme.c("star") if got and st > 0.0 else GameTheme.c("star_off"))
		y += 90
		draw_multiline_string(font, Vector2(pr.position.x + 30, y), line, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 24, 2, ink)
		y += 64
		_draw_rows(font, pr, y, ink)
		y += 32.0 * rows.size()
		if total == 0:
			return  # «+0» и летящие монеты на повторе не нужны
		var cnt := int(round(total * clampf((t - 0.9) / 0.8, 0.0, 1.0)))
		draw_texture_rect(Themes.small("coin"), Rect2(pr.get_center() + Vector2(-90, y - pr.get_center().y - 4), Vector2(32, 32)), false)
		draw_string(font, Vector2(pr.get_center().x - 50, y + 24), "+%d" % cnt, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, GameTheme.c("success_dark"))
		# монеты летят из итога в кошелёк
		for i in 8:
			var ct := (t - 1.0 - i * 0.08) / 0.6
			if ct > 0.0 and ct < 1.0:
				var from := Vector2(pr.get_center().x, y)
				var mid := (from + coin_target) / 2 + Vector2(80 - i * 20, -120)
				var p := from.lerp(mid, ct).lerp(mid.lerp(coin_target, ct), ct)
				draw_texture_rect(Themes.small("coin"), Rect2(p - Vector2(14, 14), Vector2(28, 28)), false)
	elif kind == "race_end":
		draw_multiline_string(font, Vector2(pr.position.x + 30, y + 10), line, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 26, 2, ink)
		_draw_rows(font, pr, y + 100, ink, 28, 36.0)
	elif kind == "gift":
		var gk := clampf((t - 0.25) / 0.35, 0.0, 1.0)
		var gc := Vector2(pr.get_center().x, y + 100)
		draw_circle(gc, 112.0 * gk, UiStyle.col("card_shadow"))
		if gk > 0.0:
			GiftArt.draw(self, gift, gc, 190.0 * gk * (1.0 + 0.15 * sin(gk * PI)))
		draw_string(font, Vector2(pr.position.x + 30, y + 256), gift_name, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 34, GameTheme.c("gold"))
		draw_multiline_string(font, Vector2(pr.position.x + 30, y + 296), line, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 26, 4, ink)
	elif kind == "tools":
		draw_string(font, Vector2(pr.position.x + 30, y + 10), purse, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 28, GameTheme.c("gold"))
		draw_multiline_string(font, Vector2(pr.position.x + 30, y + 46), line, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 23, 2, GameTheme.c("short") if bad else UiStyle.col("ink_dim"))
		for i in items.size():
			var r := tool_row(i)
			r.position.y += off
			draw_style_box(_row_box(), r)
			ToolArt.draw(self, items[i]["kind"], r.position + Vector2(88, r.size.y / 2.0), 124.0, _now())
			var note := String(items[i]["note"])
			var nw := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			draw_string(font, r.position + Vector2(172, 42), String(items[i]["name"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 190 - nw - 14, 28, ink)
			draw_string(font, Vector2(r.end.x - 18 - nw, r.position.y + 42), note, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, GameTheme.c("gold") if int(items[i]["have"]) > 0 else UiStyle.col("ink_dim"))
	else:
		draw_multiline_string(font, Vector2(pr.position.x + 30, y + 10), line, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 28, 5, ink)


## Строки оплаты и счёта: подпись слева, число справа, у соперника — лицо.
func _draw_rows(font: Font, pr: Rect2, y: float, ink: Color, fs := 24, step := 32.0) -> void:
	for row in rows:
		var rx := pr.position.x + 40
		if row.size() > 2:  # строка с лицом: счёт с соперником (T-97)
			Face.draw(self, Vector2(rx + 14, y - 9), 15, String(row[2]), String(row[3]), _now(), GameTheme.g("tile_b").lightened(0.35), GameTheme.g("outline"))
			rx += 40
		draw_string(font, Vector2(rx, y), String(row[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiStyle.col("ink_dim"))
		var v := OrderTexts.money(int(row[1]), "+") if row[1] is int or row[1] is float else String(row[1])
		draw_string(font, Vector2(pr.position.x + 40, y), v, HORIZONTAL_ALIGNMENT_RIGHT, pr.size.x - 80, fs, ink)
		y += step


func _row_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = GameTheme.g("field")
	sb.border_color = GameTheme.g("outline")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	return sb


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := -PI / 2 + i * PI / 5
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
	draw_colored_polygon(pts, col)
