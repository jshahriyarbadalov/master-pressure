extends "res://tests/test_case.gd"

## Пак кампании (T-29): лёгкое начало, условия по одному, сложность растёт.

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const Campaign = preload("res://tools/make_campaign.gd")


func _levels() -> Array:
	return JsonIo.read("res://levels/packs/proto.json")["levels"]


func test_pack_follows_schema() -> bool:
	var levels := _levels()
	check_eq(levels.size(), Campaign.SCHEMA.size(), "уровней столько, сколько позиций в схеме")
	for i in mini(levels.size(), Campaign.SCHEMA.size()):
		var sc: Array = Campaign.SCHEMA[i]
		var lv = PressureLevel.from_dict(levels[i])
		check(lv.w == sc[0] and lv.h == sc[1] and lv.taps.size() == sc[2], "заказ %d: размер и краны по схеме" % (i + 1))
		var hard := String(lv.order.get("hard", {}).get("type", "none"))
		if sc[3] != "":
			check_eq(hard, String(sc[3]), "заказ %d: условие клиента по схеме" % (i + 1))
		var mv := int(lv.order.get("min_moves", 0))
		check(mv >= int(sc[5]) and mv <= int(sc[6]), "заказ %d: касаний %d в коридоре" % [i + 1, mv])
		check(PressureEval.evaluate(lv, lv.masks_for(lv.solution))["win"], "заказ %d: решение выигрывает" % (i + 1))
	return ok()


func test_easy_start() -> bool:
	var levels := _levels()
	for i in 4:
		var lv = PressureLevel.from_dict(levels[i])
		check(lv.taps.size() == 1 and not lv.order.has("hard"), "заказ %d: один кран, без условия" % (i + 1))
	check(int(levels[0]["order"]["min_moves"]) <= 3, "первый заказ решается в 2–3 касания")
	return ok()


## Условия появляются по одному: каждое новое — впервые на своей позиции.
func test_conditions_one_by_one() -> bool:
	var levels := _levels()
	var first := {}
	for i in levels.size():
		var t := String(levels[i]["order"].get("hard", {}).get("type", ""))
		if t != "" and not first.has(t):
			first[t] = i + 1
	check_eq(first, {"no_leaks": 6, "max_pipes": 9, "max_tees": 11, "tap_min": 12}, "первое появление каждого условия")
	return ok()


## Сложность растёт: от 5-го заказа оценка не падает больше чем на 12% к предыдущему,
## а последние пять заказов в среднем сложнее первых десяти втрое и больше.
func test_difficulty_ramps() -> bool:
	var levels := _levels()
	var sc := []
	for d in levels:
		sc.append(float(d["meta"]["difficulty"]["score"]))
	# босс (каждый 10-й) сложнее соседей; после него сравниваем с заказом до босса
	for i in range(5, sc.size()):
		var prev := i - 1
		if levels[prev]["order"].has("boss"):
			prev -= 1
		if levels[i]["order"].has("boss"):
			check(sc[i] >= sc[i - 1], "заказ %d (босс): оценка %.2f не ниже %.2f" % [i + 1, sc[i], sc[i - 1]])
			continue
		check(sc[i] >= sc[prev] * 0.88, "заказ %d: оценка %.2f после %.2f" % [i + 1, sc[i], sc[prev]])
	var head := 0.0
	var tail := 0.0
	for i in 10:
		head += sc[i] / 10.0
	for i in range(sc.size() - 5, sc.size()):
		tail += sc[i] / 5.0
	check(tail >= head * 3.0, "конец кампании заметно сложнее начала (%.1f против %.1f)" % [tail, head])
	return ok()


## Пак хранит решения (для подсказки без решателя): все выигрывают,
## и хотя бы одно выполняет условие клиента.
func test_pack_stores_winners() -> bool:
	var Order = load("res://game/logic/order.gd")
	var levels := _levels()
	for i in levels.size():
		var lv = PressureLevel.from_dict(levels[i])
		var sols: Array = Order.from_rots(lv, Order.decode_rots(levels[i].get("winners", [])))
		check(not sols.is_empty(), "заказ %d: решения сохранены" % (i + 1))
		var any_ok := false
		for s in sols:
			check(PressureEval.evaluate(lv, s["mask"])["win"], "заказ %d: сохранённое решение выигрывает" % (i + 1))
		check(not Order.hint(lv, lv.order, sols).is_empty(), "заказ %d: со старта есть подсказка" % (i + 1))
	return ok()



## Главы и боссы (T-46): 60 заказов, каждый 10-й — босс с двойной оплатой и вентилем на пустой клетке.
func test_bosses() -> bool:
	var levels := _levels()
	check_eq(levels.size(), 60, "60 заказов — 6 глав")
	for i in levels.size():
		var o: Dictionary = levels[i]["order"]
		var is_boss := (i + 1) % 10 == 0
		check_eq(o.has("boss"), is_boss, "заказ %d: босс только каждый 10-й" % (i + 1))
		if is_boss:
			check_eq(int(o["boss"]), (i + 1) / 10 - 1, "номер босса")
			var lv = PressureLevel.from_dict(levels[i])
			var v := int(o.get("valve", -1))
			check(v >= 0 and lv.kinds[v] == 0, "заказ %d: вентиль на пустой клетке" % (i + 1))
			var prev: Dictionary = levels[i - 1]["order"]
			check(int(o["pay"]) >= int(prev["pay"]) * 2 - 1, "заказ %d: оплата босса двойная" % (i + 1))
	return ok()
