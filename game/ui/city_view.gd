## Картинка текущего города на главном экране (1.0.13, идея владельца 18.12):
## одна узнаваемая достопримечательность + низкие дома + вода внизу.
## Нарисовано кодом в стиле «Стекло и медь», цвета только из GameTheme.
##   Баку     — три Пламенные башни, по фасаду бегут огни.
##   Стамбул  — Галатская башня, по Босфору плывёт паром.
##   Москва   — для 1.0.14 (город пока «скоро»).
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
			_galata(ci, Vector2(r.position.x + r.size.x * 0.58, ground), r.size.y * 0.76, t)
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
		ci.draw_line(Vector2(bx, by), Vector2(bx + 22.0, by), GameTheme.c("water_hi", 0.45), 2.0)
	if id == "istanbul":
		var fx := r.position.x + fposmod(t * 22.0, r.size.x + 160.0) - 80.0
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


## Стамбул: Галатская башня — каменный ствол, балкон-галерея, ряд окон и конус крыши.
static func _galata(ci: CanvasItem, base: Vector2, hmax: float, t: float) -> void:
	var w := hmax * 0.24
	var body_h := hmax * 0.62
	var stone := GameTheme.g("glass")
	var line := GameTheme.g("outline")
	# ствол чуть сужается кверху
	var body := PackedVector2Array([base + Vector2(-w * 0.55, 0), base + Vector2(w * 0.55, 0),
		base + Vector2(w * 0.47, -body_h), base + Vector2(-w * 0.47, -body_h)])
	ci.draw_colored_polygon(body, stone)
	ci.draw_polyline(body + PackedVector2Array([body[0]]), line, 3.0, true)
	# кладка
	for k in range(1, 6):
		var y := base.y - body_h * k / 6.0
		ci.draw_line(Vector2(base.x - w * 0.5, y), Vector2(base.x + w * 0.5, y), GameTheme.g("glass_dark"), 2.0)
	# узкие окна внизу
	for k in 2:
		var wy := base.y - body_h * (0.3 + 0.28 * k)
		ci.draw_rect(Rect2(base.x - 4, wy - 16, 8, 16), GameTheme.g("copper_hi", 0.7))
	# галерея: выступ с перилами и арками-окнами, в них тёплый свет
	var top := base.y - body_h
	var gal := Rect2(base.x - w * 0.62, top - hmax * 0.12, w * 1.24, hmax * 0.12)
	ci.draw_rect(Rect2(gal.position.x - 6, gal.end.y - 6, gal.size.x + 12, 8), GameTheme.g("copper"))
	ci.draw_rect(gal, stone)
	var arches := 5
	for k in arches:
		var ax := gal.position.x + gal.size.x * (k + 0.5) / arches
		var lit := 0.55 + 0.35 * sin(t * 1.3 + k)
		ci.draw_rect(Rect2(ax - 6, gal.position.y + 8, 12, gal.size.y - 16), GameTheme.c("gold", lit))
	ci.draw_rect(gal, line, false, 3.0)
	# конус крыши и шпиль
	var cone_h := hmax * 0.24
	var cone := PackedVector2Array([Vector2(gal.position.x - 4, gal.position.y), Vector2(gal.end.x + 4, gal.position.y),
		Vector2(base.x, gal.position.y - cone_h)])
	ci.draw_colored_polygon(cone, GameTheme.g("copper"))
	ci.draw_line(Vector2(base.x - 2, gal.position.y - 4), Vector2(base.x - 2, gal.position.y - cone_h + 10), GameTheme.g("copper_hi"), 4.0)
	ci.draw_polyline(cone + PackedVector2Array([cone[0]]), line, 3.0, true)
	ci.draw_line(Vector2(base.x, gal.position.y - cone_h), Vector2(base.x, gal.position.y - cone_h - 14), line, 3.0)
	ci.draw_circle(Vector2(base.x, gal.position.y - cone_h - 16), 4.0, GameTheme.g("copper_hi"))
