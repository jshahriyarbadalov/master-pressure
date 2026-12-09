## Мастерская (T-32): на что тратить заработанное. Только внешний вид,
## на сложность и решения не влияет.
extends RefCounted

## id, вид ("pipe" — материал труб, "water" — цвет воды), цена в монетах (0 — сразу есть).
## Золото можно купить, а можно получить пасхалкой «золотые трубы».
const ITEMS := [
	["copper", "pipe", 0], ["pvc", "pipe", 80], ["brass", "pipe", 150], ["chrome", "pipe", 300],
	["enamel", "pipe", 350], ["iron", "pipe", 500], ["patina", "pipe", 800], ["gold", "pipe", 1500],
	["blue", "water", 0], ["mint", "water", 100], ["hot", "water", 200], ["violet", "water", 250],
	["lemon", "water", 300], ["pink", "water", 350], ["lime", "water", 450],
	["goldwater", "water", -1],  ## только пасхалкой: 6 золотых вентилей у боссов
	["frost", "water", -1],  ## T-52: награда за 7 новогодних заказов
]


## Не продаётся — открывается пасхалкой.
static func secret(id: String) -> bool:
	return price(id) < 0


static func item(id: String) -> Array:
	for it in ITEMS:
		if it[0] == id:
			return it
	return []


static func kind(id: String) -> String:
	return String(item(id)[1])


static func price(id: String) -> int:
	return int(item(id)[2])


static func free_ids() -> Array:
	return ITEMS.filter(func(it): return it[2] == 0).map(func(it): return it[0])
