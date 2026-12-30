## Рисунки подарков (T-102). s — сторона клетки, c — её середина.
## known = false — силуэт: подарка ещё нет, но место на полке видно.
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")
const ToolArt = preload("res://game/ui/tool_art.gd")

static var _flat := false


static func draw(ci: CanvasItem, kind: String, c: Vector2, s: float, known := true) -> void:
	if s < 12.0:
		return  # окно только раскрывается: на таком размере фигуры вырождаются
	_flat = not known
	match kind:
		"armudu": _armudu(ci, c, s)
		"carpet": _carpet(ci, c, s)
		"yacht": _yacht(ci, c, s)
		"medal": _medal(ci, c, s)
		"pomegranate": _pomegranate(ci, c, s)
		"towers": _towers(ci, c, s)
		"skates": _skates(ci, c, s)
		"train": _train(ci, c, s)
		"shell": _shell(ci, c, s)
		"derrick": _derrick(ci, c, s)
		"nazar": _nazar(ci, c, s)
		"matryoshka": _matryoshka(ci, c, s)
		"phonebox": _phonebox(ci, c, s)
		"taxi": _taxi(ci, c, s)
		"globe": _globe(ci, c, s)
		"cup": _cup(ci, c, s)
		"pump", "torch", "part": ToolArt.draw(ci, kind, c, s, 0.0)  # подарок-инструмент, на полку не ставится
	_flat = false


static func _f(id: String, a := 1.0) -> Color:
	return GameTheme.g("glass") if _flat else GameTheme.f(id, a)


static func _c(id: String, a := 1.0) -> Color:
	return GameTheme.g("glass") if _flat else GameTheme.c(id, a)


static func _g(id: String, a := 1.0) -> Color:
	return GameTheme.g("glass") if _flat else GameTheme.g(id, a)


## Фигура с тёмным контуром; точки — в долях клетки.
static func _poly(ci: CanvasItem, c: Vector2, s: float, pts: Array, col: Color, line := 0.03) -> void:
	var p := PackedVector2Array()
	for q in pts:
		p.append(c + Vector2(q) * s)
	if line > 0.0:
		var closed := p.duplicate()
		closed.append(p[0])
		closed.append(p[1])
		ci.draw_polyline(closed, _g("outline"), s * line * 2.0, true)
	ci.draw_colored_polygon(p, col)


static func _box(ci: CanvasItem, c: Vector2, s: float, x: float, y: float, w: float, h: float, col: Color, line := 0.03) -> void:
	_poly(ci, c, s, [Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)], col, line)


static func _ball(ci: CanvasItem, c: Vector2, s: float, x: float, y: float, r: float, col: Color, line := 0.03) -> void:
	if line > 0.0:
		ci.draw_circle(c + Vector2(x, y) * s, (r + line) * s, _g("outline"), true, -1.0, true)
	ci.draw_circle(c + Vector2(x, y) * s, r * s, col, true, -1.0, true)


