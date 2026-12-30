## Карточка заказа (T-42): кто звонит, что говорит и список задач с живыми счётчиками.
##   шапка — иконка места, имя, адрес; справа оплата и кошелёк;
##   облачко — реплика клиента (до 3 строк, место под неё постоянное);
##   задачи — «вода на все краны», условие клиента (если есть), премия за повороты.
## У каждой задачи кружок состояния (ждёт / готово / провал) и счётчик справа.
## Фигуры рисуются кодом в _draw, текст — Label.
extends Control

const Themes = preload("res://game/ui/themes.gd")
const GameTheme = preload("res://game/ui/game_theme.gd")
const UiStyle = preload("res://game/ui/ui_style.gd")
const Face = preload("res://game/ui/face.gd")
const Race = preload("res://game/logic/race.gd")
const GiftArt = preload("res://game/ui/gift_art.gd")

const PAPER := Color(GameTheme.C["paper"])
const PAPER_EDGE := Color(GameTheme.C["paper_edge"])
const ROW := Color(GameTheme.C["paper_row"])
const INK := Color(GameTheme.C["ink"])
const INK_DIM := Color(GameTheme.C["ink_dim"])
const BUBBLE := Color(GameTheme.C["paper_light"])
const RED := Color(GameTheme.C["danger"])
const GOLD := Color(GameTheme.C["gold_dark"])
const GREEN := Color(GameTheme.C["success_dark"])

const HEAD_H := 84.0
const BUBBLE_LINES := 3
const LINE_H := 26.0
const ROW_H := 46.0
const ROW_GAP := 8.0

var data := {}  ## см. show_order
var texts = null  ## OrderTexts текущего языка (задаёт main)
var name_l: Label
var place_l: Label
var said_l: Label
var pay_l: Label
var wallet_l: Label
var goal_l: Label    ## задача «вода на все краны»
var goal_cnt: Label
var hard_l: Label    ## условие клиента (коротко)
var meas_l: Label    ## счётчик условия
var bonus_l: Label   ## премия за повороты
var moves_l: Label   ## счётчик поворотов
var status_l: Label  ## совместимость: в релизе не показывается
var hard_lines := 1
var _rows := []      ## [{"label": Label, "cnt": Label, "state": "wait|ok|fail"}]
var _pulse := {}     ## счётчик → время изменения: вспышка вокруг счётчика (≈0,5 с)
var _prev_cnt := {}
var base_y := 0.0    ## где карточка стоит: под вырезом камеры (задаёт main)
var _blink := false  ## лицо моргает: перерисовка только при смене, а не каждый кадр
var _shown_at := 0.0 ## карточка «въезжает» при новом заказе


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_l = _label(28, INK)
	place_l = _label(18, INK_DIM)
	said_l = _label(21, INK, true)
	pay_l = _label(28, INK)
	pay_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet_l = _label(16, INK_DIM)
	wallet_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	goal_l = _label(21, INK)
	goal_cnt = _label(20, GameTheme.c("light"))
	hard_l = _label(21, INK)
	meas_l = _label(20, GameTheme.c("light"))
	bonus_l = _label(21, INK)
	moves_l = _label(20, GameTheme.c("light"))
	for l in [goal_cnt, meas_l, moves_l]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_l = _label(16, INK_DIM)
	status_l.visible = false


