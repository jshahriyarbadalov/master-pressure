## Рисунки сценок (T-61, часть 3, 1.0.14): районы глав, здания боссов,
## фургон и сам мастер. Только кодом, цвета из GameTheme.
## Координаты местные: x от −360 до 360 (0 — середина экрана), земля — y = 0, вверх — минус.
## Масштаб и сдвиг ставит scene_intro.gd через draw_set_transform.
## Новая глава = ветка в district() и в building() (тест следит, что рисуются все).
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")
const CityView = preload("res://game/ui/city_view.gd")
const Face = preload("res://game/ui/face.gd")

const HOUSE_X := 168.0      ## дверь дома клиента (сценка главы)
const BOSS_X := 96.0        ## дверь большого здания (сценка босса)
const SEA_CHAPTERS := [2, 4, 6, 8, 9]  ## за дорогой — море
const SNOW_CHAPTERS := [6, 11]


## ---------- простые детали ----------

static func box(ci: CanvasItem, x: float, y: float, w: float, h: float, col: Color, lw := 3.0) -> void:
	var r := Rect2(x, y, w, h)
	ci.draw_rect(r, col)
	ci.draw_rect(r, GameTheme.g("outline"), false, lw)


static func poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, lw := 3.0) -> void:
	ci.draw_colored_polygon(pts, col)
	var o := pts.duplicate()
	o.append(pts[0])
	o.append(pts[1])
	ci.draw_polyline(o, GameTheme.g("outline"), lw, true)


## Окна сеткой: какие горят — решает зерно, пара окон мигает.
static func windows(ci: CanvasItem, x: float, y: float, w: float, h: float, cols: int, rows: int, seed_v: int, t: float, share := 0.55) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var cw := w / cols
	var rh := h / rows
	for j in rows:
		for i in cols:
			var lit := rng.randf() < share
			var blink := rng.randf() < 0.08 and fposmod(t + rng.randf() * 3.0, 3.0) < 0.4
			var col := GameTheme.g("copper_hi", 0.75) if lit and not blink else GameTheme.g("outline", 0.45)
			ci.draw_rect(Rect2(x + i * cw + cw * 0.22, y + j * rh + rh * 0.22, cw * 0.56, rh * 0.56), col)


static func dome(ci: CanvasItem, x: float, y: float, rx: float, ry: float, col: Color) -> void:
	var p := PackedVector2Array()
	for k in 21:
		var a := PI + PI * k / 20.0
		p.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	poly(ci, p, col)


## Стрельчатая арка (проём): светлая внутри.
static func arch(ci: CanvasItem, x: float, y: float, w: float, h: float, col: Color) -> void:
	poly(ci, PackedVector2Array([Vector2(x - w / 2, y), Vector2(x - w / 2, y - h * 0.62), Vector2(x - w * 0.3, y - h * 0.86), Vector2(x, y - h),
		Vector2(x + w * 0.3, y - h * 0.86), Vector2(x + w / 2, y - h * 0.62), Vector2(x + w / 2, y)]), col, 2.5)


## Купол-луковка с крестом-шпилем: x, y — середина основания, r — полуширина, h — высота.
static func onion(ci: CanvasItem, x: float, y: float, r: float, h: float, col: Color) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for q in [[0.72, 0.0], [0.98, 0.14], [1.0, 0.30], [0.82, 0.48], [0.46, 0.64], [0.18, 0.80], [0.05, 0.95]]:
		left.append(Vector2(x - r * float(q[0]), y - h * float(q[1])))
		right.append(Vector2(x + r * float(q[0]), y - h * float(q[1])))
	right.reverse()
	ci.draw_line(Vector2(x, y - h * 0.9), Vector2(x, y - h - 16), GameTheme.g("outline"), 4)
	ci.draw_circle(Vector2(x, y - h - 16), 4.5, GameTheme.c("gold"))
	poly(ci, left + right, col, 3.0)
	ci.draw_line(Vector2(x - r * 0.62, y - h * 0.12), Vector2(x - r * 0.62, y - h * 0.40), GameTheme.c("light", 0.45), 3.5)


## Шапка снега на крыше: полоса с волнистым нижним краем.
static func snow_cap(ci: CanvasItem, x: float, y: float, w: float) -> void:
	var p := PackedVector2Array([Vector2(x - 3, y), Vector2(x, y - 11), Vector2(x + w, y - 11), Vector2(x + w + 3, y)])
	var n := maxi(3, int(w / 16))
	for k in range(n, -1, -1):
		p.append(Vector2(x + w * k / n, y + (7 if k % 2 == 0 else 1)))
	poly(ci, p, GameTheme.c("light"), 2.5)


## Уличный фонарь.
static func lantern(ci: CanvasItem, x: float, h: float, t: float) -> void:
	ci.draw_circle(Vector2(x, -h), 30 + 2 * sin(t * 2.0 + x), GameTheme.c("gold", 0.18))
	ci.draw_line(Vector2(x, 0), Vector2(x, -h + 12), GameTheme.g("outline"), 8)
	poly(ci, PackedVector2Array([Vector2(x - 9, -h + 14), Vector2(x - 13, -h - 10), Vector2(x + 13, -h - 10), Vector2(x + 9, -h + 14)]), GameTheme.c("gold"), 3.0)
	poly(ci, PackedVector2Array([Vector2(x - 16, -h - 10), Vector2(x, -h - 24), Vector2(x + 16, -h - 10)]), GameTheme.g("glass_dry"), 3.0)


static func palm(ci: CanvasItem, x: float, y: float, h: float, t: float) -> void:
	var top := Vector2(x + 8 + 3 * sin(t * 1.3 + x), y - h)
	ci.draw_line(Vector2(x, y), top, GameTheme.g("outline"), 13)
	ci.draw_line(Vector2(x, y), top, GameTheme.f("c_brown"), 7)
	for k in 6:
		var a := PI + PI * (k + 0.5) / 6.0
		var tip := top + Vector2(cos(a) * 46, sin(a) * 22 + 20)
		var mid := top + Vector2(cos(a) * 26, sin(a) * 26)
		poly(ci, PackedVector2Array([top, mid + Vector2(0, -5), tip, mid + Vector2(0, 6)]), GameTheme.f("c_green"), 2.0)


static func cypress(ci: CanvasItem, x: float, y: float, h: float) -> void:
	var p := PackedVector2Array()
	for k in 19:
		var a := TAU * k / 19.0 - PI / 2
		p.append(Vector2(x + cos(a) * h * 0.13 * (1.0 + 0.35 * sin(a)), y - h * 0.52 + sin(a) * h * 0.48))
	box(ci, x - 4, y - h * 0.1, 8, h * 0.1, GameTheme.f("c_brown"), 2.0)
	poly(ci, p, GameTheme.f("c_green").darkened(0.35))