static func _line(ci: CanvasItem, c: Vector2, s: float, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(c + a * s, c + b * s, col, w * s, true)


static func _oval(cx: float, cy: float, rx: float, ry: float) -> Array:
	return range(28).map(func(k): return Vector2(cx + cos(TAU * k / 28.0) * rx, cy + sin(TAU * k / 28.0) * ry))


## Тело вращения: keys — [y, полуширина], между ними плавно.
static func _lathe(keys: Array, y0 := -9.0) -> Array:
	var right := []
	for k in keys.size() - 1:
		for j in 7:
			var t := j / 6.0
			var y := lerpf(keys[k][0], keys[k + 1][0], t)
			if y >= y0:
				right.append(Vector2(lerpf(keys[k][1], keys[k + 1][1], (1.0 - cos(PI * t)) / 2.0), y))
	var uniq := []
	for q in right:
		if uniq.is_empty() or uniq.back().distance_to(q) > 0.002:
			uniq.append(q)
	var left := uniq.map(func(q): return Vector2(-q.x, q.y))
	left.reverse()
	return uniq + left


static func _armudu(ci: CanvasItem, c: Vector2, s: float) -> void:
	_poly(ci, c, s, _oval(0, 0.40, 0.36, 0.075), _f("c_white"))
	_poly(ci, c, s, _oval(0, 0.385, 0.22, 0.04), _f("c_blue"), 0.0)
	var keys := [[-0.40, 0.21], [-0.08, 0.115], [0.16, 0.20], [0.34, 0.10], [0.38, 0.12]]
	_poly(ci, c, s, _lathe(keys), _g("shine", 0.9))
	_poly(ci, c, s, _lathe(keys.slice(0, 4), -0.26).map(func(q): return Vector2(q.x * 0.86, q.y)), _f("red"), 0.0)
	_box(ci, c, s, -0.165, -0.27, 0.33, 0.035, _f("c_orange"), 0.0)
	_line(ci, c, s, Vector2(-0.15, 0.10), Vector2(-0.12, 0.22), _c("light", 0.7), 0.035)


static func _carpet(ci: CanvasItem, c: Vector2, s: float) -> void:
	for k in 9:
		var x := -0.28 + 0.07 * k
		_line(ci, c, s, Vector2(x, -0.46), Vector2(x, 0.46), _f("c_white"), 0.025)
	_box(ci, c, s, -0.32, -0.40, 0.64, 0.80, _f("c_navy"))
	_box(ci, c, s, -0.26, -0.34, 0.52, 0.68, _f("c_yellow"), 0.0)
	_box(ci, c, s, -0.235, -0.315, 0.47, 0.63, _f("c_red"), 0.0)
	for k in 3:
		var r: float = [0.19, 0.13, 0.065][k]
		_poly(ci, c, s, [Vector2(0, -r * 1.35), Vector2(r, 0), Vector2(0, r * 1.35), Vector2(-r, 0)], _f(["c_yellow", "c_navy", "c_white"][k]), 0.0)
	for p in [Vector2(-0.17, -0.25), Vector2(0.17, -0.25), Vector2(-0.17, 0.25), Vector2(0.17, 0.25)]:
		_poly(ci, c, s, [p + Vector2(0, -0.045), p + Vector2(0.045, 0), p + Vector2(0, 0.045), p + Vector2(-0.045, 0)], _f("c_teal"), 0.0)


static func _yacht(ci: CanvasItem, c: Vector2, s: float) -> void:
	_box(ci, c, s, -0.16, 0.38, 0.32, 0.06, _f("c_brown"))
	_box(ci, c, s, -0.03, 0.28, 0.06, 0.12, _f("c_brown"))
	_poly(ci, c, s, [Vector2(-0.38, 0.14), Vector2(0.42, 0.14), Vector2(0.26, 0.31), Vector2(-0.28, 0.31)], _f("c_blue"))
	_box(ci, c, s, -0.355, 0.185, 0.72, 0.035, _f("c_white"), 0.0)
	_line(ci, c, s, Vector2(0.0, -0.46), Vector2(0.0, 0.13), _g("outline"), 0.05)
	_poly(ci, c, s, [Vector2(0.05, -0.42), Vector2(0.34, 0.07), Vector2(0.05, 0.07)], _f("c_white"))
	_poly(ci, c, s, [Vector2(-0.05, -0.32), Vector2(-0.05, 0.07), Vector2(-0.29, 0.07)], _f("c_red"))


static func _medal(ci: CanvasItem, c: Vector2, s: float) -> void:
	_poly(ci, c, s, [Vector2(-0.26, -0.44), Vector2(-0.06, -0.44), Vector2(0.10, 0.02), Vector2(-0.08, 0.06)], _f("c_blue"))
	_poly(ci, c, s, [Vector2(0.26, -0.44), Vector2(0.06, -0.44), Vector2(-0.10, 0.02), Vector2(0.08, 0.06)], _f("c_red"))
	_ball(ci, c, s, 0, 0.18, 0.25, _c("gold_dark"))
	_ball(ci, c, s, 0, 0.18, 0.205, _c("gold"), 0.0)
	var star := []
	for k in 10:
		star.append(Vector2(0, 0.18) + Vector2.from_angle(-PI / 2 + k * PI / 5) * (0.15 if k % 2 == 0 else 0.066))
	_poly(ci, c, s, star, _c("paper_light"), 0.0)


static func _pomegranate(ci: CanvasItem, c: Vector2, s: float) -> void:
	_poly(ci, c, s, [Vector2(-0.10, -0.20), Vector2(-0.15, -0.42), Vector2(-0.05, -0.33), Vector2(0, -0.44), Vector2(0.05, -0.33), Vector2(0.15, -0.42), Vector2(0.10, -0.20)], _f("red"))
	_ball(ci, c, s, 0, 0.09, 0.34, _f("c_red"))
	_poly(ci, c, s, _oval(0.09, 0.12, 0.18, 0.235), _f("skin0"), 0.015)
	for q in [[0.02, 0.0], [0.10, -0.03], [0.17, 0.02], [0.0, 0.09], [0.08, 0.07], [0.16, 0.11], [0.02, 0.18], [0.11, 0.17], [0.19, 0.19], [0.06, 0.26], [0.14, 0.26]]:
		_ball(ci, c, s, q[0], q[1], 0.037, _f("lips"), 0.0)
		_ball(ci, c, s, q[0] - 0.01, q[1] - 0.012, 0.011, _c("light", 0.8), 0.0)
	_line(ci, c, s, Vector2(-0.24, -0.02), Vector2(-0.21, 0.16), _c("light", 0.45), 0.04)


static func _towers(ci: CanvasItem, c: Vector2, s: float) -> void:
	for q in [[-0.21, 0.62, -1.0, "c_blue"], [0.21, 0.56, 1.0, "c_blue"], [0.0, 0.80, 1.0, "c_teal"]]:
		var x: float = q[0]
		var h: float = q[1]
		var d: float = q[2]
		var pts := []
		for k in 9:  # пузатый бок
			var t := k / 8.0
			pts.append(Vector2(x + d * (0.09 + 0.07 * sin(t * PI * 0.8) - 0.10 * t * t), 0.36 - h * t))
		for k in range(7, -1, -1):  # спинка
			var t := k / 8.0
			pts.append(Vector2(x + d * (-0.11 + 0.16 * t * t), 0.36 - h * t))
		_poly(ci, c, s, pts, _f(q[3]))
		for k in 4:
			var y := 0.29 - h * 0.17 * k
			_line(ci, c, s, Vector2(x - 0.055, y), Vector2(x + 0.06, y), _c("gold"), 0.02)
	_box(ci, c, s, -0.40, 0.36, 0.80, 0.08, _f("c_brown"))


static func _skates(ci: CanvasItem, c: Vector2, s: float) -> void:
	_line(ci, c, s, Vector2(-0.33, 0.40), Vector2(0.36, 0.40), _g("outline"), 0.10)
	for x in [-0.20, 0.18]:
		_line(ci, c, s, Vector2(x, 0.24), Vector2(x, 0.40), _g("outline"), 0.10)
		_line(ci, c, s, Vector2(x, 0.24), Vector2(x, 0.40), _f("grey"), 0.045)
	_line(ci, c, s, Vector2(-0.32, 0.40), Vector2(0.35, 0.40), _f("white"), 0.045)
	_poly(ci, c, s, [Vector2(-0.26, -0.38), Vector2(0.04, -0.38), Vector2(0.06, -0.06), Vector2(0.24, 0.02), Vector2(0.33, 0.13), Vector2(0.33, 0.22), Vector2(-0.28, 0.22), Vector2(-0.23, 0.0)], _f("c_white"))
	_box(ci, c, s, -0.275, 0.17, 0.60, 0.06, _f("c_brown"), 0.0)
	_box(ci, c, s, -0.27, -0.40, 0.32, 0.09, _f("c_red"))
	for k in 4:
		var y := -0.24 + 0.075 * k
		_line(ci, c, s, Vector2(-0.06, y), Vector2(0.055 + 0.01 * k, y + 0.02), _f("c_red"), 0.03)


static func _train(ci: CanvasItem, c: Vector2, s: float) -> void:
	_box(ci, c, s, 0.20, -0.30, 0.10, 0.20, _f("c_black"))
	_box(ci, c, s, 0.16, -0.36, 0.18, 0.07, _c("gold"))
	_box(ci, c, s, -0.02, -0.12, 0.40, 0.28, _f("c_red"))
	_box(ci, c, s, 0.10, -0.12, 0.035, 0.28, _c("gold"), 0.0)
	_box(ci, c, s, -0.38, -0.34, 0.36, 0.50, _f("c_green"))
	_box(ci, c, s, -0.31, -0.25, 0.22, 0.18, _g("shine"), 0.02)
	_box(ci, c, s, -0.42, -0.41, 0.44, 0.07, _f("c_black"))
	_box(ci, c, s, -0.40, 0.15, 0.80, 0.08, _f("c_black"))
	for q in [[-0.24, 0.26, 0.13], [0.06, 0.30, 0.09], [0.28, 0.30, 0.09]]:
		_ball(ci, c, s, q[0], q[1], q[2], _c("gold_dark"))
		_ball(ci, c, s, q[0], q[1], q[2] * 0.45, _f("c_black"), 0.0)


static func _shell(ci: CanvasItem, c: Vector2, s: float) -> void:
	_poly(ci, c, s, [Vector2(-0.16, 0.24), Vector2(0.16, 0.24), Vector2(0.12, 0.40), Vector2(-0.12, 0.40)], _f("c_orange"))
	var o := Vector2(0, 0.30)
	var pts := [Vector2(-0.06, 0.32)]
	for k in 43:
		var t := k / 42.0
		var a := lerpf(PI * 1.03, TAU - PI * 0.03, t)
		pts.append(o + Vector2(cos(a) * 0.42, sin(a) * 0.64) * (0.95 + 0.07 * absf(sin(t * PI * 7.0))))
	pts.append(Vector2(0.06, 0.32))
	_poly(ci, c, s, pts, _f("c_pink"))
	for k in range(1, 7):
		var a := lerpf(PI * 1.03, TAU - PI * 0.03, k / 7.0)
		_line(ci, c, s, o, o + Vector2(cos(a) * 0.38, sin(a) * 0.58), _f("lips", 0.75), 0.022)


static func _derrick(ci: CanvasItem, c: Vector2, s: float) -> void:
	for pas in 2:
		var col := _g("outline") if pas == 0 else _g("copper")
		var w := 0.095 if pas == 0 else 0.04
		for sx in [-1.0, 1.0]:
			_line(ci, c, s, Vector2(sx * 0.27, 0.34), Vector2(sx * 0.07, -0.36), col, w)
		for k in 4:
			var y0 := 0.30 - 0.165 * k
			var y1 := y0 - 0.165
			var x0 := 0.07 + 0.20 * (y0 + 0.36) / 0.70
			var x1 := 0.07 + 0.20 * (y1 + 0.36) / 0.70
			_line(ci, c, s, Vector2(-x0, y0), Vector2(x1, y1), col, w * 0.8)
			_line(ci, c, s, Vector2(x0, y0), Vector2(-x1, y1), col, w * 0.8)
			_line(ci, c, s, Vector2(-x1, y1), Vector2(x1, y1), col, w * 0.8)
	_box(ci, c, s, -0.12, -0.43, 0.24, 0.08, _f("c_red"))
	_box(ci, c, s, -0.38, 0.34, 0.76, 0.09, _f("c_brown"))


static func _nazar(ci: CanvasItem, c: Vector2, s: float) -> void:
	_line(ci, c, s, Vector2(0, -0.46), Vector2(0, -0.20), _g("outline"), 0.075)
	_line(ci, c, s, Vector2(0, -0.46), Vector2(0, -0.20), _f("c_red"), 0.035)
	_ball(ci, c, s, 0, 0.12, 0.33, _f("c_blue"))
	_ball(ci, c, s, 0, 0.12, 0.215, _f("c_white"), 0.0)
	_ball(ci, c, s, 0, 0.12, 0.145, _c("water_hi"), 0.0)
	_ball(ci, c, s, 0, 0.12, 0.075, _f("line"), 0.0)
	_ball(ci, c, s, -0.17, -0.04, 0.04, _c("light", 0.8), 0.0)


## Снежный шар: внутри Flame Towers и снег.
static func _globe(ci: CanvasItem, c: Vector2, s: float) -> void:
	_ball(ci, c, s, 0, -0.08, 0.36, _f("c_navy"))
	_towers(ci, c + Vector2(0, -0.10) * s, s * 0.56)
	_poly(ci, c, s, [Vector2(-0.33, 0.06), Vector2(-0.16, 0.02), Vector2(0.04, 0.07), Vector2(0.20, 0.02), Vector2(0.33, 0.06), Vector2(0.26, 0.17), Vector2(0.12, 0.26), Vector2(-0.12, 0.26), Vector2(-0.26, 0.17)], _f("c_white"), 0.0)
	for q in [[-0.22, -0.20], [-0.10, -0.33], [0.13, -0.32], [0.24, -0.16], [-0.27, -0.04], [0.27, -0.01], [0.04, -0.38], [-0.17, -0.12], [0.19, -0.25]]:
		_ball(ci, c, s, q[0], q[1], 0.02, _c("light"), 0.0)
	_line(ci, c, s, Vector2(-0.27, -0.22), Vector2(-0.17, -0.33), _c("light", 0.7), 0.035)
	_poly(ci, c, s, [Vector2(-0.24, 0.25), Vector2(0.24, 0.25), Vector2(0.32, 0.42), Vector2(-0.32, 0.42)], _f("c_red"))
	_box(ci, c, s, -0.27, 0.31, 0.54, 0.045, _c("gold"), 0.0)


## Кубок: чаша с ручками и цифрой 5.
static func _cup(ci: CanvasItem, c: Vector2, s: float) -> void:
	for x in [-1.0, 1.0]:
		ci.draw_arc(c + Vector2(x * 0.24, -0.20) * s, 0.13 * s, 0, TAU, 28, _g("outline"), 0.13 * s, true)
		ci.draw_arc(c + Vector2(x * 0.24, -0.20) * s, 0.13 * s, 0, TAU, 28, _c("gold_dark"), 0.06 * s, true)
	_box(ci, c, s, -0.05, 0.10, 0.10, 0.20, _c("gold_dark"))
	_poly(ci, c, s, _lathe([[-0.42, 0.27], [-0.16, 0.25], [0.14, 0.06]]), _c("gold"))
	_box(ci, c, s, -0.30, -0.45, 0.60, 0.08, _c("gold"))
	_box(ci, c, s, -0.17, 0.27, 0.34, 0.07, _c("gold"))
	_box(ci, c, s, -0.24, 0.34, 0.48, 0.10, _f("c_brown"))
	if not _flat:
		_line(ci, c, s, Vector2(-0.18, -0.31), Vector2(-0.16, -0.12), _c("light", 0.6), 0.04)
		var fs := int(0.27 * s)
		if fs >= 8:
			ci.draw_string(ThemeDB.fallback_font, c + Vector2(-0.2, -0.09) * s, "5", HORIZONTAL_ALIGNMENT_CENTER, 0.4 * s, fs, _f("c_brown"))


static func _matryoshka(ci: CanvasItem, c: Vector2, s: float) -> void:
	_poly(ci, c, s, _lathe([[-0.45, 0.04], [-0.24, 0.19], [-0.08, 0.17], [0.16, 0.28], [0.42, 0.20]]), _f("c_red"))
	_ball(ci, c, s, 0, -0.22, 0.125, _f("skin0"), 0.015)
	_poly(ci, c, s, [Vector2(-0.12, -0.25), Vector2(-0.07, -0.33), Vector2(0.07, -0.33), Vector2(0.12, -0.25), Vector2(0.0, -0.29)], _f("chestnut"), 0.0)
	for x in [-0.045, 0.045]:
		_ball(ci, c, s, x, -0.22, 0.014, _f("line"), 0.0)
		_ball(ci, c, s, x * 1.7, -0.18, 0.02, _f("blush"), 0.0)
	_line(ci, c, s, Vector2(-0.025, -0.165), Vector2(0.025, -0.165), _f("lips"), 0.018)
	_poly(ci, c, s, _oval(0, 0.18, 0.16, 0.18), _f("c_yellow"), 0.0)
	for k in 5:
		var d := Vector2.from_angle(TAU * k / 5.0 - PI / 2.0) * 0.065
		_ball(ci, c, s, d.x, 0.17 + d.y, 0.042, _f("c_red"), 0.0)
	_ball(ci, c, s, 0, 0.17, 0.035, _f("c_white"), 0.0)
	for x in [-1.0, 1.0]:
		_ball(ci, c, s, x * 0.07, 0.29, 0.028, _f("c_green"), 0.0)


static func _phonebox(ci: CanvasItem, c: Vector2, s: float) -> void:
	_poly(ci, c, s, [Vector2(-0.20, -0.36), Vector2(-0.12, -0.45), Vector2(0.12, -0.45), Vector2(0.20, -0.36)], _f("c_red"))
	_box(ci, c, s, -0.22, -0.36, 0.44, 0.76, _f("c_red"))
	_box(ci, c, s, -0.17, -0.33, 0.34, 0.075, _f("c_white"), 0.0)
	_box(ci, c, s, -0.10, -0.305, 0.20, 0.025, _f("line"), 0.0)
	_box(ci, c, s, -0.15, -0.21, 0.30, 0.46, _g("shine"), 0.015)
	for x in [-0.05, 0.05]:
		_line(ci, c, s, Vector2(x, -0.21), Vector2(x, 0.25), _f("c_red"), 0.022)
	for k in 4:
		var y := -0.118 + 0.092 * k
		_line(ci, c, s, Vector2(-0.15, y), Vector2(0.15, y), _f("c_red"), 0.022)
	_box(ci, c, s, -0.26, 0.38, 0.52, 0.06, _f("c_black"))


static func _taxi(ci: CanvasItem, c: Vector2, s: float) -> void:
	_box(ci, c, s, -0.09, -0.32, 0.18, 0.09, _f("c_white"))
	_poly(ci, c, s, [Vector2(-0.25, 0.02), Vector2(-0.16, -0.22), Vector2(0.15, -0.22), Vector2(0.27, 0.02)], _f("c_yellow"))
	_poly(ci, c, s, [Vector2(-0.19, 0.0), Vector2(-0.125, -0.17), Vector2(-0.015, -0.17), Vector2(-0.015, 0.0)], _g("shine"), 0.0)
	_poly(ci, c, s, [Vector2(0.025, 0.0), Vector2(0.025, -0.17), Vector2(0.12, -0.17), Vector2(0.205, 0.0)], _g("shine"), 0.0)
	_poly(ci, c, s, [Vector2(-0.44, 0.02), Vector2(0.38, 0.02), Vector2(0.45, 0.08), Vector2(0.45, 0.24), Vector2(-0.44, 0.24)], _f("c_yellow"))
	for k in 12:
		_box(ci, c, s, -0.42 + 0.07 * k, 0.09 + 0.035 * (k % 2), 0.07, 0.035, _f("line"), 0.0)
	_ball(ci, c, s, 0.42, 0.07, 0.03, _c("light"), 0.0)
	for x in [-0.24, 0.25]:
		_ball(ci, c, s, x, 0.25, 0.105, _f("c_black"))
		_ball(ci, c, s, x, 0.25, 0.045, _f("grey"), 0.0)
