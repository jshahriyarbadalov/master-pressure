extends "res://tests/test_case.gd"

## Новогоднее событие и лёд (T-52).

const Winter = preload("res://game/logic/winter.gd")
const Order = preload("res://game/logic/order.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")


func test_dates() -> bool:
	var was := Winter.force
	Winter.force = 0
	check(not Winter.active("2026-12-09"), "9 декабря — ещё нет")
	check(Winter.active(Winter.FROM), "с первого дня")
	check(Winter.active("2026-12-31") and Winter.active("2027-01-01"), "через Новый год")
	check(Winter.active(Winter.TO), "по последний день включительно")
	check(not Winter.active("2027-01-15"), "15 января — уже нет")
	Winter.force = 1
	check(Winter.active("2026-06-01"), "force=1 — всегда")
	Winter.force = was
	check_eq(Winter.index_of(Winter.key(3)), 3, "ключ ↔ номер")
	check_eq(Winter.index_of("2026-12-09"), -1, "заказ дня — не новогодний")
	return ok()


## Лёд хранится в уровне и переживает to_dict/from_dict; минимум ходов его учитывает.
func test_ice_in_level_and_moves() -> bool:
	var d: Dictionary = Winter.level(0)
	var lv = PressureLevel.from_dict(d)
	check(lv.ice().size() >= 2, "у первого заказа есть лёд")
	var back = PressureLevel.from_dict(lv.to_dict())
	check_eq(back.ice(), lv.ice(), "лёд сохраняется в словаре уровня")
	var sols: Array = Order.from_rots(lv, Order.decode_rots(d["winners"]))
	var best := 1 << 30
	var best_no_ice := 1 << 30
	var plain = lv.clone()
	plain.set_ice([])
	for s in sols:
		if Order._hard_ok_solution(lv.order, s):
			best = mini(best, Order.min_moves(lv, lv.rots, s["mask"], s["wet"]))
			best_no_ice = mini(best_no_ice, Order.min_moves(plain, plain.rots, s["mask"], s["wet"]))
	check_eq(int(lv.order["min_moves"]), best, "минимум в заказе — с учётом льда")
	check(best > best_no_ice, "лёд добавляет касания: %d > %d" % [best, best_no_ice])
	return ok()


## Пак: 7 заказов по нарастающей, у каждого лёд и зимний клиент на 3 языках.
func test_pack() -> bool:
	var pack: Dictionary = JsonIo.read(Winter.PACK)
	var levels: Array = pack["levels"]
	check_eq(levels.size(), Winter.COUNT, "7 новогодних заказов")
	var prev := 0
	for k in levels.size():
		var d: Dictionary = levels[k]
		check_eq(int(d["order"]["winter"]), k, "клиент по порядку")
		check(d["meta"]["ice"].size() >= 2, "заказ %d: лёд" % (k + 1))
		check(int(d["order"]["min_moves"]) >= prev, "заказ %d: не легче предыдущего" % (k + 1))
		prev = int(d["order"]["min_moves"])
		check(not d.get("winners", []).is_empty(), "заказ %d: есть решения" % (k + 1))
	for l in OrderTexts.LANGS:
		var t = OrderTexts.new(l)
		check_eq(t.data["winter"].size(), Winter.COUNT, "%s: 7 зимних клиентов" % l)
		for c in t.data["winter"]:
			for f in ["name", "place", "complaint", "thanks", "theme"]:
				check(String(c.get(f, "")) != "", "%s: %s.%s" % [l, c.get("id", "?"), f])
		var c0: Dictionary = t.client({"winter": 2, "client_id": 5})
		check_eq(c0["id"], "w3", "%s: клиент заказа — из зимнего списка" % l)
	return ok()
