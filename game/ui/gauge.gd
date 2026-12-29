## Манометр (T-92): один и тот же прибор на кранах поля и на экране «Как играть».
## Зелёная зона у всех кранов на одном месте: стрелка в ней — напора хватает.
## Кольцо того же цвета, что и ответ, — видно и на маленьких полях.
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")
const PixelArt = preload("res://game/ui/pixel_art.gd")

const GREEN_FROM := 0.62    ## доля шкалы, с которой начинается зелёная зона


## Доля шкалы 0..1 → угол: от «без двадцати» через верх до «двадцать минут».
static func angle(f: float) -> float:
	return deg_to_rad(135.0 + 270.0 * f)


## c — центр, s — размер клетки, state — dry / low / ok, f — где стрелка (0..1).
static func draw(ci: CanvasItem, c: Vector2, s: float, state: String, f: float) -> void:
	var ink := GameTheme.g("outline")
	var ring := GameTheme.g("copper")
	if state == "ok":
		ring = GameTheme.c("success")
	elif state == "low":
		ring = GameTheme.c("tap_low")
	ci.draw_circle(c, s * 0.43, ink)
	ci.draw_circle(c, s * 0.39, ring)
	ci.draw_circle(c, s * 0.33, Color(PixelArt.C["gauge_dry"]))
	var zone := s * 0.12
	ci.draw_arc(c, s * 0.265, angle(0.0), angle(GREEN_FROM - 0.02), 24, GameTheme.c("tap_low"), zone, true)
	ci.draw_arc(c, s * 0.265, angle(GREEN_FROM + 0.02), angle(1.0), 16, GameTheme.c("success"), zone, true)
	# острая стрелка: широкая у оси, сходится в точку у края шкалы, сзади короткий хвост
	var dir := Vector2.from_angle(angle(f))
	var side := dir.orthogonal() * maxf(2.5, s * 0.07)
	var hand := PackedVector2Array([c + dir * s * 0.33, c + side, c - dir * s * 0.13, c - side])
	ci.draw_colored_polygon(hand, ink)
	hand.append(hand[0])
	ci.draw_polyline(hand, ink, maxf(1.0, s * 0.012), true)  # сглаживает края
	ci.draw_circle(c, s * 0.08, ink)
	ci.draw_circle(c, s * 0.035, GameTheme.g("copper"))
