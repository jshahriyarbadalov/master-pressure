## Достижения Play Games (T-58, 1.0.15). Всё считается из сохранения, отдельных счётчиков нет:
## кто играл до 1.0.15, получит заслуженное сразу после входа.
## Названия и картинки — в Play Console (store/play_games/), номера — data/play_games.json.
extends RefCounted

const Shop = preload("res://game/logic/shop.gd")

const KEYS := ["first_order", "orders_5", "boss_1", "orders_25", "orders_50", "orders_100",
	"bonus_5", "bonus_25", "stars_1", "stars_25", "shop_1", "daily_1", "daily_7",
	"istanbul", "istanbul_10", "gold", "valve_1", "valves_10", "master"]


## s — словарь сохранения (main.save_dict). Возвращает ключи заслуженных достижений.
static func unlocked(s: Dictionary) -> Array:
	var done: Dictionary = s.get("done", {})
	var bonus := 0
	var stars := 0
	var boss := false
	var ist := 0
	for k in done:
		var i := int(k)
		if int(done[k]) >= 2:
			bonus += 1
		if int(done[k]) >= 3:
			stars += 1
		if i % 10 == 9:
			boss = true
		if i >= 100 and i < 110:
			ist += 1
	var days := 0
	for k in s.get("daily", {}):
		if not String(k).contains(":"):  # "winter:…", "secret:…" — не заказ дня
			days += 1
	var bought := false
	for id in s.get("owned", []):
		if id != "gold" and not Shop.item(id).is_empty() and Shop.price(id) > 0:  # золото бывает подарком
			bought = true
	var valves: int = Array(s.get("valves", [])).size()
	var n := done.size()
	var got := {
		"first_order": n >= 1, "orders_5": n >= 5, "boss_1": boss,
		"orders_25": n >= 25, "orders_50": n >= 50, "orders_100": n >= 100,
		"bonus_5": bonus >= 5, "bonus_25": bonus >= 25, "stars_1": stars >= 1, "stars_25": stars >= 25,
		"shop_1": bought, "daily_1": days >= 1, "daily_7": days >= 7,
		"istanbul": Array(s.get("tickets", [])).has("istanbul"), "istanbul_10": ist >= 10,
		"gold": bool(s.get("gold", false)), "valve_1": valves >= 1, "valves_10": valves >= 10,
		"master": s.get("daily", {}).has("secret:master"),
	}
	return KEYS.filter(func(k): return got[k])
