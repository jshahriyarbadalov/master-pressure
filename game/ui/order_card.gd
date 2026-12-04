## Карточка заказа (T-42): кто звонит, что говорит и список задач с живыми счётчиками.
##   шапка — иконка места, имя, адрес; справа оплата и кошелёк;
##   облачко — реплика клиента (до 3 строк, место под неё постоянное);
##   задачи — «вода на все краны», условие клиента (если есть), премия за повороты.
## У каждой задачи кружок состояния (ждёт / готово / провал) и счётчик справа.
## Фигуры рисуются кодом в _draw, текст — Label.
extends Control

const Themes = preload("res://game/ui/themes.gd")

const PAPER := Color("efe3c8")
const PAPER_EDGE := Color("cbb994")
const ROW := Color("e6d6b3")
const INK := Color("2a1f1d")
const INK_DIM := Color("7a6a55")
const BUBBLE := Color("fffaf0")
const RED := Color("d9483b")
const GOLD := Color("e0a92e")
const GREEN := Color("3f9a5a")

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
	goal_cnt = _label(20, Color.WHITE)
	hard_l = _label(21, INK)
	meas_l = _label(20, Color.WHITE)
	bonus_l = _label(21, INK)
	moves_l = _label(20, Color.WHITE)
	for l in [goal_cnt, meas_l, moves_l]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	data = d
	name_l.text = d.get("name", "")
	place_l.text = d.get("place", "")
	said_l.text = "«%s»" % d.get("said", "")
	said_l.add_theme_color_override("font_color", RED if d.get("said_is_error", false) else INK)
	pay_l.text = texts.ui("pay", {"pay": int(d.get("pay", 0))})
	wallet_l.text = texts.ui("wallet", {"money": int(d.get("money", 0))})
	goal_l.text = texts.ui("goal")
	goal_cnt.text = texts.ui("goal_cnt", {"ok": int(d.get("taps_ok", 0)), "t": int(d.get("taps_total", 0))})
	hard_l.text = d.get("cond", "")
	hard_l.visible = hard_l.text != ""
	meas_l.text = d.get("measure", "")
	meas_l.visible = hard_l.visible
	var lost: bool = d.get("hint_used", false)
	var lim := int(d.get("bonus_n", 0))
	var mv := int(d.get("moves", 0))
	bonus_l.text = texts.ui("bonus_lost") if lost else texts.ui("bonus_row", {"n": lim})
	moves_l.text = texts.ui("moves_cnt", {"moves": mv, "limit": lim})
	status_l.text = d.get("status", "")
	_rows = [{"label": goal_l, "cnt": goal_cnt, "state": "ok" if d.get("goal_ok", false) else "wait"}]
	if hard_l.visible:
		_rows.append({"label": hard_l, "cnt": meas_l, "state": String(d.get("cond_state", "wait"))})
	var bstate := "wait"
	if lost or mv > lim:
		bstate = "fail"
	elif d.get("done", false):
		bstate = "ok" if d.get("bonus_ok", false) else "fail"
	_rows.append({"label": bonus_l, "cnt": moves_l, "state": bstate})
	_layout()
	queue_redraw()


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
	_place(name_l, Vector2(96, 18), w - 96 - 200, 36)
	_place(place_l, Vector2(96, 54), w - 96 - 200, 24)
	_place(pay_l, Vector2(w - 220, 16), 172, 36)
	_place(wallet_l, Vector2(w - 260, 56), 212, 22)
	_place(said_l, Vector2(44, HEAD_H + 22), w - 88)
	var y := _rows_top()
	for r in _rows:
		var lab: Label = r["label"]
		var cnt: Label = r["cnt"]
		_place(lab, Vector2(84, y + 10), w - 84 - 200, 28)
		_place(cnt, Vector2(w - 192, y + 10), 150, 28)
		y += ROW_H + ROW_GAP
	hard_lines = 1


func row_rect(l: Label) -> Rect2:
	return Rect2(30, l.position.y - 10, size.x - 60, ROW_H)


