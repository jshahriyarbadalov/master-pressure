## Инструменты мастера (T-98, 1.1.0): то, что помогает решать заказы, а не только украшает.
##   pump  — переносной насос: ставится на прямую трубу, вода после него сильнее;
##   torch — горелка: топит лёд на одной трубе, ход на это не тратится.
## Собираются из деталей — деталь дают за победу над Рауфом, за босса две — или покупаются за монеты.
## На один заказ — один инструмент; тратится, только когда заказ выполнен.
extends RefCounted

const Pieces = preload("res://game/logic/pieces.gd")

const KINDS := ["pump", "torch"]
const PARTS := {"pump": 5, "torch": 3}      ## деталей на сборку
const PRICE := {"pump": 200, "torch": 120}  ## или монет
const BACKFILL := 15  ## столько деталей, не больше, получает тот, кто играл до 1.1.0


## Клетки, где инструмент сработает.
static func targets(lv, kind: String) -> Array:
	var out := []
	for i in lv.w * lv.h:
		if kind == "pump" and lv.kinds[i] == Pieces.STRAIGHT and not lv.is_pump(i) and not lv.is_iced(i):
			out.append(i)
		elif kind == "torch" and lv.is_iced(i):
			out.append(i)
	return out


static func use(lv, kind: String, i: int) -> void:
	if kind == "pump":
		lv.pumps.append(i)
	else:
		lv.thaw(i)


static func empty() -> Dictionary:
	return {"pump": 0, "torch": 0}
