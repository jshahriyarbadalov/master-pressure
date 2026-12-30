## Отрисовка поля и касания. Логики игры здесь нет: только рисуем уровень и
## сообщаем, по какой клетке ткнули (сигнал cell_tapped).
extends Control

signal cell_tapped(index: int)

const Pieces = preload("res://game/logic/pieces.gd")
const GameTheme = preload("res://game/ui/game_theme.gd")
const Dir = preload("res://addons/master_core/grid/dir.gd")
const PixelArt = preload("res://game/ui/pixel_art.gd")
const Themes = preload("res://game/ui/themes.gd")
const GlassPipe = preload("res://game/ui/glass_pipe.gd")
const Gauge = preload("res://game/ui/gauge.gd")
const UiStyle = preload("res://game/ui/ui_style.gd")

## Минимальный размер клетки в пикселях дизайна (ширина 720): ≈48 dp на телефоне 360 dp.
const MIN_CELL := 96.0
const COL_BG := Color(GameTheme.C["bg_field"])
const COL_CELL := Color(GameTheme.C["cell"])
const COL_PIPE := Color(GameTheme.C["pipe_plain"])
const COL_WALL := Color(GameTheme.C["wall"])
const COL_SOURCE := Color(GameTheme.C["source"])
const COL_TAP := Color(GameTheme.C["tap"])
const COL_TAP_OK := Color(GameTheme.C["success"])
const COL_TAP_LOW := Color(GameTheme.C["tap_low"])
const COL_WATER_LO := Color(GameTheme.C["water_lo"])
const COL_WATER_HI := Color(GameTheme.C["water_hi"])
const COL_LEAK := Color(GameTheme.C["leak"])
const UNREACHED := -1000000

var level = null
var target_tap := -1  ## кран из условия «сильный напор здесь» — золотое кольцо
var target_need := 0   ## сколько напора нужно клиенту на этом кране
var numbers := false   ## T-92: писать на кранах «есть/нужно» (настройка «Числа на кранах»)
var _needle := {}      ## кран -> где сейчас стрелка манометра, 0..1
var room := "kitchen"  ## помещение клиента: пол под трубами (не «theme» — так называется свойство Control)
var result := {}  ## результат PressureEval.evaluate для текущих поворотов
var cell := MIN_CELL
var origin := Vector2.ZERO

## Анимации (только отрисовка, на логику не влияют).
const ROT_TIME := 0.18      ## поворот с пружинкой, секунды
const WIN_TIME := 0.9       ## кольца от кранов при победе
var _rot_start := {}        ## клетка -> время начала поворота
var _thaw_start := {}       ## T-52: клетка -> время, когда скололи лёд
var _win_start := -100.0
const THAW_TIME := 0.35     ## T-52: осколки льда разлетаются, секунды
const HINT_TIME := 1.6      ## золотая рамка вокруг клетки из подсказки
var _hint_cell := -1
var targets := []  ## T-98: клетки, куда можно поставить инструмент
var marks := []  ## T-61: клетки, на которые показывает мастер; первая — главная
var valve := -1  ## пасхалка босса: клетка «золотого вентиля» (-1 — нет или найден)

var _hint_start := -100.0
## T-60: волна заполнения — клетка -> время, когда в неё дошла вода (с задержкой по напору)
var _wet_since := {}
const FILL_STEP := 0.07     ## задержка между соседними по напору клетками, секунды
const FILL_TIME := 0.16     ## заливка одной клетки
var _taps_drops := []       ## брызги под кранами


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # пиксели без сглаживания


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## Клетка только что повернулась: показать докрутку из прежнего положения.
func animate_rotate(i: int) -> void:
	_rot_start[i] = now()


## Лёд сколот: корка разлетается осколками.
func animate_thaw(i: int) -> void:
	_thaw_start[i] = now()


func highlight(i: int) -> void:
	_hint_cell = i
	_hint_start = now()


func animate_win() -> void:
	_win_start = now()


## «Перелёт» в конце: 0 → чуть больше 1 → 1 (пружинка).
static func back_out(t: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3) + c1 * pow(t - 1.0, 2)


