## Картинка текущего города на главном экране (1.0.13, идея владельца 18.12):
## одна узнаваемая достопримечательность + низкие дома + вода внизу.
## Нарисовано кодом в стиле «Стекло и медь», цвета только из GameTheme.
##   Баку     — три Пламенные башни, по фасаду бегут огни.
##   Стамбул  — Айя-София (купол, полукупола, четыре минарета), по Босфору плывёт паром
##              (выбор владельца 18.12).
##   Москва   — Кремль: Спасская башня с идущими часами и зубчатая стена.
##   Лондон   — башня с часами и парламент, по мосту едет красный автобус (T-94).
##   Нью-Йорк — небоскрёб со шпилем, статуя с факелом, внизу плывёт паром (T-95).
## Анимация от t (секунды): меню на главной перерисовывается каждый кадр.
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")


static func draw(ci: CanvasItem, r: Rect2, id: String, t: float) -> void:
	if r.size.y < 120.0 or r.size.x < 200.0:
		return  # маленький экран — картинка не влезает, не рисуем
	var sea_h := r.size.y * 0.22
	var ground := r.end.y - sea_h
	_houses(ci, r, ground, id)
	match id:
		"istanbul":
			_sophia(ci, Vector2(r.position.x + r.size.x * 0.5, ground), r.size.y * 0.74, t)
		"moscow":
			_kremlin(ci, Vector2(r.position.x + r.size.x * 0.5, ground), r.size.y * 0.76, r, t)
		"london":
			_london(ci, Vector2(r.position.x + r.size.x * 0.5, ground), r.size.y * 0.76, r, t)
		"newyork":
			_newyork(ci, Vector2(r.position.x + r.size.x * 0.5, ground), r.size.y * 0.8, t)
		_:
			_flames(ci, Vector2(r.position.x + r.size.x * 0.5, ground), r.size.y * 0.74, t)
	_sea(ci, Rect2(r.position.x, ground, r.size.x, sea_h), t, id)