func _draw() -> void:
	if data.is_empty():
		return
	var w := size.x
	var h := size.y - 6
	# лист бумаги с зубчатым нижним краем
	draw_rect(Rect2(16, 8, w - 32, h - 14), PAPER_EDGE)
	draw_rect(Rect2(18, 10, w - 36, h - 18), PAPER)
	var zx := 18.0
	while zx < w - 18:
		draw_colored_polygon(PackedVector2Array([Vector2(zx, h - 8), Vector2(zx + 8, h), Vector2(zx + 16, h - 8)]), PAPER)
		zx += 16
	# шапка: иконка места; штамп вызова / ночной смены — маленький, над оплатой
	draw_rect(Rect2(30, 20, 56, 56), Color("e2d3b0"))
	draw_texture_rect(Themes.icon(data.get("theme", "")), Rect2(34, 24, 48, 48), false)
	draw_texture_rect(Themes.small("coin"), Rect2(w - 44, 22, 26, 26), false)
	if data.get("night", false):
		_stamp(Vector2(w * 0.55, 66), texts.ui("night_stamp"), Color("3b5bdb"), 15, -0.06)
	# облачко реплики с хвостиком к иконке
	var b := Rect2(30, HEAD_H + 12, w - 60, BUBBLE_LINES * LINE_H + 20)
	draw_rect(b.grow(2), PAPER_EDGE)
	draw_rect(b, BUBBLE)
	draw_colored_polygon(PackedVector2Array([Vector2(48, b.position.y + 1), Vector2(58, b.position.y - 12), Vector2(70, b.position.y + 1)]), BUBBLE)
	# задачи
	for r in _rows:
		var rr := row_rect(r["label"])
		draw_rect(rr, ROW)
		var st: String = r["state"]
		var c := rr.position + Vector2(26, ROW_H / 2)
		_badge(c, st)
		var cnt: Label = r["cnt"]
		var pill := Rect2(cnt.position + Vector2(-4, -6), Vector2(cnt.size.x + 8, 36))
		draw_rect(pill, GREEN if st == "ok" else (RED if st == "fail" else INK_DIM))
	# полоска поворотов под счётчиком премии
	var lim := maxi(1, int(data.get("bonus_n", 1)))
	var mv := int(data.get("moves", 0))
	var bar := Rect2(moves_l.position + Vector2(-4, 30), Vector2(moves_l.size.x + 8, 5))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(mv) / lim, 0.0, 1.0), bar.size.y)), GOLD if mv <= lim else RED)
	# штамп «ВЫПОЛНЕНО»
	if data.get("done", false):
		_stamp(Vector2(w * 0.7, HEAD_H + 12 + BUBBLE_LINES * LINE_H * 0.6), texts.ui("stamp_done") + ("  ★" if data.get("bonus_ok", false) else ""), Color(GREEN, 0.85), 34, -0.12)


## Кружок состояния задачи: пустой — ждёт, зелёный с галочкой — готово, красный с крестом — провал.
func _badge(c: Vector2, st: String) -> void:
	match st:
		"ok":
			draw_circle(c, 14, GREEN)
			draw_polyline(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(-2, 6), c + Vector2(8, -6)]), Color.WHITE, 4.0)
		"fail":
			draw_circle(c, 14, RED)
			draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), Color.WHITE, 4.0)
			draw_line(c + Vector2(6, -6), c + Vector2(-6, 6), Color.WHITE, 4.0)
		_:
			draw_arc(c, 12, 0, TAU, 24, INK_DIM, 3.0)


func _stamp(center: Vector2, text: String, col: Color, fs: int, angle: float) -> void:
	var font := get_theme_default_font()
	var sz := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	draw_set_transform(center, angle)
	var r := Rect2(-sz.x / 2 - 10, -sz.y / 2 - 4, sz.x + 20, sz.y + 8)
	draw_rect(r, Color(PAPER, 0.85))
	draw_rect(r, col, false, 3.0)
	draw_string(font, Vector2(-sz.x / 2, sz.y * 0.3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	draw_set_transform(Vector2.ZERO, 0.0)
