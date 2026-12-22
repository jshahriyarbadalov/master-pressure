## Заставка студии «Active Dream Studio» (1.0.11). Показывается один раз при
## запуске игры, поверх главного экрана: капля воды, название, медная черта,
## «STUDIO». Появление, пауза, исчезание — всего 1,8 с; касание пропускает.
## Фон тот же, что у загрузочного экрана (boot_splash/bg_color = GameTheme «bg»),
## поэтому переход от загрузки к заставке не мигает.
## Название студии — бренд, на az/en не переводится, поэтому его нет в data/texts.
extends Control

const GameTheme = preload("res://game/ui/game_theme.gd")

signal finished

const TITLE := "Active Dream"
const SUB := "STUDIO"
const FADE_IN := 0.4
const HOLD := 1.0
const FADE_OUT := 0.4
const SKIP_FADE := 0.15  ## исчезание после касания — быстрее обычного

## 1.0.12: время считается вручную с ограничением шага кадра. На телефоне первые кадры
## после загрузки идут рывком (сборка меню, шейдеры), и Tween за один такой кадр
## «проматывал» всю заставку — в проде её не было видно. Теперь кадр не может
## продвинуть заставку больше чем на MAX_STEP, а отсчёт начинается после первого
## нарисованного кадра.
const MAX_STEP := 1.0 / 30.0

var _t := 0.0             ## время заставки (с учётом ограничения шага)
var _started := false     ## отсчёт идёт после первого нарисованного кадра
var _leave_at := -1.0     ## когда началось исчезание; -1 — ещё не началось
var _leave_len := FADE_OUT
var _frozen := false      ## tools/make_studio_logo.gd: без анимации
var _leaving := false
var _done := false
var clear_bg := false  ## tools/make_studio_logo.gd: прозрачный фон для PNG-логотипа


static func total_time() -> float:
	return FADE_IN + HOLD + FADE_OUT


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)  # не set_anchors_preset: тот оставлял размер 0×0
	mouse_filter = Control.MOUSE_FILTER_STOP  # касания не проходят к меню под заставкой
	modulate.a = 0.0
	RenderingServer.frame_post_draw.connect(_on_first_frame, CONNECT_ONE_SHOT)


func _on_first_frame() -> void:
	_started = true


func _process(delta: float) -> void:
	advance(delta)


## Шаг заставки. Отдельной функцией — для тестов (рывок в 2 с не проматывает заставку).
func advance(delta: float) -> void:
	if _done or _frozen:
		return
	if not _started and not Engine.is_editor_hint():
		if not is_inside_tree() or DisplayServer.get_name() == "headless":
			_started = true  # без отрисовки (тесты) кадров нет — считаем сразу
		else:
			return
	_t += minf(delta, MAX_STEP)
	if _leave_at < 0.0:
		modulate.a = clampf(_t / FADE_IN, 0.0, 1.0)
		if _t >= FADE_IN + HOLD:
			_leaving = true
			_leave_at = _t
			_leave_len = FADE_OUT
		return
	var k := (_t - _leave_at) / _leave_len
	modulate.a = clampf(1.0 - k, 0.0, 1.0) * _alpha_at_leave
	if k >= 1.0:
		_finish()


var _alpha_at_leave := 1.0


## Сколько заставка уже показана (с учётом ограничения шага).
func shown_time() -> float:
	return _t


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed)
	if tap:
		accept_event()
		skip()


## Остановить анимацию (рисование логотипа в PNG).
func stop_animation() -> void:
	_frozen = true


## Пропустить заставку (касание). fade = 0 — убрать сразу (тесты).
func skip(fade := SKIP_FADE) -> void:
	if fade <= 0.0 or not is_inside_tree():
		_finish()
		return
	if _leaving:
		return
	_leaving = true
	_started = true
	_alpha_at_leave = modulate.a
	_leave_at = _t
	_leave_len = fade


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	queue_free()


## Знак студии: капля воды («Active» — вода в движении), внутри полумесяц
## («Dream»), рядом медная звёздочка. center — центр круглой части капли.
static func draw_mark(ci: CanvasItem, center: Vector2, r: float) -> void:
	var water := GameTheme.c("water_hi")
	# кончик капли: плавный контур из точек окружности + вершины
	var pts := PackedVector2Array()
	var tip := center + Vector2(0, -r * 2.05)
	pts.append(tip)
	for i in range(0, 33):
		var a := deg_to_rad(-35.0 + 250.0 * i / 32.0)  # нижняя дуга от правого края к левому
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	ci.draw_colored_polygon(pts, water)
	ci.draw_circle(center, r, water)
	# полумесяц: тёмный круг, сдвинутый круг воды «выедает» его
	var moon := center + Vector2(-r * 0.08, r * 0.05)
	ci.draw_circle(moon, r * 0.5, GameTheme.c("bg"))
	ci.draw_circle(moon + Vector2(r * 0.24, -r * 0.16), r * 0.44, water)
	# звёздочка
	_star(ci, center + Vector2(r * 0.95, -r * 1.35), r * 0.32, GameTheme.g("copper_hi"))


static func _star(ci: CanvasItem, c: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var a := deg_to_rad(-90.0 + 45.0 * i)
		var rr := s if i % 2 == 0 else s * 0.3
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)


func _draw() -> void:
	if not clear_bg:
		draw_rect(Rect2(Vector2.ZERO, size), GameTheme.c("bg"))
	var font := get_theme_default_font()
	var cx := size.x / 2.0
	var cy := size.y / 2.0 + 60.0  # весь знак с надписью — по центру экрана
	draw_mark(self, Vector2(cx, cy - 130.0), 40.0)
	# название
	var big := 66
	var w := font.get_string_size(TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	draw_string(font, Vector2(cx - w / 2.0, cy + 10.0), TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, big, GameTheme.c("text"))
	# медная черта, как хомут на трубе
	var half := minf(w / 2.0, size.x * 0.4)
	draw_line(Vector2(cx - half, cy + 42.0), Vector2(cx + half, cy + 42.0), GameTheme.g("copper"), 4.0)
	# STUDIO вразрядку
	var small := 30
	var gap := 14.0
	var widths := []
	var total := 0.0
	for ch in SUB:
		var cw := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		widths.append(cw)
		total += cw
	total += gap * (SUB.length() - 1)
	var x := cx - total / 2.0
	for i in SUB.length():
		draw_string(font, Vector2(x, cy + 92.0), SUB[i], HORIZONTAL_ALIGNMENT_LEFT, -1, small, GameTheme.g("copper_hi"))
		x += float(widths[i]) + gap