func _process(delta: float) -> void:
	_move_needles(delta)
	# вода течёт и капли летят всегда, когда есть мокрая сеть
	if level != null and (not result.is_empty() or not _rot_start.is_empty() or not _thaw_start.is_empty() or not marks.is_empty() or not targets.is_empty() or now() - _hint_start < HINT_TIME):
		queue_redraw()


func set_level(lv) -> void:
	level = lv
	result = {}
	marks = []
	targets = []
	_needle.clear()
	_fit()
	queue_redraw()


func set_result(r: Dictionary) -> void:
	# T-60: новые мокрые клетки заливаются волной от высокого напора к низкому
	var t := now()
	if r.is_empty() or level == null:
		_wet_since.clear()
	else:
		var pmax := -1
		for i in level.w * level.h:
			if r["wet"][i] == 1 and not _wet_since.has(i):
				pmax = maxi(pmax, int(r["cell_p"][i]))
		for i in level.w * level.h:
			if r["wet"][i] == 1:
				if not _wet_since.has(i):
					var p := int(r["cell_p"][i])
					_wet_since[i] = t + (0.0 if p == UNREACHED else float(maxi(0, pmax - p)) * FILL_STEP)
			else:
				_wet_since.erase(i)
	result = r
	queue_redraw()


## Доля заливки клетки: 0 — сухо, 1 — полностью.
func wet_amount(i: int) -> float:
	if result.is_empty() or result["wet"][i] == 0:
		return 0.0
	var since: float = _wet_since.get(i, -100.0)
	return clampf((now() - since) / FILL_TIME, 0.0, 1.0)


## Концы клетки, куда вода вытекает: к соседу с меньшим напором, в сухую клетку или наружу.
func _flow_out(i: int, m: int) -> int:
	if result.is_empty():
		return 0
	var out := 0
	var p := int(result["cell_p"][i])
	var x: int = i % level.w
	var y: int = i / level.w
	for d in 4:
		if not (m & (1 << d)):
			continue
		var nx: int = x + Dir.DX[d]
		var ny: int = y + Dir.DY[d]
		if nx < 0 or ny < 0 or nx >= level.w or ny >= level.h:
			out |= 1 << d
			continue
		var j: int = ny * level.w + nx
		if result["wet"][j] == 0 or int(result["cell_p"][j]) < p:
			out |= 1 << d
	return out