## Низкие дома за достопримечательностью: высоты из семени города, окна — медные точки.
static func _houses(ci: CanvasItem, r: Rect2, ground: float, id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var x := r.position.x
	var hmax := (ground - r.position.y) * 0.32
	while x < r.end.x:
		var w := rng.randf_range(34.0, 70.0)
		var h := rng.randf_range(hmax * 0.35, hmax)
		var house := Rect2(x, ground - h, minf(w, r.end.x - x), h)
		ci.draw_rect(house, GameTheme.g("glass_dry"))
		ci.draw_rect(house, GameTheme.g("outline"), false, 2.0)
		var wy := house.position.y + 10.0
		while wy < ground - 10.0:
			var wx := house.position.x + 8.0
			while wx < house.end.x - 10.0:
				if rng.randf() < 0.45:
					ci.draw_rect(Rect2(wx, wy, 6, 8), GameTheme.g("copper_hi", 0.55))
				wx += 14.0
			wy += 16.0
		x += w + rng.randf_range(2.0, 10.0)


## Вода внизу: тёмная гладь, светлая волна сверху, блики бегут. В Стамбуле плывёт паром.
static func _sea(ci: CanvasItem, r: Rect2, t: float, id: String) -> void:
	ci.draw_rect(r, GameTheme.c("water_lo"))
	var pts := PackedVector2Array()
	var steps := 48
	for k in steps + 1:
		var x := r.position.x + r.size.x * k / steps
		pts.append(Vector2(x, r.position.y + sin(x * 0.045 + t * 1.6) * 3.0))
	ci.draw_polyline(pts, GameTheme.c("water_hi"), 3.0, true)
	for k in 7:
		var bx := fposmod(r.position.x + k * 97.0 + t * 18.0, r.size.x) + r.position.x
		var by := r.position.y + r.size.y * (0.35 + 0.08 * (k % 4))
		ci.draw_line(Vector2(bx, by), Vector2(minf(bx + 22.0, r.end.x), by), GameTheme.c("water_hi", 0.45), 2.0)
	if id == "istanbul" or id == "newyork":
		var fx := r.position.x + fposmod(t * 22.0, r.size.x + 160.0) - 80.0
		if fx - 42.0 >= r.position.x and fx + 42.0 <= r.end.x:  # не вылезать за картинку (плитки тура)
			_ferry(ci, Vector2(fx, r.position.y + r.size.y * 0.42))


static func _ferry(ci: CanvasItem, p: Vector2) -> void:
	var hull := PackedVector2Array([p + Vector2(-40, -6), p + Vector2(40, -6), p + Vector2(32, 6), p + Vector2(-34, 6)])
	ci.draw_colored_polygon(hull, GameTheme.c("paper"))
	ci.draw_polyline(hull + PackedVector2Array([hull[0]]), GameTheme.g("outline"), 2.0)
	ci.draw_rect(Rect2(p.x - 24, p.y - 16, 42, 10), GameTheme.c("paper_light"))
	ci.draw_rect(Rect2(p.x - 24, p.y - 16, 42, 10), GameTheme.g("outline"), false, 2.0)
	ci.draw_rect(Rect2(p.x + 4, p.y - 26, 8, 10), GameTheme.c("danger"))  # труба парома


## Баку: три Пламенные башни — средняя выше, по фасаду бегут огни снизу вверх.
static func _flames(ci: CanvasItem, base: Vector2, hmax: float, t: float) -> void:
	var towers := [[-0.36, 0.72, 0.21], [0.0, 1.0, 0.25], [0.34, 0.80, 0.21]]  # сдвиг, высота, ширина (доли)
	for k in towers.size():
		var tw: Array = towers[k]
		var w: float = hmax * float(tw[2])
		var h: float = hmax * float(tw[1])
		var cx: float = base.x + hmax * float(tw[0])
		var lean := w * (0.55 if k == 0 else (-0.55 if k == 2 else 0.25))  # крайние «тянутся» к центру
		var poly := _flame_poly(Vector2(cx, base.y), w, h, lean)
		ci.draw_colored_polygon(poly, GameTheme.g("glass"))
		# огни: горизонтальные полосы, яркость бежит вверх по фасаду
		var rows := 14
		for j in rows:
			var f := float(j + 1) / (rows + 1)
			var y := base.y - h * f
			var half := _flame_half_width(w, f)
			var x0 := cx + lean * f * f - half * 0.86
			var x1 := cx + lean * f * f + half * 0.86
			var glow := 0.25 + 0.6 * pow(0.5 + 0.5 * sin(t * 2.4 - f * 7.0 + k), 3.0)
			ci.draw_line(Vector2(x0, y), Vector2(x1, y), GameTheme.g("copper_hi", glow), 2.0)
		ci.draw_polyline(poly + PackedVector2Array([poly[0]]), GameTheme.g("outline"), 3.0, true)


static func _flame_half_width(w: float, f: float) -> float:
	return w * 0.5 * (1.0 - pow(f, 1.6)) * (1.0 + 0.25 * sin(f * PI))


## Контур «языка пламени»: широкий низ, бока сходятся в изогнутый острый верх.
static func _flame_poly(base: Vector2, w: float, h: float, lean: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var steps := 20
	for k in steps + 1:
		var f := float(k) / steps
		var cx := base.x + lean * f * f
		var half := _flame_half_width(w, f)
		var y := base.y - h * f
		left.append(Vector2(cx - half, y))
		right.append(Vector2(cx + half, y))
	right.reverse()
	return left + right


## Полуэллипс (купол): центр основания, полуширина, высота.
static func _dome(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps := 24
	for k in steps + 1:
		var a := PI + PI * k / steps
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


static func _outline(ci: CanvasItem, poly: PackedVector2Array, width := 3.0) -> void:
	ci.draw_polyline(poly + PackedVector2Array([poly[0]]), GameTheme.g("outline"), width, true)


## Минарет: тонкий ствол, два балкона, медный конус.
static func _minaret(ci: CanvasItem, base: Vector2, h: float, w: float) -> void:
	var shaft := Rect2(base.x - w / 2.0, base.y - h, w, h)
	ci.draw_rect(shaft, GameTheme.g("glass"))
	ci.draw_rect(shaft, GameTheme.g("outline"), false, 2.0)
	for f in [0.55, 0.78]:
		var y: float = base.y - h * f
		ci.draw_rect(Rect2(base.x - w * 0.9, y - 4, w * 1.8, 7), GameTheme.g("copper"))
	var cone := PackedVector2Array([Vector2(base.x - w * 0.6, base.y - h), Vector2(base.x + w * 0.6, base.y - h),
		Vector2(base.x, base.y - h - w * 3.2)])
	ci.draw_colored_polygon(cone, GameTheme.g("copper"))
	_outline(ci, cone, 2.0)


## Стамбул: Айя-София — низкий корпус с контрфорсами, полукупола, барабан с окнами,
## главный купол и четыре минарета по углам (внешние выше).
static func _sophia(ci: CanvasItem, base: Vector2, hmax: float, t: float) -> void:
	var stone := GameTheme.g("glass")
	var bw := hmax * 0.92
	var bh := hmax * 0.26
	# минареты позади корпуса
	var mw := maxf(6.0, hmax * 0.035)
	_minaret(ci, base + Vector2(-bw * 0.62, 0), hmax * 0.92, mw)
	_minaret(ci, base + Vector2(bw * 0.62, 0), hmax * 0.92, mw)
	_minaret(ci, base + Vector2(-bw * 0.44, 0), hmax * 0.8, mw)
	_minaret(ci, base + Vector2(bw * 0.44, 0), hmax * 0.8, mw)
	# корпус и контрфорсы
	var body := Rect2(base.x - bw / 2.0, base.y - bh, bw, bh)
	for sx in [-1.0, 1.0]:
		var bx: float = base.x + sx * bw * 0.5
		var but := PackedVector2Array([Vector2(bx, base.y), Vector2(bx + sx * hmax * 0.06, base.y),
			Vector2(bx, base.y - bh * 0.8)])
		ci.draw_colored_polygon(but, stone)
		_outline(ci, but, 2.0)
	ci.draw_rect(body, stone)
	ci.draw_rect(body, GameTheme.g("outline"), false, 3.0)
	# окна-арки корпуса светятся
	var n := 7
	for k in n:
		var wx := body.position.x + bw * (k + 0.5) / n
		var lit := 0.5 + 0.3 * sin(t * 1.1 + k * 1.7)
		ci.draw_rect(Rect2(wx - 5, base.y - bh * 0.62, 10, bh * 0.34), GameTheme.c("gold", lit))
		ci.draw_circle(Vector2(wx, base.y - bh * 0.62), 5.0, GameTheme.c("gold", lit))
	# полукупола по сторонам
	var top := base.y - bh
	for sx in [-1.0, 1.0]:
		var c := Vector2(base.x + sx * bw * 0.26, top)
		var d := _dome(c, bw * 0.16, hmax * 0.1)
		ci.draw_colored_polygon(d, stone)
		_outline(ci, d)
	# барабан с окнами
	var drum := Rect2(base.x - bw * 0.25, top - hmax * 0.08, bw * 0.5, hmax * 0.08)
	ci.draw_rect(drum, stone)
	for k in 9:
		var wx := drum.position.x + drum.size.x * (k + 0.5) / 9.0
		ci.draw_rect(Rect2(wx - 3, drum.position.y + 5, 6, drum.size.y - 10), GameTheme.g("copper_hi", 0.75))
	ci.draw_rect(drum, GameTheme.g("outline"), false, 3.0)
	# главный купол с медным ободом и бликом
	var dc := Vector2(base.x, drum.position.y)
	var dome := _dome(dc, bw * 0.27, hmax * 0.2)
	ci.draw_colored_polygon(dome, GameTheme.g("glass"))
	ci.draw_arc(dc + Vector2(-bw * 0.06, -hmax * 0.02), bw * 0.16, PI * 1.15, PI * 1.45, 10, GameTheme.g("shine", 0.6), 3.0)
	_outline(ci, dome)
	ci.draw_line(Vector2(dc.x - bw * 0.27, dc.y), Vector2(dc.x + bw * 0.27, dc.y), GameTheme.g("copper"), 5.0)
	ci.draw_line(dc + Vector2(0, -hmax * 0.2), dc + Vector2(0, -hmax * 0.2 - 12), GameTheme.g("outline"), 3.0)
	ci.draw_circle(dc + Vector2(0, -hmax * 0.2 - 14), 4.0, GameTheme.g("copper_hi"))


## Лондон: парламент с башенками, башня с часами (стрелки идут), перед ними мост с автобусом.
static func _london(ci: CanvasItem, base: Vector2, hmax: float, r: Rect2, t: float) -> void:
	var stone := GameTheme.f("skin2").darkened(0.18)
	var line := GameTheme.g("outline")
	# парламент
	var pw := hmax * 1.05
	var ph := hmax * 0.34
	var px := base.x - pw * 0.72
	var body := Rect2(maxf(px, r.position.x + 4), base.y - ph, pw * 0.86, ph)
	ci.draw_rect(body, stone.darkened(0.1))
	for k in 8:
		for j in 2:
			var lit := 0.45 + 0.35 * sin(t * 0.9 + k * 1.3 + j)
			ci.draw_rect(Rect2(body.position.x + body.size.x * (k + 0.3) / 8.0, body.position.y + ph * (0.18 + 0.4 * j), body.size.x * 0.05, ph * 0.26), GameTheme.c("gold", lit))
	ci.draw_rect(body, line, false, 3.0)
	for k in 5:  # башенки со шпилями
		var tx := body.position.x + body.size.x * k / 4.0
		var sp := PackedVector2Array([Vector2(tx - 7, body.position.y), Vector2(tx + 7, body.position.y), Vector2(tx, body.position.y - hmax * 0.13)])
		ci.draw_colored_polygon(sp, stone.lightened(0.05))
		_outline(ci, sp, 2.0)
	# башня с часами
	var w := hmax * 0.19
	var cx := base.x + hmax * 0.22
	var h := hmax * 0.54
	var shaft := Rect2(cx - w / 2, base.y - h, w, h)
	ci.draw_rect(shaft, stone)
	for k in 3:
		ci.draw_line(Vector2(cx + (k - 1) * w * 0.26, base.y - 4), Vector2(cx + (k - 1) * w * 0.26, base.y - h + 6), stone.darkened(0.28), 3.0)
	ci.draw_rect(shaft, line, false, 3.0)
	var cap := Rect2(cx - w * 0.62, base.y - h - w * 1.1, w * 1.24, w * 1.1)
	ci.draw_rect(cap, stone.lightened(0.08))
	ci.draw_rect(cap, line, false, 3.0)
	var cc := cap.get_center()
	var cr := w * 0.43
	ci.draw_circle(cc, cr + 3, GameTheme.g("copper"))
	ci.draw_circle(cc, cr, GameTheme.c("paper_light"))
	var a_min := t * TAU / 60.0
	var a_hr := a_min / 12.0 + 1.7
	ci.draw_line(cc, cc + Vector2(sin(a_hr), -cos(a_hr)) * cr * 0.55, GameTheme.c("ink"), 3.0)
	ci.draw_line(cc, cc + Vector2(sin(a_min), -cos(a_min)) * cr * 0.85, GameTheme.c("ink"), 2.0)
	var spire := PackedVector2Array([Vector2(cx - w * 0.6, cap.position.y), Vector2(cx - w * 0.3, cap.position.y - w * 0.5),
		Vector2(cx, cap.position.y - w * 1.15), Vector2(cx + w * 0.3, cap.position.y - w * 0.5), Vector2(cx + w * 0.6, cap.position.y)])
	ci.draw_colored_polygon(spire, GameTheme.f("c_teal").darkened(0.35))
	_outline(ci, spire)
	ci.draw_circle(Vector2(cx, cap.position.y - w * 1.15 - 5), 4.0, GameTheme.c("gold"))
	# мост и автобус
	var by := base.y - 12.0
	ci.draw_rect(Rect2(r.position.x, by, r.size.x, 14), stone.darkened(0.3))
	ci.draw_line(Vector2(r.position.x, by), Vector2(r.end.x, by), line, 3.0)
	var bw := maxf(44.0, hmax * 0.2)
	var bh := bw * 0.62
	var bx := r.position.x + fposmod(t * 26.0, r.size.x + bw * 2.0) - bw
	if bx >= r.position.x and bx + bw <= r.end.x:  # не вылезать за картинку (плитки тура)
		var bus := Rect2(bx, by - bh - 4, bw, bh)
		ci.draw_rect(bus, GameTheme.f("c_red"))
		for j in 2:
			for k in 4:
				ci.draw_rect(Rect2(bx + bw * (0.07 + 0.23 * k), bus.position.y + bh * (0.12 + 0.44 * j), bw * 0.17, bh * 0.24), GameTheme.c("paper_light"))
		ci.draw_rect(bus, line, false, 2.5)
		for k in [0.22, 0.78]:
			ci.draw_circle(Vector2(bx + bw * k, by - 4), bw * 0.09, line)


## Небоскрёб уступами: основание, ярусы, шпиль; огни бегут вверх.
static func _tower(ci: CanvasItem, base: Vector2, w: float, h: float, tiers: Array, t: float) -> void:
	var y := base.y
	for k in tiers.size():
		var tw: float = w * float(tiers[k][0])
		var th: float = h * float(tiers[k][1])
		var rr := Rect2(base.x - tw / 2.0, y - th, tw, th)
		ci.draw_rect(rr, GameTheme.g("glass").lightened(0.04 * k))
		var cols := maxi(2, int(tw / 13.0))
		var rows := maxi(1, int(th / 17.0))
		for j in rows:
			for i in cols:
				var on := 0.25 + 0.6 * pow(0.5 + 0.5 * sin(t * 1.3 + i * 1.9 + j * 2.7 + k), 2.0)
				ci.draw_rect(Rect2(rr.position.x + tw * (i + 0.28) / cols, rr.position.y + th * (j + 0.25) / rows, tw * 0.44 / cols, th * 0.5 / rows), GameTheme.g("copper_hi", on))
		ci.draw_rect(rr, GameTheme.g("outline"), false, 3.0)
		y -= th


## Нью-Йорк: небоскрёб со шпилем в середине, башни по бокам, справа — статуя с факелом.
static func _newyork(ci: CanvasItem, base: Vector2, hmax: float, t: float) -> void:
	_tower(ci, base + Vector2(-hmax * 0.42, 0), hmax * 0.24, hmax * 0.6, [[1.0, 0.7], [0.7, 0.3]], t + 2.0)
	_tower(ci, base + Vector2(hmax * 0.24, 0), hmax * 0.2, hmax * 0.46, [[1.0, 1.0]], t + 4.0)
	_tower(ci, base + Vector2(-hmax * 0.08, 0), hmax * 0.32, hmax * 0.8, [[1.0, 0.42], [0.76, 0.34], [0.46, 0.16], [0.26, 0.08]], t)
	var top := base + Vector2(-hmax * 0.08, -hmax * 0.8)
	ci.draw_line(top, top + Vector2(0, -hmax * 0.17), GameTheme.g("outline"), 7.0)
	ci.draw_line(top, top + Vector2(0, -hmax * 0.17), GameTheme.g("copper_hi"), 3.0)
	ci.draw_circle(top + Vector2(0, -hmax * 0.17), 4.0, GameTheme.c("danger", 0.4 + 0.6 * pow(0.5 + 0.5 * sin(t * 3.0), 2.0)))
	_statue(ci, base + Vector2(hmax * 0.52, 0), hmax * 0.52, t)


## Статуя: ступенчатый пьедестал, складки платья, венец из лучей, поднятый факел.
static func _statue(ci: CanvasItem, b: Vector2, h: float, t: float) -> void:
	var line := GameTheme.g("outline")
	var stone := GameTheme.f("skin2").darkened(0.25)
	var green := GameTheme.f("c_teal").lightened(0.12)
	for q in [[0.42, 0.0, 0.12], [0.28, 0.12, 0.26]]:
		var rr := Rect2(b.x - h * float(q[0]) / 2.0, b.y - h * (float(q[1]) + float(q[2])), h * float(q[0]), h * float(q[2]))
		ci.draw_rect(rr, stone)
		ci.draw_rect(rr, line, false, 2.5)
	var P := func(x: float, y: float) -> Vector2: return b + Vector2(x, -y) * h
	var arm := PackedVector2Array([P.call(0.04, 0.68), P.call(0.13, 0.92), P.call(0.17, 0.90), P.call(0.09, 0.62)])
	ci.draw_colored_polygon(arm, green)
	_outline(ci, arm, 2.0)
	var robe := PackedVector2Array([P.call(-0.12, 0.38), P.call(-0.09, 0.62), P.call(-0.05, 0.71), P.call(0.05, 0.71), P.call(0.09, 0.62), P.call(0.12, 0.38)])
	ci.draw_colored_polygon(robe, green)
	for k in [-0.05, 0.0, 0.05]:
		ci.draw_line(P.call(k, 0.40), P.call(k * 0.6, 0.64), green.darkened(0.25), 2.0)
	_outline(ci, robe, 2.0)
	var head: Vector2 = P.call(0.0, 0.76)
	for k in 5:
		var d := Vector2.from_angle(-PI * (0.15 + 0.175 * k))
		ci.draw_line(head, head + d * h * 0.12, line, 4.0)
		ci.draw_line(head, head + d * h * 0.115, green, 2.0)
	ci.draw_circle(head, h * 0.052 + 2, line)
	ci.draw_circle(head, h * 0.052, green)
	var fire: Vector2 = P.call(0.15, 0.95)
	ci.draw_circle(fire, h * (0.09 + 0.01 * sin(t * 7.0)), GameTheme.c("gold", 0.3))
	ci.draw_circle(fire, h * 0.045, GameTheme.c("gold"))


## Москва: зубчатая кремлёвская стена через весь кадр и Спасская башня с часами
## (стрелки идут по-настоящему: от t), шатёр с ярусами.
static func _kremlin(ci: CanvasItem, base: Vector2, hmax: float, r: Rect2, t: float) -> void:
	var brick := GameTheme.kit("restart", 0)
	var brick_dark := GameTheme.kit("restart", 2)
	var line := GameTheme.g("outline")
	# стена с «ласточкиными хвостами»
	var wh := hmax * 0.2
	var wall := Rect2(r.position.x, base.y - wh, r.size.x, wh)
	ci.draw_rect(wall, brick)
	var mw := 18.0
	var x := r.position.x + 4.0
	while x < r.end.x - mw:
		var m := PackedVector2Array([Vector2(x, wall.position.y), Vector2(x, wall.position.y - 14), Vector2(x + mw * 0.5, wall.position.y - 8),
			Vector2(x + mw, wall.position.y - 14), Vector2(x + mw, wall.position.y)])
		ci.draw_colored_polygon(m, brick)
		_outline(ci, m, 2.0)
		x += mw + 8.0
	ci.draw_rect(wall, line, false, 3.0)
	# Спасская башня: основание, ярус с часами, ярусы, шатёр
	var w := hmax * 0.26
	var tiers := [[w, 0.36], [w * 0.8, 0.16], [w * 0.62, 0.1], [w * 0.46, 0.08]]  # ширина, доля высоты
	var y := base.y
	var clock_c := Vector2.ZERO
	for k in tiers.size():
		var tw: float = tiers[k][0]
		var th: float = hmax * float(tiers[k][1])
		var rr := Rect2(base.x - tw / 2.0, y - th, tw, th)
		ci.draw_rect(rr, brick)
		ci.draw_rect(Rect2(rr.position.x - 4, rr.position.y - 5, rr.size.x + 8, 6), GameTheme.c("paper"))  # белый пояс
		ci.draw_rect(rr, line, false, 3.0)
		if k == 0:
			ci.draw_rect(Rect2(base.x - tw * 0.18, y - th * 0.45, tw * 0.36, th * 0.45), brick_dark)  # ворота
		if k == 1:
			clock_c = rr.get_center()
		y -= th
	# часы
	var cr := w * 0.26
	ci.draw_circle(clock_c, cr + 3, GameTheme.g("copper"))
	ci.draw_circle(clock_c, cr, GameTheme.c("paper_light"))
	var a_min := t * TAU / 60.0
	var a_hr := a_min / 12.0 + 1.0
	ci.draw_line(clock_c, clock_c + Vector2(sin(a_hr), -cos(a_hr)) * cr * 0.55, GameTheme.c("ink"), 3.0)
	ci.draw_line(clock_c, clock_c + Vector2(sin(a_min), -cos(a_min)) * cr * 0.85, GameTheme.c("ink"), 2.0)
	# шатёр
	var spire_w: float = float(tiers[3][0]) * 1.05
	var spire_h := hmax * 0.26
	var spire := PackedVector2Array([Vector2(base.x - spire_w / 2.0, y), Vector2(base.x + spire_w / 2.0, y), Vector2(base.x, y - spire_h)])
	ci.draw_colored_polygon(spire, GameTheme.c("success_dark"))
	_outline(ci, spire)
	ci.draw_line(Vector2(base.x, y - spire_h), Vector2(base.x, y - spire_h - 12), line, 3.0)
	ci.draw_circle(Vector2(base.x, y - spire_h - 14), 5.0, GameTheme.c("gold"))