static func derrick(ci: CanvasItem, x: float, y: float, h: float) -> void:
	var o := GameTheme.g("outline")
	var c := GameTheme.g("copper")
	for q in [[o, 9.0], [c, 4.5]]:
		ci.draw_line(Vector2(x - h * 0.17, y), Vector2(x - 6, y - h), q[0], q[1], true)
		ci.draw_line(Vector2(x + h * 0.17, y), Vector2(x + 6, y - h), q[0], q[1], true)
		for k in 5:
			var f0 := k / 5.0
			var f1 := (k + 1) / 5.0
			var w0 := lerpf(h * 0.17, 6, f0)
			var w1 := lerpf(h * 0.17, 6, f1)
			ci.draw_line(Vector2(x - w0, y - h * f0), Vector2(x + w1, y - h * f1), q[0], q[1] * 0.7, true)
			ci.draw_line(Vector2(x + w0, y - h * f0), Vector2(x - w1, y - h * f1), q[0], q[1] * 0.7, true)
	box(ci, x - 11, y - h - 12, 22, 12, GameTheme.g("copper_hi"), 2.5)


## Качалка: балансир кивает.
static func pumpjack(ci: CanvasItem, x: float, y: float, t: float) -> void:
	var a := 0.22 * sin(t * 2.6 + x)
	poly(ci, PackedVector2Array([Vector2(x - 22, y), Vector2(x, y - 62), Vector2(x + 22, y)]), GameTheme.g("copper"))
	var c := Vector2(x, y - 62)
	var d := Vector2.from_angle(a)
	ci.draw_line(c - d * 48, c + d * 52, GameTheme.g("outline"), 15)
	ci.draw_line(c - d * 45, c + d * 49, GameTheme.g("copper_hi"), 8)
	poly(ci, PackedVector2Array([c + d * 46 + Vector2(0, -16), c + d * 64 + Vector2(0, -4), c + d * 62 + Vector2(0, 14), c + d * 46 + Vector2(0, 16)]), GameTheme.g("copper"))
	ci.draw_line(c + d * 60 + Vector2(0, 12), Vector2(x + 60, y), GameTheme.g("outline"), 4)
	ci.draw_circle(c - d * 40 + Vector2(0, 12), 13, GameTheme.g("outline"))
	ci.draw_circle(c - d * 40 + Vector2(0, 12), 9, GameTheme.g("copper"))


static func helicopter(ci: CanvasItem, p: Vector2, t: float) -> void:
	p += Vector2(0, 5 * sin(t * 3.0))
	ci.draw_line(p + Vector2(20, -2), p + Vector2(74, -12), GameTheme.g("outline"), 12)
	ci.draw_line(p + Vector2(20, -2), p + Vector2(72, -11), GameTheme.f("c_orange"), 6)
	poly(ci, Face._ell(p, 34, 20), GameTheme.f("c_orange"))
	poly(ci, Face._ell(p + Vector2(-14, -3), 14, 11), GameTheme.c("water_hi"), 2.0)
	ci.draw_line(p + Vector2(0, -20), p + Vector2(0, -28), GameTheme.g("outline"), 5)
	var bl := 64.0 * absf(cos(t * 22.0)) + 8.0
	ci.draw_line(p + Vector2(-bl, -29), p + Vector2(bl, -29), GameTheme.g("shine", 0.8), 4)
	ci.draw_line(p + Vector2(-24, 27), p + Vector2(22, 27), GameTheme.g("outline"), 5)


static func flag(ci: CanvasItem, x: float, y: float, h: float, col: Color, t: float) -> void:
	ci.draw_line(Vector2(x, y), Vector2(x, y - h), GameTheme.g("outline"), 6)
	ci.draw_line(Vector2(x, y), Vector2(x, y - h), GameTheme.g("shine"), 2.5)
	var up := PackedVector2Array()
	var dn := PackedVector2Array()
	for k in 7:
		var wx := x + k * 8.0
		var wy := y - h + 3 + 3.0 * sin(t * 6.0 - k * 0.9) * k / 6.0
		up.append(Vector2(wx, wy))
		dn.append(Vector2(wx, wy + 28))
	dn.reverse()
	poly(ci, up + dn, col, 2.5)


## Море за дорогой: полоса с волной и бликами.
static func sea(ci: CanvasItem, y: float, h: float, t: float) -> void:
	ci.draw_rect(Rect2(-380, y, 760, h), GameTheme.c("water_lo"))
	var pts := PackedVector2Array()
	for k in 49:
		var x := -380.0 + 760.0 * k / 48.0
		pts.append(Vector2(x, y + sin(x * 0.05 + t * 2.0) * 3.0))
	ci.draw_polyline(pts, GameTheme.c("water_hi"), 3.5, true)
	for k in 9:
		var bx := fposmod(k * 113.0 + t * 26.0, 740.0) - 370.0
		var by := y + h * (0.25 + 0.6 * fposmod(k * 0.37, 1.0))
		ci.draw_line(Vector2(bx, by), Vector2(bx + 26, by), GameTheme.c("water_hi", 0.4), 2.5)


