## «Стекло и медь» (T-60, 1.0.11): труба поля — толстая стеклянная трубка с тёмным
## контуром и цветным кантом, вода видна внутри, хомуты на стыках клеток. Рисуется кодом
## (без текстур), поэтому одна и та же функция работает на поле и в Мастерской.
## Цвет канта и хомутов — материал труб из Мастерской (T-84: кант по всей длине —
## труба видна на любом фоне, а купленный материал заметен), цвет воды — вода из Мастерской.
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")
const PixelArt = preload("res://game/ui/pixel_art.gd")

## Направления маски: бит d — 0=N 1=E 2=S 3=W (как в Pieces).
const DIRS := [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0)]


## Ширины относительно клетки.
static func widths(cell: float) -> Dictionary:
	return {"out": cell * 0.44, "rim": cell * 0.39, "glass": cell * 0.30, "water": cell * 0.21, "streak": maxf(2.0, cell * 0.05)}


## Цвета хомута по материалу труб: [тёмный, тело, блик].
static func clamp_colors(mat: String = "") -> Array:
	var m := mat if mat != "" else PixelArt.pipe_mat
	var pal: Array = PixelArt.MATERIALS.get(m, PixelArt.MATERIALS["copper"])
	return [Color(pal[0]), Color(pal[1]), Color(pal[2])]


## Кант вдоль трубы — светлее хомута, чтобы держать контраст и на тёмном фоне «Ночь».
static func rim_color(mat: String = "") -> Color:
	var cc := clamp_colors(mat)
	return (cc[1] as Color).lerp(cc[2], 0.4)


## Нарисовать трубу с концами mask в точке c (в локальных координатах ci).
## wet: 0 — сухо, 0..1 — вода (доля ширины при заливке), out_dirs — битовая маска
## концов, куда вода вытекает (для направления бликов).
static func draw(ci: CanvasItem, c: Vector2, cell: float, mask: int, wet: float, water: Color,
		out_dirs: int = 0, t: float = 0.0, clamps := true, mat: String = "", water_k := 1.0) -> void:
	var w := widths(cell)
	var h := cell / 2.0
	var outline := GameTheme.g("outline")
	var glass := GameTheme.g("glass") if wet > 0.0 else GameTheme.g("glass_dry")
	var ends: Array[Vector2] = []
	for d in 4:
		if mask & (1 << d):
			ends.append(DIRS[d])
	var rim := rim_color(mat)
	# контур, кант и стекло: отрезки от центра к краям + круглый стык в центре
	for layer in [[outline, w["out"]], [rim, w["rim"]], [glass, w["glass"]]]:
		for dv in ends:
			ci.draw_line(c, c + dv * h, layer[0], layer[1])
		ci.draw_circle(c, layer[1] / 2.0, layer[0])
	# вода внутри
	if wet > 0.0:
		var ww: float = float(w["water"]) * clampf(wet, 0.0, 1.0) * water_k
		for dv in ends:
			ci.draw_line(c, c + dv * h, water, ww)
		ci.draw_circle(c, ww / 2.0, water)
		if wet >= 1.0:
			# бегущие блики: от центра наружу к концам, куда вода вытекает, и внутрь — откуда втекает
			var period := cell * 0.34
			var dash := period * 0.38
			var light := GameTheme.c("light", 0.6)
			for d in 4:
				if not (mask & (1 << d)):
					continue
				var dv: Vector2 = DIRS[d]
				var outward := (out_dirs & (1 << d)) != 0
				var off := fposmod(t * cell * 0.9, period)
				var s := -period + off
				while s < h:
					var a := s if outward else h - s - dash
					var b := a + dash
					a = clampf(a, 0.0, h)
					b = clampf(b, 0.0, h)
					if b > a + 0.5:
						ci.draw_line(c + dv * a, c + dv * b, light, w["streak"])
					s += period
			# пузырьки
			for k in 2:
				var dv2: Vector2 = ends[k % ends.size()]
				var ph := fposmod(t * 0.7 + k * 0.5 + c.x * 0.013, 1.0)
				var perp := Vector2(-dv2.y, dv2.x) * ww * (0.18 if k == 0 else -0.18)
				ci.draw_rect(Rect2(c + dv2 * h * ph + perp - Vector2.ONE * cell * 0.025, Vector2.ONE * cell * 0.05), GameTheme.c("light", 0.75))
	# блик на стекле — тонкая линия сверху/слева
	var shine := GameTheme.g("shine", 0.55 if wet > 0.0 else 0.25)
	for dv in ends:
		var perp := Vector2(dv.y, -dv.x) if dv.x != 0 else Vector2(-1, 0)
		if dv.x != 0:
			perp = Vector2(0, -1)
		var o: Vector2 = perp * w["glass"] * 0.3
		ci.draw_line(c + dv * w["glass"] * 0.2 + o, c + dv * (h - cell * 0.1) + o, shine, maxf(1.5, cell * 0.025))
	# медные хомуты на концах
	if clamps:
		var cc := clamp_colors(mat)
		for dv in ends:
			var e: Vector2 = c + dv * (h - cell * 0.035)
			var long: float = w["out"] * 1.0
			var thick := cell * 0.06
			var r := Rect2(e - Vector2(thick, long) / 2.0, Vector2(thick, long)) if dv.x != 0 else Rect2(e - Vector2(long, thick) / 2.0, Vector2(long, thick))
			ci.draw_rect(r.grow(cell * 0.02), outline)
			ci.draw_rect(r, cc[1])
			ci.draw_rect(Rect2(r.position, Vector2(r.size.x, cell * 0.025)) if dv.x == 0 else Rect2(r.position, Vector2(cell * 0.025, r.size.y)), cc[2])
