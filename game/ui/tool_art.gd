## Рисунки инструментов (T-98): переносной насос, горелка и деталь-шестерёнка.
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")


static func draw(ci: CanvasItem, kind: String, c: Vector2, s: float, t: float) -> void:
	match kind:
		"pump": _pump(ci, c, s, t)
		"torch": _torch(ci, c, s, t)
		_: gear(ci, c, s * 0.42, t)


static func gear(ci: CanvasItem, c: Vector2, r: float, t: float) -> void:
	for layer in [[GameTheme.g("outline"), 3.0], [GameTheme.g("copper"), 0.0]]:
		var o: float = layer[1]
		for k in 8:
			var d := Vector2.from_angle(TAU * k / 8.0 + t * 0.4)
			ci.draw_line(c + d * r * 0.6, c + d * (r + o), layer[0], r * 0.34 + o * 2.0)
		ci.draw_circle(c, r * 0.76 + o, layer[0])
	ci.draw_circle(c, r * 0.36 + 3.0, GameTheme.g("outline"))
	ci.draw_circle(c, r * 0.36, GameTheme.g("glass_dark"))


## Насос с ручкой: корпус, крыльчатка, две стрелки вверх.
static func _pump(ci: CanvasItem, c: Vector2, s: float, t: float) -> void:
	var o := GameTheme.g("outline")
	var r := s * 0.30
	ci.draw_arc(c + Vector2(0, -r * 0.75), r * 0.7, PI, TAU, 20, o, s * 0.12)
	ci.draw_arc(c + Vector2(0, -r * 0.75), r * 0.7, PI, TAU, 20, GameTheme.g("glass").lightened(0.25), s * 0.06)
	for x in [-1.0, 1.0]:
		var p := Rect2(c.x + x * s * 0.36 - s * 0.10, c.y - s * 0.09, s * 0.20, s * 0.18)
		ci.draw_rect(p.grow(3.0), o)
		ci.draw_rect(p, GameTheme.g("copper"))
	ci.draw_circle(c, r + 4.0, o)
	ci.draw_circle(c, r, GameTheme.g("copper"))
	ci.draw_circle(c, r * 0.74, GameTheme.g("glass_dark"))
	for k in 3:
		ci.draw_line(c, c + Vector2.from_angle(t * 4.0 + TAU * k / 3.0) * r * 0.62, GameTheme.g("copper_hi"), s * 0.055)
	ci.draw_circle(c, r * 0.16, GameTheme.g("copper_hi"))
	var a := c + Vector2(s * 0.34, -s * 0.34)
	for k in 2:
		var q := a + Vector2(0, s * 0.11 * k)
		ci.draw_polyline(PackedVector2Array([q + Vector2(-s * 0.1, 0), q + Vector2(0, -s * 0.1), q + Vector2(s * 0.1, 0)]), GameTheme.c("water_hi"), s * 0.05, true)


## Горелка: баллон, трубка и пламя.
static func _torch(ci: CanvasItem, c: Vector2, s: float, t: float) -> void:
	var o := GameTheme.g("outline")
	var tank := Rect2(c.x - s * 0.34, c.y - s * 0.06, s * 0.26, s * 0.46)
	ci.draw_rect(tank.grow(4.0), o)
	ci.draw_rect(tank, GameTheme.c("danger"))
	ci.draw_rect(Rect2(tank.position + Vector2(s * 0.04, s * 0.04), Vector2(s * 0.05, tank.size.y - s * 0.08)), GameTheme.c("light", 0.45))
	var pipe := PackedVector2Array([Vector2(tank.get_center().x, tank.position.y), Vector2(tank.get_center().x, c.y - s * 0.22), Vector2(c.x + s * 0.08, c.y - s * 0.22)])
	ci.draw_polyline(pipe, o, s * 0.15)
	ci.draw_polyline(pipe, GameTheme.g("copper"), s * 0.08)
	var tip := Vector2(c.x + s * 0.10, c.y - s * 0.22)
	for q in [[0.36, 0.13, GameTheme.g("copper_hi")], [0.24, 0.085, GameTheme.c("gold")], [0.13, 0.05, GameTheme.c("water_hi")]]:
		var len := s * float(q[0]) * (1.0 + 0.08 * sin(t * 17.0 + float(q[0]) * 40.0))
		var w := s * float(q[1])
		ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(len * 0.35, -w), tip + Vector2(len, 0), tip + Vector2(len * 0.35, w)]), q[2])