func _label(fs: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.clip_text = not wrap
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if not wrap else TextServer.OVERRUN_NO_TRIMMING
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.max_lines_visible = BUBBLE_LINES
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## d: {theme, name, place, said, said_is_error, cond, measure, cond_state, taps_ok, taps_total,
##     goal_ok, bonus_n, moves, hint_used, pay, money, call_no, done, bonus_ok, night, status}
func show_order(d: Dictionary) -> void:
	var new_order: bool = data.get("name", "") != d.get("name", "") or data.get("call_no", -1) != d.get("call_no", -1)
	data = d
	_apply_colors()
	if new_order:
		_shown_at = _now()
		_prev_cnt = {}
		_pulse = {}
		if is_inside_tree():  # «въезд» новой карточки сверху, с проявлением
			modulate.a = 0.0
			var tw := create_tween().set_parallel()
			tw.tween_property(self, "modulate:a", 1.0, 0.25)
			tw.tween_method(func(v: float): position.y = base_y + v, -24.0, 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	name_l.text = d.get("name", "")
	place_l.text = d.get("place", "")
	said_l.text = "«%s»" % d.get("said", "")
	said_l.add_theme_color_override("font_color", RED if d.get("said_is_error", false) else UiStyle.col("ink"))
	pay_l.text = texts.ui("pay", {"pay": int(d.get("pay", 0))})
	wallet_l.text = texts.ui("wallet", {"money": int(d.get("money", 0))})
	said_l.visible = not _five()  # в гонке из пяти заказов на этом месте дорожки
	goal_l.text = texts.ui("goal")
	goal_cnt.text = texts.ui("goal_cnt", {"ok": int(d.get("taps_ok", 0)), "t": int(d.get("taps_total", 0))})
	hard_l.text = d.get("cond", "")
	hard_l.visible = hard_l.text != ""
	meas_l.text = d.get("measure", "")
	meas_l.visible = hard_l.visible
	var lost: bool = d.get("hint_used", false)
	var lim := int(d.get("bonus_n", 0))
	var mv := int(d.get("moves", 0))
	var rv := int(d.get("rival", 0))
	bonus_l.text = texts.ui("bonus_lost") if lost else texts.ui("bonus_row", {"n": lim})
	if rv > 0 and not lost:  # T-97: гонка с Рауфом вместо голого числа
		bonus_l.text = texts.ui(("friend" if d.get("friend", false) else "rival") + ("_won" if d.get("done", false) and d.get("bonus_ok", false) else ("_lost" if mv > lim else "_row")))
	moves_l.text = texts.ui("moves_cnt", {"moves": mv, "limit": rv if rv > 0 else lim})
	status_l.text = d.get("status", "")
	_rows = [{"label": goal_l, "cnt": goal_cnt, "state": "ok" if d.get("goal_ok", false) else "wait"}]
	if hard_l.visible:
		_rows.append({"label": hard_l, "cnt": meas_l, "state": String(d.get("cond_state", "wait"))})
	var bstate := "wait"
	if lost or mv > lim:
		bstate = "fail"
	elif d.get("done", false):
		bstate = "ok" if d.get("bonus_ok", false) else "fail"
	if d.has("race"):  # T-104: вместо поворотов — часы
		var rc: Dictionary = d["race"]
		bonus_l.text = rc["label"]
		bstate = "ok" if d.get("done", false) and not rc["lost"] else ("fail" if rc["lost"] else "wait")
		_race_clock()
	_rows.append({"label": bonus_l, "cnt": moves_l, "state": bstate})
	for r in _rows:
		var cnt: Label = r["cnt"]
		var key := str(cnt.get_instance_id())
		if cnt == moves_l and d.has("race"):
			continue  # часы меняются сами — не мигать
		if _prev_cnt.has(key) and _prev_cnt[key] != cnt.text + r["state"]:
			_pulse[key] = _now()
		_prev_cnt[key] = cnt.text + r["state"]
	_layout()
	queue_redraw()


func _five() -> bool:
	return data.has("race") and data["race"].has("splits")


## Две дорожки рядом (T-106): сверху ты, снизу соперник. Пять отрезков — пять заказов, на финише кубок.
func _lanes(b: Rect2, t: float) -> void:
	var rc: Dictionary = data["race"]
	var x0 := b.position.x + 34.0
	var x1 := b.end.x - 78.0
	for lane in 2:
		var y := b.position.y + 26.0 + lane * 46.0
		var p: float = float(rc["mine"]) if lane == 0 else Race.place(rc["splits"], float(rc["t"]))
		var solo: bool = lane == 1 and float(rc["limit"]) <= 0.0
		if solo:
			continue
		var col := GameTheme.kit("primary", 0) if lane == 0 else GameTheme.g("copper")
		draw_line(Vector2(x0, y), Vector2(x1, y), GameTheme.g("outline"), 16.0, true)
		draw_line(Vector2(x0, y), Vector2(x1, y), GameTheme.g("glass"), 10.0, true)
		draw_line(Vector2(x0, y), Vector2(lerpf(x0, x1, p), y), col, 10.0, true)
		for k in range(1, 6):
			var c := Vector2(lerpf(x0, x1, k / 5.0), y)
			draw_circle(c, 9.0, GameTheme.g("outline"))
			draw_circle(c, 6.0, col if p >= k / 5.0 - 0.001 else GameTheme.g("glass"))
		Face.draw(self, Vector2(lerpf(x0, x1, p), y), 19, "mentor" if lane == 0 else String(rc["face"]), "happy" if p >= 1.0 else "calm", t,
			UiStyle.room("garage").lightened(0.4), GameTheme.g("outline"))
	GiftArt.draw(self, "cup", Vector2(b.end.x - 34.0, b.get_center().y), 62.0)


## Часы гонки: зовёт main раз в десятую секунды.
func tick(t: float) -> void:
	if not data.has("race"):
		return
	data["race"]["t"] = t
	_race_clock()
	queue_redraw()


func _race_clock() -> void:
	var rc: Dictionary = data["race"]
	var lim := float(rc["limit"])
	moves_l.text = Race.clock(rc["t"]) + (" / " + Race.clock(lim) if lim > 0.0 else "")


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_d: float) -> void:
	if not visible:
		return
	var t := _now()
	var active := t - _shown_at < 0.5
	var bl := Face.blinking(String(data.get("face", "")), t)
	if bl != _blink:
		_blink = bl
		active = true
	for k in _pulse:
		active = active or t - float(_pulse[k]) < 0.6
	if active or data.get("done", false):
		queue_redraw()


func _apply_colors() -> void:
	var ink := UiStyle.col("ink")
	var dim := UiStyle.col("ink_dim")
	for l in [name_l, goal_l, hard_l, bonus_l, pay_l]:
		l.add_theme_color_override("font_color", ink)
	for l in [place_l, wallet_l]:
		l.add_theme_color_override("font_color", dim)
	if UiStyle.flag("band"):
		name_l.add_theme_color_override("font_color", GameTheme.c("light"))
		place_l.add_theme_color_override("font_color", GameTheme.c("light", 0.85))
		pay_l.add_theme_color_override("font_color", GameTheme.c("light"))
		wallet_l.add_theme_color_override("font_color", GameTheme.c("light", 0.85))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func relayout() -> void:
	_layout()
	queue_redraw()


## Высота, которая нужна карточке: шапка, облачко на 3 строки и строки задач.
## main отдаёт полю всё, что ниже, — без условия клиента поле получается выше.
func needed_height(with_cond: bool) -> float:
	var rows := 3 if with_cond else 2
	return _rows_top() + rows * (ROW_H + ROW_GAP) + 22


func _rows_top() -> float:
	return HEAD_H + 16 + BUBBLE_LINES * LINE_H + 22 + 12


func _place(l: Label, pos: Vector2, w: float, h := 0.0) -> void:
	l.position = pos
	l.custom_minimum_size = Vector2(maxf(w, 10.0), h)
	l.size = Vector2(maxf(w, 10.0), h)


func _layout() -> void:
	var w := size.x
	if w < 100:
		return
	_place(name_l, Vector2(108, 18), w - 108 - 200, 36)
	_place(place_l, Vector2(108, 54), w - 108 - 200, 24)
	_place(pay_l, Vector2(w - 220, 16), 196, 36)  # «50 🪙»: монета — знак шрифта
	_place(wallet_l, Vector2(w - 260, 56), 236, 22)
	_place(said_l, Vector2(44, HEAD_H + 22), w - 88)
	var y := _rows_top()
	for r in _rows:
		var lab: Label = r["label"]
		var cnt: Label = r["cnt"]
		_place(lab, Vector2(84, y + 10), w - 84 - 200, 28)
		_place(cnt, Vector2(w - 192, y + 5), 150, 36)
		y += ROW_H + ROW_GAP
	hard_lines = 1


func row_rect(l: Label) -> Rect2:
	return Rect2(30, l.position.y - 10, size.x - 60, ROW_H)


func _draw() -> void:
	if data.is_empty():
		return
	var w := size.x
	var h := size.y - 10
	var t := _now()
	var card := Rect2(14, 8, w - 28, h - 12)
	var cartoon := UiStyle.flag("band")
	# тень и сама карточка
	var shadow := UiStyle.panel("card")
	shadow.bg_color = UiStyle.col("card_shadow")
	shadow.draw(get_canvas_item(), Rect2(card.position + (Vector2(0, 7) if cartoon else Vector2(0, 4)), card.size))
	var panel := UiStyle.panel("card")
	panel.set_border_width_all(4 if cartoon else 2)
	panel.border_color = UiStyle.col("card_border")
	if data.get("boss", false):  # босс — золотая рамка
		panel.set_border_width_all(6)
		panel.border_color = GameTheme.c("gold")
	panel.draw(get_canvas_item(), card)
	var accent := UiStyle.room(String(data.get("theme", "")))
	if cartoon:
		# цветная шапка помещения
		var band := UiStyle.panel("card")
		band.bg_color = accent
		band.corner_radius_bottom_left = 0
		band.corner_radius_bottom_right = 0
		band.draw(get_canvas_item(), Rect2(card.position + Vector2(4, 4), Vector2(card.size.x - 8, HEAD_H - 4)))
		# T-60: медные хомуты по краям шапки — карточка «прикручена» к трубе
		for cx in [card.position.x + 4.0, card.end.x - 14.0]:
			var cr := Rect2(cx, card.position.y + 2, 10, HEAD_H)
			draw_rect(cr.grow(2), GameTheme.g("outline"))
			draw_rect(cr, GameTheme.g("copper"))
			draw_rect(Rect2(cr.position, Vector2(3, cr.size.y)), GameTheme.g("copper_hi"))
	elif UiStyle.flag("paper_edge"):
		draw_rect(Rect2(card.position + Vector2(10, HEAD_H + 2), Vector2(card.size.x - 20, 2)), Color(UiStyle.col("card_border"), 0.5))
	else:
		draw_rect(Rect2(card.position + Vector2(18, 4), Vector2(card.size.x - 36, 3)), Color(accent, 0.9))
	# аватар: лицо клиента (T-61), в углу — значок помещения
	var ac := Vector2(66, 50)
	if Face.has(String(data.get("face", ""))):
		Face.draw(self, ac, 34, data["face"], mood(), t, accent.lightened(0.55), GameTheme.g("outline"))
	else:
		draw_circle(ac, 30, GameTheme.c("light") if cartoon else UiStyle.col("bubble"))
		draw_arc(ac, 30, 0, TAU, 32, UiStyle.col("card_border") if not cartoon else GameTheme.c("shade", 0.35), 3.0, true)
		draw_texture_rect(Themes.icon(data.get("theme", "")), Rect2(ac - Vector2(20, 20), Vector2(40, 40)), false)
	if data.get("night", false):
		_stamp(Vector2(w * 0.55, 66), texts.ui("night_stamp"), GameTheme.c("night"), 15, -0.06)
	elif data.get("boss", false):
		_stamp(Vector2(w * 0.58, 62), "★ " + texts.ui("boss_stamp") + " ★", GameTheme.c("gold_dark"), 17, -0.06)
	# облачко реплики
	var b := Rect2(30, HEAD_H + 12, w - 60, BUBBLE_LINES * LINE_H + 20)
	var bub := UiStyle.panel("bubble", 0.6)
	if cartoon:
		bub.set_border_width_all(3)
		bub.border_color = UiStyle.col("card_border")
	bub.draw(get_canvas_item(), b)
	if _five():
		_lanes(b, t)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(50, b.position.y + 2), Vector2(58, b.position.y - 12), Vector2(70, b.position.y + 2)]), UiStyle.col("bubble"))
	# задачи
	for r in _rows:
		var rr := row_rect(r["label"])
		var row := UiStyle.panel("row", 0.6)
		row.draw(get_canvas_item(), rr)
		var st: String = r["state"]
		if r["label"] == bonus_l and data.has("race"):
			var rc: Dictionary = data["race"]
			_track(rr, st, t, float(rc["t"]) / float(rc["limit"]) if float(rc["limit"]) > 0.0 else 0.0, String(rc["face"]))
		elif r["label"] == bonus_l and int(data.get("rival", 0)) > 0 and not data.get("hint_used", false):
			_rival_track(rr, st, t)
		else:
			_badge(rr.position + Vector2(26, ROW_H / 2), st)
		var cnt: Label = r["cnt"]
		var pill := Rect2(cnt.position + Vector2(-4, 0), Vector2(cnt.size.x + 8, 36))
		var pc := GREEN if st == "ok" else (RED if st == "fail" else GameTheme.g("glass"))
		var ps := UiStyle.panel("row")
		ps.bg_color = pc
		ps.set_corner_radius_all(18)
		ps.draw(get_canvas_item(), pill)
		# вспышка при изменении счётчика
		var key := str(cnt.get_instance_id())
		if _pulse.has(key):
			var pt := (t - float(_pulse[key])) / 0.6
			if pt < 1.0:
				var g := UiStyle.panel("row")
				g.bg_color = GameTheme.c("shade", 0.0)
				g.set_border_width_all(3)
				g.border_color = Color(pc.lightened(0.4), 1.0 - pt)
				g.set_corner_radius_all(22)
				g.draw(get_canvas_item(), pill.grow(4 + 10 * pt))
	# штамп «ВЫПОЛНЕНО» — с покачиванием
	if data.get("done", false) and not _five():  # дорожки не закрываем
		var wob := 0.03 * sin(t * 3.0)
		_stamp(Vector2(w * 0.7, HEAD_H + 12 + BUBBLE_LINES * LINE_H * 0.6), texts.ui("stamp_done") + ("  ★" if data.get("bonus_ok", false) else ""), Color(GREEN, 0.9), 34, -0.12 + wob)


