## Подарки от боссов (T-102, 1.1.0): каждый важный клиент дарит вещь на полку в Мастерской.
## Номер подарка — номер босса. Отдельно не сохраняется: босс выполнен — подарок твой,
## поэтому у старых игроков и после облака полка сразу правильная.
extends RefCounted

const KINDS := ["armudu", "carpet", "yacht", "medal", "pomegranate", "towers", "skates", "train", "shell", "derrick", "nazar", "matryoshka", "phonebox", "taxi"]
## Особые подарки — не от боссов. Номера с запасом: боссы новых городов до них не дойдут.
const GLOBE := 1000  ## снежный шар: все 7 новогодних заказов (T-105), после события его не получить
const CUP := 1001    ## кубок: первая победа в гонке из пяти заказов (T-106)
const SPECIAL := {GLOBE: "globe", CUP: "cup"}
const PRIZE := "caspian"  ## фон поля за полную полку Баку


static func kind(id: int) -> String:
	return String(SPECIAL[id]) if SPECIAL.has(id) else KINDS[id]


## Номер босса -> номер его заказа в паке. Боссы без подарка (новые города) не попадают.
static func boss_orders(levels: Array) -> Dictionary:
	var out := {}
	for i in levels.size():
		var o: Dictionary = levels[i].get("order", {})
		if o.has("boss") and int(o["boss"]) < KINDS.size():
			out[int(o["boss"])] = i
	return out


## Какие подарки уже на полке.
static func have(orders: Dictionary, done: Dictionary) -> Array:
	return orders.keys().filter(func(b): return done.has(orders[b]))


## Подарки заказов [from, to) — например, одного города.
static func of_span(orders: Dictionary, from: int, to: int) -> Array:
	return orders.keys().filter(func(b): return int(orders[b]) >= from and int(orders[b]) < to)