## Дальние дома — силуэты, чтобы за достопримечательностью не было пусто.
static func skyline(ci: CanvasItem, y: float, hmax: float, seed_v: int, t: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var x := -370.0
	while x < 370.0:
		var w := rng.randf_range(52, 96)
		var h := rng.randf_range(hmax * 0.45, hmax)
		box(ci, x, y - h, w, h, GameTheme.g("glass_dry"), 2.0)
		windows(ci, x + 5, y - h + 6, w - 10, h - 12, int(w / 18), maxi(2, int(h / 22)), rng.randi(), t, 0.32)
		x += w + rng.randf_range(0, 10)


## ---------- районы глав ----------

static func district(ci: CanvasItem, ch: int, t: float) -> void:
	var glass := GameTheme.g("glass")
	var stone := GameTheme.f("skin2").darkened(0.25)
	match ch:
		0:  # Ясамал: многоэтажки
			skyline(ci, 0, 170, 11, t)
			for q in [[-330, 300, 104], [-206, 390, 112], [-74, 330, 100]]:
				box(ci, q[0], -q[1], q[2], q[1], glass)
				windows(ci, q[0] + 8, -q[1] + 12, q[2] - 16, q[1] - 24, 5, int(q[1] / 30), int(q[1]), t)
				box(ci, q[0] + 14, -q[1] - 16, 26, 16, GameTheme.g("glass_dry"), 2.5)
		1:  # Ичеришехер: Девичья башня и крепостная стена
			skyline(ci, 0, 120, 12, t)
			box(ci, -360, -96, 720, 96, stone.darkened(0.18))
			for k in 19:
				box(ci, -360 + k * 39, -116, 24, 20, stone.darkened(0.18), 2.5)
			box(ci, -120, -300, 46, 300, stone.darkened(0.08))
			poly(ci, PackedVector2Array([Vector2(-262, 0), Vector2(-256, -330), Vector2(-112, -330), Vector2(-106, 0)]), stone)
			for k in 13:
				ci.draw_line(Vector2(-257, -312 + k * 24), Vector2(-111, -312 + k * 24), stone.darkened(0.3), 4)
			for k in 4:
				ci.draw_rect(Rect2(-190, -290 + k * 66, 12, 26), GameTheme.g("copper_hi", 0.85))
		2:  # Бульвар: колесо обозрения, пальмы, море
			var c := Vector2(-170, -236)
			for a in 2:
				ci.draw_line(c, Vector2(-240 + a * 140, -20), GameTheme.g("outline"), 13)
				ci.draw_line(c, Vector2(-240 + a * 140, -20), glass.lightened(0.2), 6)
			ci.draw_arc(c, 150, 0, TAU, 64, GameTheme.g("outline"), 12, true)
			ci.draw_arc(c, 150, 0, TAU, 64, GameTheme.g("copper"), 6, true)
			for k in 12:
				var d := Vector2.from_angle(TAU * k / 12.0 + t * 0.35)
				ci.draw_line(c, c + d * 148, glass.lightened(0.15), 2.5, true)
				var g := c + d * 150
				poly(ci, Face._round_rect(g + Vector2(-13, -4), g + Vector2(13, 20), 7), GameTheme.f(["c_red", "c_yellow", "c_teal"][k % 3]), 2.5)
			ci.draw_circle(c, 15, GameTheme.g("copper_hi"))
			for x in [-330, 40, 318]:
				palm(ci, x, -8, 150, t)
		3:  # Низами: дом с аркадой, фонари, фонтан
			skyline(ci, 0, 200, 13, t)
			box(ci, -340, -236, 400, 236, stone)
			box(ci, -350, -252, 420, 18, stone.lightened(0.12))
			windows(ci, -330, -226, 380, 100, 9, 2, 33, t, 0.7)
			for k in 6:
				arch(ci, -306 + k * 66, 0, 46, 104, GameTheme.g("copper_hi", 0.55).blend(GameTheme.g("glass_dry", 0.2)))
			for k in 7:
				var ph := fposmod(t * 1.1 + k * 0.14, 1.0)
				var s := (k - 3) * 11.0
				ci.draw_circle(Vector2(-110 + s * ph * 1.6, -26 - 92 * sin(ph * PI)), 6 - 2 * ph, GameTheme.c("water_hi", 0.9))
			poly(ci, PackedVector2Array([Vector2(-164, -24), Vector2(-56, -24), Vector2(-72, 0), Vector2(-148, 0)]), glass)
		4:  # Хазар: дача с садом у моря
			dome(ci, -70, -60, 46, 46, GameTheme.c("gold"))  # солнце садится в море
			sea(ci, -62, 62, t)
			for q in [[-330, 210], [-282, 260], [-232, 190], [20, 230], [330, 250]]:
				cypress(ci, q[0], 0, q[1])
			for k in 10:
				box(ci, -200 + k * 22, -44, 10, 44, GameTheme.c("paper"), 2.0)
			ci.draw_line(Vector2(-200, -30), Vector2(8, -30), GameTheme.g("outline"), 7)
			ci.draw_line(Vector2(-200, -30), Vector2(8, -30), GameTheme.c("paper"), 3)
		5:  # Flame Towers
			skyline(ci, 0, 130, 15, t)
			CityView._flames(ci, Vector2(-96, 0), 430, t)
		6:  # Баилово: зимняя бухта, краны порта, флагшток
			sea(ci, -70, 70, t)
			for x in [-300, -170]:
				for q in [[GameTheme.g("outline"), 13.0], [GameTheme.g("copper"), 7.0]]:
					ci.draw_line(Vector2(x, -40), Vector2(x, -250), q[0], q[1])
					ci.draw_line(Vector2(x - 34, -232), Vector2(x + 104, -262), q[0], q[1] * 0.8)
				ci.draw_line(Vector2(x + 88, -258), Vector2(x + 88, -170 + 10 * sin(t * 1.5 + x)), GameTheme.g("shine", 0.7), 2.5)
				box(ci, x - 14, -262, 28, 26, glass)
			poly(ci, PackedVector2Array([Vector2(-250, -52), Vector2(-60, -52), Vector2(-84, -20), Vector2(-228, -20)]), GameTheme.f("c_red"))
			box(ci, -232, -92, 60, 40, GameTheme.c("paper"))
			flag(ci, 20, 0, 330, GameTheme.c("water_hi"), t)
		7:  # Сабунчу: вышки и качалки
			skyline(ci, 0, 90, 17, t)
			derrick(ci, -290, 0, 300)
			derrick(ci, -160, 0, 370)
			derrick(ci, -30, 0, 270)
			pumpjack(ci, -226, 0, t)
			pumpjack(ci, -92, 0, t + 1.0)
		8:  # Шихово: маяк, пляжные зонты
			var lamp := Vector2(-190, -330)
			var a := sin(t * 1.4) * 0.5
			for s in [0.0, PI]:
				var d := Vector2.from_angle(a + s)
				ci.draw_colored_polygon(PackedVector2Array([lamp, lamp + d.rotated(-0.09) * 420, lamp + d.rotated(0.09) * 420]), GameTheme.c("gold", 0.22))
			sea(ci, -76, 76, t)
			poly(ci, PackedVector2Array([Vector2(-236, 0), Vector2(-216, -300), Vector2(-164, -300), Vector2(-144, 0)]), GameTheme.c("paper"))
			for k in 3:
				var f0 := 0.12 + k * 0.32
				var w0 := lerpf(46, 26, f0)
				var w1 := lerpf(46, 26, f0 + 0.15)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-190 - w0, -300 * f0), Vector2(-190 - w1, -300 * (f0 + 0.15)), Vector2(-190 + w1, -300 * (f0 + 0.15)), Vector2(-190 + w0, -300 * f0)]), GameTheme.f("c_red"))
			box(ci, -224, -312, 68, 12, glass)
			box(ci, -210, -348, 40, 36, GameTheme.c("gold"))
			dome(ci, -190, -348, 26, 22, GameTheme.f("c_red"))
			for q in [[-60, "c_yellow"], [20, "c_teal"]]:
				ci.draw_line(Vector2(q[0], 0), Vector2(q[0], -80), GameTheme.g("outline"), 6)
				dome(ci, q[0], -72, 48, 30, GameTheme.f(q[1]))
		9:  # Нефтяные Камни: вышки в море, вертолёт
			derrick(ci, -270, -40, 330)
			derrick(ci, -120, -40, 260)
			for x in [-326, -270, -214, -164, -120, -76]:
				ci.draw_line(Vector2(x, -44), Vector2(x, 20), GameTheme.g("outline"), 9)
			box(ci, -340, -52, 290, 14, GameTheme.g("copper"))
			helicopter(ci, Vector2(-20 + 24 * sin(t * 0.8), -320), t)
			sea(ci, -30, 60, t)
		11:  # Арбат: особняки под снегом, за ними храм с луковками, фонари
			skyline(ci, 0, 150, 41, t)
			box(ci, -232, -262, 150, 262, GameTheme.c("paper"), 3.5)
			for q in [[-206, 24, 78, "c_green"], [-108, 24, 78, "c_green"], [-157, 34, 116, "c_blue"]]:
				box(ci, float(q[0]) - 13, -300 if q[1] == 24 else -330, 26, 70, GameTheme.c("paper"), 3.0)
				onion(ci, q[0], -298 if q[1] == 24 else -328, q[1], q[2], GameTheme.f(q[3]))
			var cols11 := ["c_yellow", "c_teal", "c_pink"]
			for k in 3:
				var x := -358.0 + k * 142
				var h := 190.0 + 22 * (k % 2)
				box(ci, x, -h, 138, h, GameTheme.f(cols11[k]).darkened(0.2), 3.5)
				for j in 3:  # белые наличники
					for i in 3:
						box(ci, x + 14 + i * 40, -h + 18 + j * 54, 30, 38, GameTheme.c("paper"), 2.0)
						ci.draw_rect(Rect2(x + 19 + i * 40, -h + 23 + j * 54, 20, 28), GameTheme.c("gold", 0.9) if (i + j + k) % 3 != 0 else GameTheme.g("outline", 0.6))
				snow_cap(ci, x - 4, -h, 146)
			lantern(ci, -288, 128, t)
			lantern(ci, 34, 128, t + 1.0)
		12:  # Ковент-Гарден: кирпичные дома с белыми крыльцами, телефонная будка, автобус
			skyline(ci, 0, 170, 51, t)
			for k in 4:
				var x := -366.0 + k * 106
				var brick := GameTheme.f("c_red" if k % 2 == 0 else "c_brown").darkened(0.28)
				box(ci, x, -250, 104, 250, brick, 3.5)
				box(ci, x + 20, -284, 24, 34, brick.darkened(0.2), 3.0)  # труба с горшками
				for q in 2:
					box(ci, x + 22 + q * 11, -296, 8, 12, GameTheme.g("copper"), 2.0)
				box(ci, x - 2, -258, 108, 10, GameTheme.c("paper"), 2.5)
				for j in 3:
					for i in 2:
						box(ci, x + 14 + i * 44, -238 + j * 60, 32, 42, GameTheme.c("paper"), 2.0)
						ci.draw_rect(Rect2(x + 19 + i * 44, -233 + j * 60, 22, 32), GameTheme.c("gold", 0.9) if (i * 2 + j + k) % 3 != 0 else GameTheme.g("outline", 0.6))
			box(ci, 22, -112, 46, 112, GameTheme.f("c_red"), 3.5)  # телефонная будка
			box(ci, 18, -124, 54, 14, GameTheme.f("c_red").darkened(0.12), 3.0)
			for j in 4:
				for i in 2:
					ci.draw_rect(Rect2(29 + i * 17, -100 + j * 21, 14, 17), GameTheme.c("paper_light", 0.9))
			lantern(ci, -154, 120, t)
		13:  # Бруклин: дома из бурого камня с крыльцами, баки на крышах, вдали подвесной мост
			skyline(ci, -60, 210, 61, t)
			for tx in [-250.0, -20.0]:
				box(ci, tx - 20, -400, 40, 400, GameTheme.f("skin2").darkened(0.35), 3.5)
				for i in [-1.0, 1.0]:
					arch(ci, tx + i * 8, -270, 11, 90, GameTheme.g("outline", 0.8))
			var cable := PackedVector2Array()
			for k in 25:  # трос провисает между башнями
				var fk := k / 24.0
				var cx := lerpf(-480, 210, fk)
				var near := minf(absf(cx + 250), absf(cx + 20)) / 115.0
				cable.append(Vector2(cx, -396 + 130 * (1.0 - pow(1.0 - minf(1.0, near), 2.0))))
				ci.draw_line(cable[k], Vector2(cx, -232), GameTheme.g("copper", 0.7), 2.0)
			ci.draw_polyline(cable, GameTheme.g("copper"), 5.0, true)
			ci.draw_line(Vector2(-380, -230), Vector2(380, -230), GameTheme.g("outline"), 13)
			for k in 3:
				var x := -360.0 + k * 134
				var brown := GameTheme.f(["c_brown", "c_red", "c_brown"][k]).darkened(0.24 + 0.1 * (k / 2))
				var h := 214.0 + 18 * (k % 2)
				box(ci, x, -h, 130, h, brown, 3.5)
				box(ci, x - 4, -h - 14, 138, 16, brown.lightened(0.15), 3.0)  # карниз
				for j in 3:
					for i in 3:
						if j == 2 and i == 1:
							continue
						box(ci, x + 14 + i * 38, -h + 16 + j * 58, 26, 40, GameTheme.c("gold", 1.0).darkened(0.08 if (i + 2 * j + k) % 3 != 0 else 0.7), 2.5)
				box(ci, x + 50, -70, 30, 46, brown.darkened(0.35), 2.5)
				for j in 3:  # крыльцо ступенями
					box(ci, x + 46 - j * 6, -24 + j * 8, 38 + j * 12, 8, brown.lightened(0.25), 2.0)
			for q in [[-296, -228], [-28, -228]]:  # бак для воды на крыше
				for s in [-1.0, 1.0]:
					ci.draw_line(Vector2(q[0] + s * 16, q[1]), Vector2(q[0] + s * 16, q[1] - 26), GameTheme.g("outline"), 5)
				box(ci, q[0] - 24, q[1] - 72, 48, 48, GameTheme.g("copper").darkened(0.25), 3.0)
				poly(ci, PackedVector2Array([Vector2(q[0] - 29, q[1] - 72), Vector2(q[0], q[1] - 98), Vector2(q[0] + 29, q[1] - 72)]), GameTheme.g("copper"), 3.0)
		_:  # Балат: цветные дома, вдали Айя-София
			CityView._sophia(ci, Vector2(-150, -120), 330, t)
			var cols := ["c_red", "c_yellow", "c_teal", "c_pink", "c_blue", "c_orange"]
			for k in 6:
				var x := -350.0 + k * 74
				var h := 176.0 + 34 * fposmod(k * 0.618, 1.0) * 2
				box(ci, x, -h, 74, h, GameTheme.f(cols[k]).darkened(0.18))
				poly(ci, PackedVector2Array([Vector2(x - 3, -h), Vector2(x + 37, -h - 26), Vector2(x + 77, -h)]), GameTheme.f("c_brown"))
				box(ci, x + 14, -h + 26, 46, 48, GameTheme.f(cols[k]), 2.5)  # эркер
				windows(ci, x + 16, -h + 30, 42, 40, 2, 1, k + 5, t, 0.9)
				windows(ci, x + 10, -h + 88, 54, 60, 2, 1, k + 50, t, 0.6)