## Гонка с Рауфом (T-97): строка заполняется с каждым поворотом — это его работа. Дошла до края —
## он закончил первым. Лицо вместо кружка: довольный — обогнал, злой — обогнали его.
func _rival_track(rr: Rect2, st: String, t: float) -> void:
	_track(rr, st, t, float(data.get("moves", 0)) / maxf(1.0, float(data["rival"])), "friend" if data.get("friend", false) else "rauf")


func _track(rr: Rect2, st: String, t: float, part: float, who: String) -> void:
	var k := clampf(part, 0.0, 1.0)
	if k > 0.0:
		var fill := UiStyle.panel("row", 0.6)
		fill.bg_color = GREEN if st == "ok" else (RED if st == "fail" else GameTheme.g("copper"))
		fill.bg_color.a = 0.45
		fill.draw(get_canvas_item(), Rect2(rr.position, Vector2(maxf(rr.size.x * k, 30.0), rr.size.y)))
	Face.draw(self, rr.position + Vector2(26, ROW_H / 2), 21, who, {"ok": "upset", "fail": "happy"}.get(st, "calm"), t,
		UiStyle.room("garage").lightened(0.4), GameTheme.g("outline"))


## Настроение клиента: ждёт воду — встревожен, условие нарушено — недоволен, выполнено — рад.
func mood() -> String:
	if data.get("done", false):
		return "happy"
	return "upset" if data.get("said_is_error", false) else "worried"