func _water(i: int) -> Color:
	var p := float(result["cell_p"][i]) if not result.is_empty() else 0.0
	return PixelArt.water_color(0.55 + 0.45 * clampf(p / maxf(1.0, float(level.H)), 0.0, 1.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()
		queue_redraw()


func refit() -> void:
	_fit()
	queue_redraw()


func _fit() -> void:
	if level == null:
		return
	cell = floorf(minf(size.x / level.w, size.y / level.h))
	origin = ((size - Vector2(level.w, level.h) * cell) / 2.0).floor()


func cell_at(pos: Vector2) -> int:
	if level == null:
		return -1
	var p := (pos - origin) / cell
	if p.x < 0 or p.y < 0 or p.x >= level.w or p.y >= level.h:
		return -1
	return int(p.y) * level.w + int(p.x)


func cell_rect(i: int) -> Rect2:
	return Rect2(origin + Vector2(i % level.w, i / level.w) * cell, Vector2(cell, cell))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := cell_at(event.position)
		if i >= 0:
			cell_tapped.emit(i)
			accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GameTheme.b(0))  # фон из Мастерской (T-84)
	if level == null or cell < 8.0:
		return
	for i in level.w * level.h:
		_draw_cell(i)
	_draw_leaks()
	_draw_win_rings()
	_draw_hint()
	_draw_targets()
	_draw_marks()
	_draw_valve()


## Маленький золотой вентиль — заметен, только если присмотреться.
func _draw_valve() -> void:
	if valve < 0 or level == null:
		return
	var r := cell_rect(valve)
	var c := r.get_center()
	var rad := cell * 0.16
	var col := GameTheme.c("gold", 0.55)
	draw_arc(c, rad, 0, TAU, 16, GameTheme.g("outline", 0.25), maxf(4.0, cell * 0.08))
	draw_arc(c, rad, 0, TAU, 16, col, maxf(2.0, cell * 0.04))
	draw_line(c - Vector2(rad, 0), c + Vector2(rad, 0), col, maxf(2.0, cell * 0.035))
	draw_line(c - Vector2(0, rad), c + Vector2(0, rad), col, maxf(2.0, cell * 0.035))
	draw_circle(c, rad * 0.3, col)


## Подсказка: мигающая золотая рамка вокруг клетки, гаснет за HINT_TIME.
func _draw_hint() -> void:
	var t := (now() - _hint_start) / HINT_TIME
	if _hint_cell < 0 or t < 0.0 or t > 1.0:
		return
	var a := (1.0 - t) * (0.6 + 0.4 * sin(t * TAU * 3.0))
	var hr := cell_rect(_hint_cell).grow(-cell * 0.04)
	draw_rect(hr, GameTheme.g("outline", a), false, maxf(5.0, cell * 0.13))  # тёмный кант: золото видно и на светлом фоне
	draw_rect(hr, GameTheme.c("gold", a), false, maxf(3.0, cell * 0.08))


## Выбор места для инструмента: подходящие клетки светятся.
func _draw_targets() -> void:
	var a := 0.55 + 0.35 * sin(now() * 5.0)
	for i in targets:
		var sb := StyleBoxFlat.new()
		sb.bg_color = GameTheme.c("water_hi", 0.18 * a)
		sb.border_color = GameTheme.c("water_hi", a)
		sb.set_border_width_all(int(maxf(3.0, cell * 0.06)))
		sb.set_corner_radius_all(int(cell * 0.16))
		draw_style_box(sb, cell_rect(int(i)).grow(-cell * 0.02))


## Совет мастера: золотые рамки пульсируют, пока открыта его панель;
## на главную клетку сверху показывает стрелка.
func _draw_marks() -> void:
	var t := now()
	for k in marks.size():
		var r := cell_rect(int(marks[k]))
		var a := 0.82 + 0.18 * sin(t * 5.0 - k * 0.8)  # не гаснет: на светлом фоне бледная рамка терялась
		var sb := StyleBoxFlat.new()
		sb.draw_center = false  # трубу под рамкой не мутим
		sb.border_color = GameTheme.c("gold", a)
		sb.set_border_width_all(int(maxf(3.0, cell * (0.07 if k == 0 else 0.045))))
		sb.set_corner_radius_all(int(cell * 0.16))
		sb.anti_aliasing = true
		var under: StyleBoxFlat = sb.duplicate()
		under.draw_center = false
		under.border_color = GameTheme.g("outline", a)
		under.set_border_width_all(sb.border_width_left + int(maxf(4.0, cell * 0.05)))
		draw_style_box(under, r.grow(cell * 0.035))
		draw_style_box(sb, r.grow(cell * 0.01))
	if marks.is_empty():
		return
	var m := cell_rect(int(marks[0]))
	var up: bool = m.position.y - cell * 0.5 >= 0.0  # у верхнего края стрелка встаёт снизу
	var dir := 1.0 if up else -1.0
	var tip := Vector2(m.get_center().x, m.position.y if up else m.end.y) - Vector2(0, dir * cell * (0.06 + 0.06 * sin(t * 6.0)))
	var tri := PackedVector2Array([tip, tip + Vector2(-cell * 0.17, -dir * cell * 0.26), tip + Vector2(cell * 0.17, -dir * cell * 0.26)])
	draw_colored_polygon(tri, GameTheme.c("gold"))
	draw_polyline(tri + PackedVector2Array([tri[0], tri[1]]), GameTheme.g("outline"), maxf(2.0, cell * 0.03), true)


## Победа: от каждого крана расходятся кольца воды.
func _draw_win_rings() -> void:
	var t := (now() - _win_start) / WIN_TIME
	if t < 0.0 or t > 1.0:
		return
	for tap in level.taps:
		var c := cell_rect(tap).get_center()
		for k in 2:
			var tk := clampf(t * 1.3 - k * 0.3, 0.0, 1.0)
			if tk <= 0.0 or tk >= 1.0:
				continue
			draw_arc(c, cell * (0.45 + 0.9 * tk), 0.0, TAU, 32, Color(PixelArt.water_color(1.0), 1.0 - tk), cell * 0.06)


## Клетка поля: скруглённая плитка (оттенок помещения клиента) и стеклянная деталь.
func _tile(r: Rect2, i: int, dark := false) -> void:
	var sb := StyleBoxFlat.new()
	var x: int = i % level.w
	var y: int = i / level.w
	var base := GameTheme.b(1 if (x + y) % 2 == 0 else 2)
	sb.bg_color = base.lerp(UiStyle.room(room), 0.10)
	if dark:  # пустая клетка уходит в тон фона
		sb.bg_color = sb.bg_color.lerp(GameTheme.b(0), 0.72)
	sb.set_corner_radius_all(int(cell * 0.14))
	sb.anti_aliasing = true
	draw_style_box(sb, r.grow(-cell * 0.03))


func _draw_cell(i: int) -> void:
	var r := cell_rect(i)
	var k: int = level.kinds[i]
	var t := now()
	if k == Pieces.WALL:
		var sb := StyleBoxFlat.new()
		sb.bg_color = GameTheme.g("outline").lightened(0.06)
		sb.border_color = GameTheme.g("glass_dry")
		sb.set_border_width_all(int(maxf(2.0, cell * 0.03)))
		sb.set_corner_radius_all(int(cell * 0.12))
		sb.anti_aliasing = true
		draw_style_box(sb, r.grow(-cell * 0.03))
		return
	_tile(r, i, k == Pieces.EMPTY)
	if k == Pieces.EMPTY:
		return
	if Pieces.is_pipe(k):
		var m := Pieces.mask(k, level.rots[i])
		var angle := 0.0
		var sc := 1.0
		if _rot_start.has(i):
			var tt := (t - float(_rot_start[i])) / ROT_TIME
			if tt >= 1.0:
				_rot_start.erase(i)
			else:
				angle = -PI / 2.0 * (1.0 - back_out(clampf(tt, 0.0, 1.0)))
				sc = 1.0 + 0.08 * sin(clampf(tt, 0.0, 1.0) * PI)  # T-60: отскок при повороте
		var c := r.get_center()
		draw_set_transform(c, angle, Vector2(sc, sc))
		var wa := wet_amount(i)
		GlassPipe.draw(self, Vector2.ZERO, cell, m, wa, _water(i) if wa > 0.0 else GameTheme.g("glass"), _flow_out(i, m), t, true, "", _thick(i))
		draw_set_transform(Vector2.ZERO, 0.0)
		if k == Pieces.CAP:
			_draw_cap(r.get_center(), m, angle)
		if level.is_pump(i):
			_draw_pump(i, r, wa > 0.0 and not level.is_iced(i), t)
		if level.is_iced(i):
			draw_texture_rect(PixelArt.ice(), r, false)
		elif _thaw_start.has(i):
			_draw_thaw(i, r)
	elif k == Pieces.SOURCE:
		_draw_tank(i, r, t)
	elif k == Pieces.TAP:
		var state := tap_state(i)
		if i == target_tap:
			draw_arc(r.get_center(), cell * 0.47, 0.0, TAU, 32, GameTheme.g("outline"), cell * 0.12)
			draw_arc(r.get_center(), cell * 0.47, 0.0, TAU, 32, GameTheme.c("gold"), cell * 0.07)
			draw_circle(r.position + Vector2(cell * 0.84, cell * 0.16), cell * 0.17, GameTheme.g("outline"))
			var star: Texture2D = Themes.small("star")
			draw_texture_rect(star, Rect2(r.position + Vector2(cell * 0.70, cell * 0.02), Vector2.ONE * cell * 0.28), false)
		_draw_gauge(i, r, state, t)
		if numbers:
			_draw_tap_label(i, r.get_center() + Vector2(0, cell * 0.27))


## Заглушка (T-94): латунная пробка с гранями на конце короткой трубы — дальше вода не идёт.
func _draw_cap(c: Vector2, m: int, angle: float) -> void:
	var dir := Vector2.UP
	for d in 4:
		if m & (1 << d):
			dir = GlassPipe.DIRS[d]
	dir = dir.rotated(angle)
	var side := dir.orthogonal()
	var at := func(along: float, across: float) -> Vector2: return c + (dir * along + side * across) * cell
	for q in [[GameTheme.g("outline"), 0.045], [GameTheme.g("copper"), 0.0]]:  # корпус пробки
		var o: float = q[1]
		draw_colored_polygon(PackedVector2Array([at.call(0.10 + o, -0.27 - o), at.call(0.10 + o, 0.27 + o), at.call(-0.12, 0.27 + o),
			at.call(-0.24 - o, 0.15 + o * 0.6), at.call(-0.24 - o, -0.15 - o * 0.6), at.call(-0.12, -0.27 - o)]), q[0])
	for x in [-0.13, 0.0, 0.13]:  # грани под ключ
		draw_line(at.call(0.05, x), at.call(-0.13, x), GameTheme.g("copper").darkened(0.35), maxf(2.0, cell * 0.035))
	draw_line(at.call(0.08, -0.25), at.call(0.08, 0.25), GameTheme.g("copper_hi"), maxf(2.0, cell * 0.04))


## Насос (1.0.13): медный корпус на трубе, крыльчатка крутится, когда через него идёт вода;
## «+3» — сколько напора он добавляет.
## Во льду (T-93) он стоит: крыльчатка не крутится, стрелки усиления серые.
func _draw_pump(i: int, r: Rect2, wet: bool, t: float) -> void:
	var on := GameTheme.g("copper_hi") if not level.is_iced(i) else GameTheme.g("glass").lightened(0.25)
	var c := r.get_center()
	var rad := cell * 0.26
	draw_circle(c, rad + maxf(2.0, cell * 0.04), GameTheme.g("outline"))
	draw_circle(c, rad, GameTheme.g("copper"))
	draw_circle(c, rad * 0.72, GameTheme.g("glass_dark"))
	var spin := t * 6.0 if wet else 0.0
	for k in 3:
		var a := spin + TAU * k / 3.0
		draw_line(c, c + Vector2(cos(a), sin(a)) * rad * 0.62, GameTheme.g("copper_hi"), maxf(2.0, cell * 0.05))
	draw_circle(c, rad * 0.16, GameTheme.g("copper_hi"))
	if not numbers:  # две стрелки вверх: насос усиливает напор
		var o := r.position + Vector2(cell * 0.82, cell * 0.20)
		draw_circle(o, cell * 0.17, GameTheme.g("outline"))
		for k in 2:
			var q := o + Vector2(0, cell * (0.01 + 0.09 * k))
			draw_polyline(PackedVector2Array([q + Vector2(-cell * 0.08, 0), q + Vector2(0, -cell * 0.08), q + Vector2(cell * 0.08, 0)]), on, maxf(2.0, cell * 0.04), true)
		return
	var font := get_theme_default_font()
	var txt := "+%d" % level.boost
	var fs := int(cell * 0.27)
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := r.position + Vector2(r.size.x - tw - cell * 0.06, fs * 1.0)
	var tag := StyleBoxFlat.new()  # тёмная плашка: «+3» читается на любом фоне
	tag.bg_color = GameTheme.g("outline")
	tag.set_corner_radius_all(int(cell * 0.08))
	draw_style_box(tag, Rect2(p + Vector2(-cell * 0.04, -fs * 0.86), Vector2(tw + cell * 0.08, fs * 1.02)))
	draw_string(font, p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, on)


## Бак: стеклянная колба с водой и пузырьками, выходы — стеклянные трубы.
func _draw_tank(i: int, r: Rect2, t: float) -> void:
	var c := r.get_center()
	GlassPipe.draw(self, c, cell, level.outlets, 1.0, PixelArt.water_color(1.0), level.outlets, t)
	var body := Rect2(c - Vector2(cell * 0.3, cell * 0.36), Vector2(cell * 0.6, cell * 0.72))
	var sb := StyleBoxFlat.new()
	sb.bg_color = PixelArt.water_color(1.0)
	sb.border_color = GameTheme.g("outline")
	sb.set_border_width_all(int(maxf(3.0, cell * 0.05)))
	sb.set_corner_radius_all(int(cell * 0.12))
	sb.anti_aliasing = true
	draw_style_box(sb, body)
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = GameTheme.g("glass")
	rim.set_border_width_all(int(maxf(2.0, cell * 0.035)))
	rim.set_corner_radius_all(int(cell * 0.09))
	rim.anti_aliasing = true
	draw_style_box(rim, body.grow(-cell * 0.05))
	for k in 3:
		var ph := fposmod(t * 0.6 + k * 0.33, 1.0)
		var bp := Vector2(body.position.x + body.size.x * (0.3 + 0.2 * k), body.end.y - cell * 0.08 - body.size.y * 0.8 * ph)
		draw_circle(bp, cell * 0.03, GameTheme.c("light", 0.8 * (1.0 - ph * 0.5)))
	draw_line(body.position + Vector2(cell * 0.1, cell * 0.1), body.position + Vector2(cell * 0.1, body.size.y * 0.6), GameTheme.g("shine", 0.6), maxf(1.5, cell * 0.025))


## Кран-манометр: круг с контуром; дошёл напор — из крана льётся струя с брызгами.
func _draw_gauge(i: int, r: Rect2, state: String, t: float) -> void:
	var c := r.get_center()
	if state == "ok":
		# струя вниз из-под крана
		var x := c.x
		var y0 := c.y + cell * 0.3
		var y1 := r.end.y - cell * 0.02
		var water := PixelArt.water_color(1.0)
		var period := cell * 0.16
		var off := fposmod(t * cell * 1.2, period)
		var y := y0 - period + off
		while y < y1:
			if y > y0:
				draw_line(Vector2(x, y), Vector2(x, minf(y + period * 0.6, y1)), water, maxf(3.0, cell * 0.06))
			y += period
		for k in 3:
			var ph := fposmod(t * 1.4 + k * 0.33 + i * 0.17, 1.0)
			var dx := (k - 1) * cell * 0.12 * ph
			draw_rect(Rect2(Vector2(x + dx, y1 - cell * 0.1 * sin(ph * PI)) - Vector2.ONE * cell * 0.02, Vector2.ONE * cell * 0.04), Color(water, 1.0 - ph))
	var f: float = _needle.get(i, needle_target(i))
	if state == "low":
		f += 0.012 * sin(t * 9.0 + i)  # слабая струя: стрелка дрожит
	Gauge.draw(self, c, cell, state, f)


## Сколько напора нужно крану: у крана со звездой — сколько просит клиент.
func tap_need(i: int) -> int:
	return maxi(int(level.req[i]), target_need) if i == target_tap else int(level.req[i])


## dry — вода не дошла, low — мало, ok — хватает.
func tap_state(i: int) -> String:
	var p = tap_pressure(i)
	if p == null:
		return "dry"
	return "ok" if int(p) >= tap_need(i) else "low"


## Где стрелке остановиться: мало — всегда левее зелёной зоны, хватает — всегда внутри неё.
func needle_target(i: int) -> float:
	var p = tap_pressure(i)
	if p == null:
		return 0.02
	var need := maxi(tap_need(i), 1)
	if int(p) < need:
		return 0.08 + 0.46 * clampf(float(int(p)) / need, 0.0, 1.0)
	return minf(0.72 + 0.05 * (int(p) - need), 0.94)


func _move_needles(delta: float) -> void:
	if level == null or result.is_empty():
		return
	for i in level.taps:
		var to := needle_target(i)
		var was: float = _needle.get(i, to)
		_needle[i] = lerpf(was, to, 1.0 - exp(-9.0 * delta)) if absf(to - was) > 0.002 else to


## Вода тоньше там, где напор слабее: видно, что она слабеет по дороге от бака.
func _thick(i: int) -> float:
	if result.is_empty() or int(result["cell_p"][i]) == UNREACHED:
		return 1.0
	return lerpf(0.5, 1.2, clampf(float(result["cell_p"][i]) / maxf(1.0, float(level.H)), 0.0, 1.0))


## Осколки льда: четыре кусочка разлетаются из центра и тают.
func _draw_thaw(i: int, r: Rect2) -> void:
	var t := (now() - float(_thaw_start[i])) / THAW_TIME
	if t >= 1.0:
		_thaw_start.erase(i)
		return
	var c := r.get_center()
	var s := cell * 0.16
	for k in 4:
		var dir := Vector2.from_angle(PI / 4.0 + k * PI / 2.0)
		var p := c + dir * cell * 0.45 * t - Vector2(s, s) / 2.0
		draw_rect(Rect2(p, Vector2(s, s)), GameTheme.c("ice", 0.85 * (1.0 - t)))


## Цвет трубы: сухая — серая; мокрая — синяя, тем ярче, чем выше напор.
func pipe_color(i: int) -> Color:
	if result.is_empty() or result["wet"][i] == 0:
		return COL_PIPE
	var p: int = result["cell_p"][i]
	if p == UNREACHED:
		return PixelArt.water_color(0.0)
	return PixelArt.water_color(float(p) / maxf(1.0, float(level.H)))


## Вода «бежит»: яркость пульсирует волнами от высокого напора к низкому
## (от источника к кранам); чем выше напор, тем быстрее волны.
func flow_color(i: int) -> Color:
	var base := pipe_color(i)
	var p := float(result["cell_p"][i])
	var speed := 3.0 + 5.0 * clampf(p / maxf(1.0, float(level.H)), 0.0, 1.0)
	var k := 0.82 + 0.18 * sin(now() * speed + p * 0.9)
	return Color(base.r * k, base.g * k, base.b * k, 1.0).lerp(GameTheme.c("light"), 0.08 * (1.0 + sin(now() * speed + p * 0.9)))


func tap_pressure(i: int) -> Variant:
	if result.is_empty():
		return null
	var j: int = level.taps.find(i)
	return result["taps"][j] if j >= 0 else null


func _draw_leaks() -> void:
	if result.is_empty():
		return
	for code in result["leak_list"]:
		var i: int = code >> 2
		var d: int = code & 3
		var c := cell_rect(i).get_center()
		var px := cell / PixelArt.T
		var dir := Vector2(Dir.DX[d], Dir.DY[d])
		var tip := c + dir * cell * 0.5
		# вода из протечки — того же цвета, что в трубе (просьба владельца 16.12: «вода синяя»)
		var wc := _water(i)
		var r0 := cell * 0.08
		draw_circle(tip, r0 + px, GameTheme.g("outline"))
		draw_circle(tip, r0, wc)
		draw_circle(tip - Vector2(r0, r0) * 0.35, r0 * 0.3, GameTheme.c("light", 0.7))
		# брызги веером — пять капель вылетают из конца и падают вниз
		for j in 5:
			var ph := fposmod(now() * 1.4 + float(code) * 0.37 + j * 0.2, 1.0)
			var side := Vector2(-dir.y, dir.x) * cell * 0.18 * (j - 2) * 0.5 * ph
			var pos := tip + dir * cell * 0.3 * ph + side + Vector2(0, cell * 0.4 * ph * ph)
			var rr := cell * (0.035 - 0.015 * ph)
			draw_circle(pos, rr + px * 0.6, GameTheme.g("outline", 1.0 - ph))
			draw_circle(pos, rr, Color(wc, 1.0 - ph))


## Подпись крана: «есть/нужно» («–» — вода не дошла).
func _draw_tap_label(i: int, c: Vector2) -> void:
	var font := get_theme_default_font()
	var p = tap_pressure(i)
	var txt := "%s/%d" % ["–" if p == null else str(maxi(int(p), 0)), tap_need(i)]
	var fs := int(cell * 0.18)
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	draw_string(font, c + Vector2(-w / 2.0, fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GameTheme.c("ink"))