## Дом клиента: двухэтажный, дверь на HOUSE_X.
static func house(ci: CanvasItem, ch: int, open_k: float, t: float) -> void:
	var cols := ["c_orange", "c_brown", "c_pink", "c_yellow", "c_green", "c_purple", "c_blue", "c_brown", "c_teal", "c_orange", "c_blue", "c_orange", "c_pink", "c_brown"]
	var wall := GameTheme.f(cols[ch % cols.size()]).darkened(0.12)
	var x := HOUSE_X
	box(ci, x - 104, -218, 208, 218, wall, 4.0)
	poly(ci, PackedVector2Array([Vector2(x - 124, -216), Vector2(x - 78, -286), Vector2(x + 78, -286), Vector2(x + 124, -216)]), GameTheme.f("c_red").darkened(0.25), 4.0)
	box(ci, x + 34, -322, 26, 48, wall.darkened(0.2))
	for s in [-1.0, 1.0]:
		var lit := 0.35 + 0.6 * open_k  # мастер вошёл — в доме зажёгся свет
		box(ci, x + s * 58 - 24, -186, 48, 52, GameTheme.c("gold", 1.0).darkened(1.0 - lit), 3.5)
		ci.draw_line(Vector2(x + s * 58, -186), Vector2(x + s * 58, -134), GameTheme.g("outline"), 3)
		box(ci, x + s * 72 - 17, -94, 34, 44, GameTheme.c("gold", 1.0).darkened(1.0 - lit), 3.5)
	door(ci, x, 58, 100, open_k)
	if ch in SNOW_CHAPTERS:
		poly(ci, PackedVector2Array([Vector2(x - 126, -214), Vector2(x - 80, -290), Vector2(x + 80, -290), Vector2(x + 126, -214), Vector2(x + 96, -226), Vector2(x + 60, -218), Vector2(x, -228), Vector2(x - 60, -218), Vector2(x - 96, -226)]), GameTheme.c("light"), 3.0)