## Кружок состояния задачи: пустой — ждёт, зелёный с галочкой — готово, красный с крестом — провал.
func _badge(c: Vector2, st: String) -> void:
	match st:
		"ok":
			draw_circle(c, 14, GREEN)
			draw_polyline(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(-2, 6), c + Vector2(8, -6)]), GameTheme.c("light"), 4.0)
		"fail":
			draw_circle(c, 14, RED)
			draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), GameTheme.c("light"), 4.0)
			draw_line(c + Vector2(6, -6), c + Vector2(-6, 6), GameTheme.c("light"), 4.0)
		_:
			draw_arc(c, 12, 0, TAU, 24, UiStyle.col("ink_dim"), 3.0, true)


func _stamp(center: Vector2, text: String, col: Color, fs: int, angle: float) -> void:
	var font := get_theme_default_font()
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_set_transform(center, angle)
	var r := Rect2(-sz.x / 2 - 10, -sz.y / 2 - 4, sz.x + 20, sz.y + 8)
	var sb := StyleBoxFlat.new()
	sb.bg_color = GameTheme.c("light", 0.85)
	sb.set_border_width_all(3)
	sb.border_color = col
	sb.set_corner_radius_all(8)
	sb.draw(get_canvas_item(), r)
	draw_string(font, Vector2(-sz.x / 2, sz.y * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	draw_set_transform(Vector2.ZERO, 0.0)
