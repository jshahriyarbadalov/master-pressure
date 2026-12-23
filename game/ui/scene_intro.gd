## Сценка «мастер приехал» (T-61, часть 3, 1.0.14): перед первым входом в главу и перед боссом.
## Фургон подъезжает, мастер идёт к двери, дверь открывается — и начинается заказ. 2,4 с,
## касание пропускает, в настройках выключается («Сценки»).
## Время считается вручную с ограничением шага, как в studio_intro.gd: медленный кадр
## загрузки уровня не «проматывает» сценку.
extends Control

const GameTheme = preload("res://game/ui/game_theme.gd")
const Art = preload("res://game/ui/scene_art.gd")

signal finished

const TIME := 2.4
const FADE := 0.22
const SKIP_FADE := 0.12
const MAX_STEP := 1.0 / 30.0
const T_STOP := 0.85     ## фургон остановился
const T_DOOR := 1.55     ## дверь открывается
const T_IN := 1.95       ## мастер вошёл

var chapter := 0   ## номер главы в паке (0 — Ясамал … 10 — Балат)
var boss := -1     ## номер босса; -1 — сценка главы
var small := ""    ## строка над названием: «Глава 3» или «БОСС-ЗАКАЗ»
var big := ""      ## название района или имя босса
var _t := 0.0
var _leave_at := TIME - FADE
var _leave_len := FADE
var _done := false


func setup(ch: int, boss_i: int, small_text: String, big_text: String) -> void:
	chapter = ch
	boss = boss_i
	small = small_text
	big = big_text


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	if _done:
		return
	_t += minf(delta, MAX_STEP)
	modulate.a = 1.0 - clampf((_t - _leave_at) / _leave_len, 0.0, 1.0)
	queue_redraw()
	if _t >= _leave_at + _leave_len:
		_finish()


func shown_time() -> float:
	return _t


func _gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed)
	if tap:
		accept_event()
		skip()


## Касание: быстро погасить. Заказ под сценкой уже готов.
func skip() -> void:
	if _t < _leave_at:
		_leave_at = _t
		_leave_len = SKIP_FADE


## Убрать без сигнала: игрок ушёл в меню или открыл другой заказ.
func abort() -> void:
	_done = true
	visible = false
	queue_free()


func _finish() -> void:
	_done = true
	visible = false
	finished.emit()
	queue_free()


static func _ease(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)


func _draw() -> void:
	var sea_road := chapter == 9  # Нефтяные Камни: едем по эстакаде
	var u := size.x / 720.0
	var ground := roundf(size.y * 0.68)
	# небо: сверху темнее, у горизонта светлее
	var bands := 4  # плавный переход: цвет задан в углах полос
	for k in bands:
		var f0 := float(k) / bands
		var f1 := float(k + 1) / bands
		var c0 := GameTheme.c("bg").lerp(GameTheme.g("glass"), 0.75 * f0 * f0)
		var c1 := GameTheme.c("bg").lerp(GameTheme.g("glass"), 0.75 * f1 * f1)
		draw_polygon(PackedVector2Array([Vector2(0, ground * f0), Vector2(size.x, ground * f0), Vector2(size.x, ground * f1), Vector2(0, ground * f1)]),
			PackedColorArray([c0, c0, c1, c1]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + chapter
	for k in 34:  # звёзды
		var p := Vector2(rng.randf() * size.x, rng.randf() * ground * 0.66)
		draw_circle(p, (1.2 + (k % 3) * 0.6) * u, GameTheme.g("shine", 0.35 + 0.3 * sin(_t * 3.0 + k)))
	# земля
	draw_rect(Rect2(0, ground, size.x, size.y - ground), GameTheme.c("water_lo").darkened(0.25) if sea_road else GameTheme.g("glass_dry").darkened(0.25))
	draw_set_transform(Vector2(size.x / 2.0, ground), 0.0, Vector2(u, u))
	var open_k := _ease((_t - T_DOOR) / 0.22)
	if boss >= 0:
		Art.building(self, boss, open_k, _t)
	else:
		Art.district(self, chapter, _t)
		Art.house(self, chapter, open_k, _t)
	# дорога
	draw_rect(Rect2(-380, 0, 760, 62), GameTheme.g("copper").darkened(0.45) if sea_road else GameTheme.g("outline").lightened(0.10))
	draw_line(Vector2(-380, 0), Vector2(380, 0), GameTheme.g("outline"), 5)
	draw_line(Vector2(-380, 62), Vector2(380, 62), GameTheme.g("outline"), 5)
	if sea_road:
		for k in 9:
			draw_rect(Rect2(-352 + k * 86, 64, 14, 130), GameTheme.g("copper").darkened(0.5))
		Art.sea(self, 176, 60, _t)
		draw_rect(Rect2(-380, 230, 760, 900), GameTheme.c("water_lo"))
	else:
		for k in 10:
			draw_rect(Rect2(-372 + k * 80, 34, 42, 5), GameTheme.c("paper", 0.5))
		Art.underground(self, Art.BOSS_X if boss >= 0 else Art.HOUSE_X, open_k, _t)
	# фургон и мастер
	var door_x := Art.BOSS_X if boss >= 0 else Art.HOUSE_X
	var stop_x := door_x - 176.0
	var vk := _ease(_t / T_STOP)
	var vx := lerpf(-560.0, stop_x, vk)
	Art.van(self, vx, clampf(1.0 - _t / T_STOP, 0.0, 1.0), _t, _t < T_STOP + 0.06)
	if _t >= T_STOP + 0.06 and _t < T_IN:
		var wk := clampf((_t - T_STOP - 0.06) / (T_IN - 0.15 - T_STOP - 0.06), 0.0, 1.0)
		var ik := clampf((_t - T_IN + 0.15) / 0.15, 0.0, 1.0)  # шагнул за порог
		Art.master(self, lerpf(stop_x + 78.0, door_x, wk), lerpf(14.0, 0.0, wk), wk * 13.0, lerpf(1.0, 0.86, wk) * (1.0 - 0.25 * ik))
	if chapter in Art.SNOW_CHAPTERS:
		for k in 60:
			var sx := fposmod(k * 97.3 + 26.0 * sin(_t * 1.2 + k) - _t * 60.0, 760.0) - 380.0
			var sy := fposmod(k * 53.7 + _t * (110.0 + 12 * (k % 5)), 640.0) - 560.0
			draw_circle(Vector2(sx, sy), 2.4 + (k % 3), GameTheme.c("light", 0.75))
	draw_set_transform(Vector2.ZERO)
	_draw_title(u)


func _draw_title(u: float) -> void:
	var font := get_theme_default_font()
	var k := _ease((_t - 0.1) / 0.35)
	var y := size.y * 0.135 - 20.0 * u * (1.0 - k)
	var gold := boss >= 0
	var fs := int(30 * u)
	var w := font.get_string_size(small, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2((size.x - w) / 2.0, y), small, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GameTheme.c("gold" if gold else "text_dim", k))
	fs = int(62 * u)
	while fs > 22 * u and font.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x * 0.9:
		fs -= 2
	w = font.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var by := y + 72.0 * u
	draw_string_outline(font, Vector2((size.x - w) / 2.0, by), big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(8 * u), GameTheme.g("outline", k))
	draw_string(font, Vector2((size.x - w) / 2.0, by), big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GameTheme.c("text", k))
	var half := minf(w / 2.0, size.x * 0.4) * k
	draw_line(Vector2(size.x / 2.0 - half, by + 26 * u), Vector2(size.x / 2.0 + half, by + 26 * u), GameTheme.c("gold") if gold else GameTheme.g("copper"), 4.0 * u)