## Дверь: k = 0 закрыта, 1 — открыта, внутри свет.
static func door(ci: CanvasItem, x: float, w: float, h: float, k: float) -> void:
	box(ci, x - w / 2 - 7, -h - 7, w + 14, h + 7, GameTheme.c("paper_edge"), 3.0)
	box(ci, x - w / 2, -h, w, h, GameTheme.c("gold"), 3.0)
	var dw := w * (1.0 - 0.82 * k)
	poly(ci, PackedVector2Array([Vector2(x - w / 2, -h), Vector2(x - w / 2 + dw, -h + 7 * k), Vector2(x - w / 2 + dw, 0 + 5 * k), Vector2(x - w / 2, 0)]), GameTheme.f("c_brown"), 3.0)
	ci.draw_circle(Vector2(x - w / 2 + dw - 9 * (1.0 - 0.7 * k), -h * 0.46), 4, GameTheme.c("gold"))


## ---------- здания боссов ----------

static func building(ci: CanvasItem, b: int, open_k: float, t: float) -> void:
	var glass := GameTheme.g("glass")
	var stone := GameTheme.f("skin2").darkened(0.25)
	var white := GameTheme.c("paper")
	var x := BOSS_X
	match b:
		0:  # бизнес-центр
			skyline(ci, 0, 190, 21, t)
			box(ci, x - 200, -350, 150, 350, glass.darkened(0.1), 4.0)
			windows(ci, x - 192, -340, 134, 320, 6, 12, 71, t, 0.6)
			box(ci, x - 70, -480, 190, 480, glass, 4.0)
			windows(ci, x - 60, -466, 170, 330, 7, 12, 72, t, 0.65)
			box(ci, x - 86, -132, 222, 20, GameTheme.g("copper"), 3.5)
		1:  # караван-сарай
			skyline(ci, 0, 140, 22, t)
			box(ci, x - 300, -214, 560, 214, stone, 4.0)
			for k in 15:
				box(ci, x - 300 + k * 38.5, -236, 22, 22, stone, 3.0)
			for k in 4:
				for s in [-1.0, 1.0]:
					if k > 0 and absf(s * (30 + k * 64)) < 262:
						arch(ci, x + s * (30 + k * 64), 0, 48, 128, GameTheme.g("glass_dry"))
			box(ci, x - 62, -284, 124, 284, stone.lightened(0.1), 4.0)
			arch(ci, x, -112, 84, 130, GameTheme.g("copper"))
		2:  # яхт-клуб
			sea(ci, -80, 80, t)
			for q in [[-330, 1.0], [-232, 0.8]]:
				var sx := float(q[0]) + 4 * sin(t * 1.6 + q[0])
				var k: float = q[1]
				ci.draw_line(Vector2(sx, -40), Vector2(sx, -40 - 230 * k), GameTheme.g("outline"), 6)
				poly(ci, PackedVector2Array([Vector2(sx + 5, -58), Vector2(sx + 5, -40 - 226 * k), Vector2(sx + 80 * k, -58)]), white)
				poly(ci, PackedVector2Array([Vector2(sx - 40 * k, -46), Vector2(sx + 86 * k, -46), Vector2(sx + 64 * k, -22), Vector2(sx - 24 * k, -22)]), GameTheme.f("c_red"))
			box(ci, x - 130, -190, 330, 190, white, 4.0)
			box(ci, x - 90, -270, 230, 80, white, 4.0)
			for k in 5:
				ci.draw_circle(Vector2(x - 58 + k * 42, -230), 16, GameTheme.g("outline"))
				ci.draw_circle(Vector2(x - 58 + k * 42, -230), 11, GameTheme.g("copper_hi"))
			windows(ci, x - 124, -176, 90, 90, 2, 2, 73, t, 0.8)
			windows(ci, x + 60, -176, 130, 90, 3, 2, 74, t, 0.8)
			box(ci, x - 142, -202, 354, 14, GameTheme.f("c_blue"), 3.0)
			flag(ci, x + 100, -270, 110, GameTheme.f("c_red"), t)
		3:  # администрация: колонны и фронтон
			skyline(ci, 0, 170, 23, t)
			box(ci, x - 260, -230, 490, 230, stone.darkened(0.1), 4.0)
			windows(ci, x - 252, -222, 474, 200, 11, 3, 75, t, 0.6)
			box(ci, x - 150, -250, 300, 250, stone, 4.0)
			for k in 6:
				if k != 2 and k != 3:
					box(ci, x - 134 + k * 50, -232, 20, 232, white, 3.0)
			box(ci, x - 162, -262, 324, 18, white, 3.5)
			poly(ci, PackedVector2Array([Vector2(x - 170, -262), Vector2(x, -340), Vector2(x + 170, -262)]), white, 4.0)
			flag(ci, x, -334, 100, GameTheme.f("c_teal"), t)
		4:  # оранжерея дендрария
			for q in [[-330, 250], [-280, 200], [330, 230]]:
				cypress(ci, q[0], 0, q[1])
			for q in [[x - 160, 110.0, 190.0], [x + 160, 110.0, 190.0], [x, 140.0, 290.0]]:
				var gx: float = q[0]
				dome(ci, gx, -100, q[1], q[2] - 100, GameTheme.c("water_hi", 0.30))
				box(ci, gx - q[1], -100, q[1] * 2, 100, GameTheme.c("water_hi", 0.30))
				for k in range(-2, 3):
					ci.draw_line(Vector2(gx + k * q[1] * 0.4, 0), Vector2(gx + k * q[1] * 0.4, -100 - (q[2] - 100) * sqrt(maxf(0.0, 1.0 - pow(k * 0.4, 2)))), GameTheme.g("copper"), 4)
				ci.draw_line(Vector2(gx - q[1], -100), Vector2(gx + q[1], -100), GameTheme.g("copper"), 5)
			for px in [x - 190, x - 110, x + 110, x + 190]:
				palm(ci, px, 0, 104, t)
		5:  # башня пламени вблизи
			skyline(ci, 0, 150, 25, t)
			var tower := CityView._flame_poly(Vector2(x, 0), 330, 540, -60)
			poly(ci, tower, glass, 4.0)
			for j in 24:
				var f := (j + 1) / 25.0
				var half := CityView._flame_half_width(330, f) * 0.9
				var gl := 0.2 + 0.7 * pow(0.5 + 0.5 * sin(t * 4.0 - f * 9.0), 3.0)
				ci.draw_line(Vector2(x - 60 * f * f - half, -540 * f), Vector2(x - 60 * f * f + half, -540 * f), GameTheme.c("gold", gl), 5)
			box(ci, x - 80, -128, 160, 14, GameTheme.g("copper"), 3.0)
		6:  # каток
			sea(ci, -70, 70, t)
			box(ci, x - 230, -110, 440, 110, glass, 4.0)
			dome(ci, x - 10, -110, 236, 150, GameTheme.c("ice"))
			for k in 6:
				var a := PI * k / 6.0 + PI / 2
				ci.draw_line(Vector2(x - 10, -186) - Vector2.from_angle(a) * 42, Vector2(x - 10, -186) + Vector2.from_angle(a) * 42, GameTheme.f("c_blue"), 7, true)
			windows(ci, x - 220, -100, 150, 80, 4, 2, 76, t, 0.8)
			windows(ci, x + 66, -100, 130, 80, 4, 2, 77, t, 0.8)
			for k in 15:
				var ix := x - 220 + k * 30.0
				poly(ci, PackedVector2Array([Vector2(ix - 7, -110), Vector2(ix + 7, -110), Vector2(ix, -88 + 8 * (k % 3))]), GameTheme.c("ice"), 2.0)
		7:  # старый вокзал с часами
			skyline(ci, 0, 110, 27, t)
			box(ci, x - 290, -160, 540, 160, stone, 4.0)
			for k in 3:
				for s in [-1.0, 1.0]:
					arch(ci, x + s * (112 + k * 62), -10, 42, 112, GameTheme.g("copper_hi", 1.0).darkened(0.25))
			box(ci, x - 74, -330, 148, 330, stone.lightened(0.08), 4.0)
			dome(ci, x, -330, 78, 66, GameTheme.f("c_green"))
			var c := Vector2(x, -256)
			ci.draw_circle(c, 48, GameTheme.g("outline"))
			ci.draw_circle(c, 42, GameTheme.c("paper_light"))
			for q in [[t * 1.2, 34.0, 4.0], [t * 0.1 + 1.0, 24.0, 6.0]]:
				ci.draw_line(c, c + Vector2.from_angle(float(q[0]) - PI / 2) * float(q[1]), GameTheme.c("ink"), q[2], true)
		8:  # санаторий: этажи с балконами
			sea(ci, -84, 84, t)
			box(ci, x - 240, -336, 460, 336, white, 4.0)
			for j in 4:
				windows(ci, x - 232, -328 + j * 62, 444, 50, 9, 1, 80 + j, t, 0.7)
				box(ci, x - 250, -276 + j * 62, 480, 9, GameTheme.f("c_teal"), 2.5)
			box(ci, x - 84, -126, 168, 14, GameTheme.f("c_teal"), 3.0)
			palm(ci, x - 170, 0, 116, t)
			palm(ci, x + 168, 0, 116, t + 1.0)
		9:  # контора на сваях
			derrick(ci, x - 260, -30, 400)
			helicopter(ci, Vector2(x + 20 * sin(t), -420), t)
			for k in 10:
				ci.draw_line(Vector2(x - 316 + k * 62, -20), Vector2(x - 316 + k * 62, 26), GameTheme.g("outline"), 10)
			box(ci, x - 150, -230, 360, 230, GameTheme.f("c_orange").darkened(0.15), 4.0)
			windows(ci, x - 140, -218, 340, 84, 7, 1, 90, t, 0.8)
			box(ci, x - 162, -244, 384, 16, glass, 3.0)
			box(ci, x + 110, -300, 54, 56, glass, 3.0)
			sea(ci, -24, 54, t)
		11:  # станция-дворец: колоннада, купол со шпилем, снег на карнизах
			skyline(ci, 0, 150, 42, t)
			box(ci, x - 280, -206, 530, 206, stone, 4.0)
			for k in 4:
				for s in [-1.0, 1.0]:
					var cx: float = x - 15 + s * (84 + k * 50)
					if absf(cx - (x - 15)) < 250:
						box(ci, cx - 9, -188, 18, 188, white, 3.0)
			snow_cap(ci, x - 286, -206, 542)
			box(ci, x - 86, -300, 172, 300, stone.lightened(0.12), 4.0)
			arch(ci, x, -122, 108, 150, GameTheme.c("gold", 1.0).darkened(0.12 + 0.05 * sin(t * 1.7)))
			box(ci, x - 98, -312, 196, 16, white, 3.0)
			dome(ci, x, -312, 78, 74, GameTheme.f("c_green"))
			ci.draw_line(Vector2(x, -384), Vector2(x, -452), GameTheme.g("outline"), 9)
			ci.draw_line(Vector2(x, -384), Vector2(x, -450), GameTheme.c("gold"), 4)
			ci.draw_circle(Vector2(x, -456), 8, GameTheme.g("outline"))
			ci.draw_circle(Vector2(x, -456), 5, GameTheme.c("gold"))
			snow_cap(ci, x - 98, -312, 60)
			snow_cap(ci, x + 40, -312, 58)
			lantern(ci, x - 226, 120, t)
			lantern(ci, x + 206, 120, t + 1.0)
		12:  # разводной мост: две башни, створки поднимаются
			sea(ci, -56, 56, t)
			var up := 0.12 + 0.5 * open_k
			for s in [-1.0, 1.0]:
				var hinge := Vector2(x - 130 + s * 96, -118)  # створка от башни к середине
				var tip := hinge + Vector2(-s * 92, 0).rotated(s * up)
				ci.draw_line(hinge, tip, GameTheme.g("outline"), 18)
				ci.draw_line(hinge, tip, GameTheme.f("c_blue").lightened(0.15), 10)
			ci.draw_line(Vector2(x - 226, -300), Vector2(x, -300), GameTheme.g("outline"), 20)
			ci.draw_line(Vector2(x - 226, -300), Vector2(x, -300), GameTheme.f("c_blue").lightened(0.1), 12)
			for q in [[x + 40, x + 290], [x - 266, x - 460]]:  # подвесные пролёты по краям
				ci.draw_line(Vector2(q[0], -118), Vector2(q[1], -118), GameTheme.g("outline"), 18)
				ci.draw_line(Vector2(q[0], -118), Vector2(q[1], -118), GameTheme.f("c_blue").lightened(0.15), 10)
				var prev := Vector2(q[0], -296)
				for k in range(1, 9):
					var fk := k / 8.0
					var pt := Vector2(lerpf(q[0], q[1], fk), lerpf(-296, -128, 1.0 - pow(1.0 - fk, 2.0)))
					ci.draw_line(prev, pt, GameTheme.g("copper"), 5, true)
					ci.draw_line(pt, Vector2(pt.x, -122), GameTheme.g("copper", 0.8), 2.0)
					prev = pt
			for tx in [x - 226, x]:
				box(ci, tx - 48, -370, 96, 370, stone, 4.0)
				for j in 3:
					for i in 2:
						arch(ci, tx - 18 + i * 36, -140 - j * 74, 20, 42, GameTheme.c("gold", 1.0).darkened(0.1 + 0.25 * ((i + j) % 2)))
				for i in [-1.0, 1.0]:
					poly(ci, PackedVector2Array([Vector2(tx + i * 44 - 13, -368), Vector2(tx + i * 44, -426), Vector2(tx + i * 44 + 13, -368)]), glass, 3.0)
				poly(ci, PackedVector2Array([Vector2(tx - 34, -370), Vector2(tx, -462), Vector2(tx + 34, -370)]), glass.lightened(0.08), 3.5)
				ci.draw_circle(Vector2(tx, -466), 5, GameTheme.c("gold"))
		13:  # небоскрёб уступами, шпиль мигает
			skyline(ci, 0, 250, 62, t)
			var y := 0.0
			for q in [[330.0, 190.0], [250.0, 190.0], [170.0, 110.0], [96.0, 60.0]]:
				var tw: float = q[0]
				var th: float = q[1]
				box(ci, x - tw / 2, y - th, tw, th, glass.lightened(0.05), 4.0)
				windows(ci, x - tw / 2 + 10, y - th + 10, tw - 20, th - (76 if y == 0.0 else 20), int(tw / 26), maxi(1, int((th - 20) / 26)), int(tw), t, 0.7)
				box(ci, x - tw / 2 - 6, y - th - 8, tw + 12, 10, GameTheme.g("copper"), 3.0)
				y -= th
			ci.draw_line(Vector2(x, y), Vector2(x, y - 92), GameTheme.g("outline"), 11)
			ci.draw_line(Vector2(x, y), Vector2(x, y - 90), GameTheme.g("copper_hi"), 5)
			ci.draw_circle(Vector2(x, y - 94), 7, GameTheme.c("danger", 0.4 + 0.6 * pow(0.5 + 0.5 * sin(t * 4.0), 2.0)))
			box(ci, x - 92, -130, 184, 18, GameTheme.g("copper"), 3.5)
		_:  # Цистерна Базилика: колонны под сводами
			skyline(ci, 0, 130, 31, t)
			box(ci, x - 290, -300, 540, 300, stone.darkened(0.15), 4.0)
			for k in range(-3, 4):
				if k == 0:
					continue
				arch(ci, x + k * 76, -8, 62, 224, GameTheme.c("water_lo"))
				box(ci, x + k * 76 - 8, -190, 16, 182, stone.lightened(0.15), 2.5)
				box(ci, x + k * 76 - 15, -200, 30, 12, stone.lightened(0.25), 2.5)
				var sh := 0.25 + 0.15 * sin(t * 2.0 + k)
				ci.draw_rect(Rect2(x + k * 76 - 28, -34, 56, 24), GameTheme.c("water_hi", sh))
			box(ci, x - 56, -260, 112, 260, stone, 4.0)
			dome(ci, x, -260, 56, 40, stone.lightened(0.1))
	door(ci, x, 70, 108, open_k)


## Под дорогой — труба к дому: вода подходит, но в дом не попадает — дальше дело игрока.
static func underground(ci: CanvasItem, x: float, open_k: float, t: float) -> void:
	var o := GameTheme.g("outline")
	var y := 142.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 26:  # камешки
		ci.draw_circle(Vector2(rng.randf_range(-360, 360), rng.randf_range(84, 330)), rng.randf_range(2.5, 7), GameTheme.g("glass", 0.45))
	var path := PackedVector2Array([Vector2(-380, y), Vector2(x, y), Vector2(x, 64)])
	ci.draw_polyline(path, o, 44)
	ci.draw_polyline(path, GameTheme.g("glass"), 34)
	ci.draw_polyline(path, GameTheme.g("glass_dry"), 24)
	var reach := lerpf(-196.0, x - 46.0, open_k)
	ci.draw_line(Vector2(-380, y), Vector2(reach, y), GameTheme.c("water_hi"), 24)
	for k in 12:
		var bx := fposmod(k * 57.0 + t * 90.0, 570.0) - 380.0
		if bx < reach - 26:
			ci.draw_line(Vector2(bx, y - 5), Vector2(bx + 18, y - 5), GameTheme.c("light", 0.6), 4)
	ci.draw_line(Vector2(-380, y - 13), Vector2(x - 20, y - 13), GameTheme.g("shine", 0.35), 3)
	for cx in [-290.0, -130.0, 30.0]:
		if cx < x - 40:
			box(ci, cx, y - 24, 13, 48, GameTheme.g("copper"), 3.0)
	box(ci, x - 25, 74, 50, 13, GameTheme.g("copper"), 3.0)
	box(ci, x - 40, y - 24, 13, 48, GameTheme.g("copper"), 3.0)


## ---------- мастер ----------

## Фургон: x — центр. Колёса крутятся от пройденного пути, на стоянке кузов не качается.
static func van(ci: CanvasItem, x: float, moving: float, t: float, driver: bool) -> void:
	var y := 26.0
	var bob := 1.6 * sin(t * 26.0) * moving
	for k in 3:  # дым из трубы
		var ph := fposmod(t * 2.2 + k * 0.33, 1.0)
		if moving > 0.05:
			ci.draw_circle(Vector2(x - 112 - 46 * ph, y - 24 - 16 * ph), 5 + 9 * ph, GameTheme.g("shine", 0.35 * (1.0 - ph) * moving))
	var body := GameTheme.f("c_blue")
	# трубы на крыше
	for k in 3:
		ci.draw_line(Vector2(x - 92, y - 131 - k * 8 + bob), Vector2(x + 34, y - 131 - k * 8 + bob), GameTheme.g("outline"), 11)
		ci.draw_line(Vector2(x - 90, y - 131 - k * 8 + bob), Vector2(x + 32, y - 131 - k * 8 + bob), GameTheme.g("copper") if k % 2 == 0 else GameTheme.g("copper_hi"), 6)
	poly(ci, PackedVector2Array([Vector2(x - 104, y - 20 + bob), Vector2(x - 104, y - 112 + bob), Vector2(x - 94, y - 124 + bob), Vector2(x + 44, y - 124 + bob),
		Vector2(x + 82, y - 78 + bob), Vector2(x + 108, y - 68 + bob), Vector2(x + 112, y - 20 + bob)]), body, 4.0)
	ci.draw_rect(Rect2(x - 101, y - 46 + bob, 209, 10), GameTheme.c("paper"))
	poly(ci, PackedVector2Array([Vector2(x + 16, y - 112 + bob), Vector2(x + 40, y - 112 + bob), Vector2(x + 70, y - 76 + bob), Vector2(x + 16, y - 76 + bob)]), GameTheme.c("water_hi") if driver else GameTheme.c("water_hi").darkened(0.35), 3.0)
	if driver:  # мастер за рулём
		master_head(ci, Vector2(x + 36, y - 86 + bob), 0.62)
	# капля на борту
	var dp := Vector2(x - 48, y - 78 + bob)
	ci.draw_circle(dp, 25, GameTheme.c("paper"))
	ci.draw_arc(dp, 25, 0, TAU, 28, GameTheme.g("outline"), 3, true)
	ci.draw_colored_polygon(PackedVector2Array([dp + Vector2(0, -19), dp + Vector2(10, 0), dp + Vector2(-10, 0)]), GameTheme.c("water_hi"))
	ci.draw_circle(dp + Vector2(0, 4), 11, GameTheme.c("water_hi"))
	box(ci, x + 98, y - 58 + bob, 12, 14, GameTheme.c("gold"), 2.5)
	for wx in [-62.0, 66.0]:
		var c := Vector2(x + wx, y - 16)
		ci.draw_circle(c, 23, GameTheme.g("outline"))
		ci.draw_circle(c, 13, GameTheme.g("shine"))
		for k in 3:
			var d := Vector2.from_angle((x + wx) / 23.0 + k * PI / 3.0)
			ci.draw_line(c - d * 12, c + d * 12, GameTheme.g("outline"), 3)


## Голова мастера в профиль-анфас: кепка с каплей, усы (тот же, что в панели подсказки).
static func master_head(ci: CanvasItem, c: Vector2, k: float) -> void:
	poly(ci, Face._ell(c, 17 * k, 18 * k), GameTheme.f("skin1"), 2.5)
	poly(ci, PackedVector2Array([c + Vector2(-18, -4) * k, c + Vector2(-16, -17) * k, c + Vector2(-6, -24) * k, c + Vector2(8, -23) * k, c + Vector2(17, -14) * k,
		c + Vector2(29, -7) * k, c + Vector2(28, -3) * k]), GameTheme.f("c_navy"), 2.5)
	ci.draw_circle(c + Vector2(4, -13) * k, 4 * k, GameTheme.c("water_hi"))
	ci.draw_circle(c + Vector2(8, 1) * k, 2.4 * k, GameTheme.f("line"))
	poly(ci, PackedVector2Array([c + Vector2(3, 7) * k, c + Vector2(12, 5) * k, c + Vector2(20, 10) * k, c + Vector2(11, 11) * k, c + Vector2(2, 11) * k]), GameTheme.f("brown"), 1.5)


## Мастер идёт к двери с ящиком инструментов. step — фаза шага, k — масштаб (входит — уменьшается).
static func master(ci: CanvasItem, x: float, y: float, step: float, k: float) -> void:
	var o := GameTheme.g("outline")
	var hip := Vector2(x, y - 40 * k)
	for s in [-1.0, 1.0]:
		var foot := Vector2(x + s * 15 * sin(step) * k, y - maxf(0.0, s * cos(step)) * 7 * k)
		ci.draw_line(hip, foot, o, 15 * k)
		ci.draw_line(hip, foot, GameTheme.f("c_navy"), 9 * k)
		ci.draw_line(foot + Vector2(-3, 0) * k, foot + Vector2(10, 0) * k, o, 8 * k)
	var up := -2.0 * absf(cos(step)) * k
	poly(ci, Face._round_rect(Vector2(x - 17 * k, y - 84 * k + up), Vector2(x + 17 * k, y - 34 * k + up), 8 * k), GameTheme.f("c_blue"), 3.0)
	# ящик в руке
	var hand := Vector2(x + 20 * k + 4 * sin(step) * k, y - 42 * k + up)
	ci.draw_line(Vector2(x + 6 * k, y - 74 * k + up), hand, o, 13 * k)
	ci.draw_line(Vector2(x + 6 * k, y - 74 * k + up), hand, GameTheme.f("c_blue").lightened(0.12), 7 * k)
	ci.draw_arc(hand + Vector2(0, 7) * k, 8 * k, PI, TAU, 8, o, 3 * k)
	box(ci, hand.x - 19 * k, hand.y + 7 * k, 38 * k, 21 * k, GameTheme.f("c_red"), 3.0)
	ci.draw_line(hand + Vector2(-17, 15) * k, hand + Vector2(17, 15) * k, GameTheme.g("copper_hi"), 3 * k)
	master_head(ci, Vector2(x + 2 * k, y - 100 * k + up), k)
