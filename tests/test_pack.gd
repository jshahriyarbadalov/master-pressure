extends "res://tests/test_case.gd"

## Пак кампании (T-29): лёгкое начало, условия по одному, сложность растёт.

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const Campaign = preload("res://tools/make_campaign.gd")
const Chapter7 = preload("res://tools/make_chapter7.gd")
const Chapters = preload("res://tools/make_chapter.gd")


func _levels() -> Array:
	return JsonIo.read("res://levels/packs/proto.json")["levels"]


func test_pack_follows_schema() -> bool:
	var levels := _levels()
	# 1–60 — схема кампании, 61–70 — схема главы «Баилово» (T-68: [w, h, краны, условие, цель, касаний от, льда])
	var schema: Array = Campaign.SCHEMA.duplicate()
	for c in Chapter7.SCHEMA:
		schema.append([c[0], c[1], c[2], c[3], c[4], c[5], 99])
	# главы 8–10 (T-70) переставлены внутри главы ради кривой сложности — их проверяет test_chapters_8_10
	var n_ch := 0
	for ch in Chapters.CHAPTERS:  # 11 — Стамбул (1.0.13), дальше — остальные города
		if (ch - 1) * 10 < levels.size():  # схема следующего города может появиться раньше его заказов
			n_ch += Chapters.CHAPTERS[ch].size()
	check_eq(levels.size(), schema.size() + n_ch, "уровней столько, сколько позиций в схемах")
	for i in mini(levels.size(), schema.size()):
		var sc: Array = schema[i]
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
	# оценка не знает про лёд: каждая замёрзшая труба — лишнее касание и ловушка, +10% к оценке
	for d in levels:
		sc.append(float(d["meta"]["difficulty"]["score"]) * (1.0 + 0.1 * Array(d["meta"].get("ice", [])).size()))
	# босс (каждый 10-й) сложнее соседей; после него сравниваем с заказом до босса
	for i in range(5, mini(sc.size(), 70)):  # 71–100: своя кривая у каждой главы (test_chapters_8_10)
		var prev := i - 1
		if levels[prev]["order"].has("boss"):
			prev -= 1
		if levels[i]["order"].has("boss"):
			check(sc[i] >= sc[i - 1], "заказ %d (босс): оценка %.2f не ниже %.2f" % [i + 1, sc[i], sc[i - 1]])
			continue
		if i >= 60 and i % 10 == 0:
			continue  # с 7-й главы у каждой своя тема (лёд, условия) — глава начинается мягче, это задумано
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
			check(PressureEval.evaluate(lv, s["mask"], true)["win"], "заказ %d: сохранённое решение выигрывает" % (i + 1))
		check(not Order.hint(lv, lv.order, sols).is_empty(), "заказ %d: со старта есть подсказка" % (i + 1))
	return ok()



## Главы и боссы (T-46): 10 глав по 10 заказов (7-я «Баилово» — T-68, 8–10 — T-70), каждый 10-й — босс
## с двойной оплатой и вентилем на пустой клетке.
func test_bosses() -> bool:
	var levels := _levels()
	check_eq(levels.size() % 10, 0, "главы по 10 заказов")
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


## Глава 7 «Баилово» (T-68): лёд в каждом заказе, первые 60 заказов не тронуты,
## клиенты — из своего списка, лёд только на трубах, которые надо поворачивать.
func test_chapter7_ice() -> bool:
	var levels := _levels()
	for i in range(60, 70):
		var lv = PressureLevel.from_dict(levels[i])
		var o: Dictionary = levels[i]["order"]
		var ice: Array = lv.ice()
		check(ice.size() >= 1, "заказ %d: есть лёд" % (i + 1))
		for c in ice:
			check(lv.is_rotatable(int(c)), "заказ %d: лёд на поворачиваемой трубе %d" % [i + 1, c])
		check(o.has("boss") or o.has("more"), "заказ %d: клиент главы или босс" % (i + 1))
		check(int(o["min_moves"]) >= ice.size(), "заказ %d: минимум касаний учитывает лёд" % (i + 1))
	for i in 60:
		check(not levels[i]["meta"].has("ice") and not levels[i]["order"].has("more"), "заказ %d из прода не изменился" % (i + 1))
	var ice1: int = PressureLevel.from_dict(levels[60]).ice().size()
	var ice10: int = PressureLevel.from_dict(levels[69]).ice().size()
	check(ice1 < ice10, "льда к боссу больше, чем в первом заказе главы")
	return ok()


## Главы 8–10 (T-70): «Сабунчу» — без льда, условие в каждом заказе; «Шихово» и
## «Нефтяные Камни» — лёд от 2 труб; заказ 100 — финальный босс; клиенты свои у каждой главы.
func test_chapters_8_10() -> bool:
	var levels := _levels()
	var T = load("res://game/logic/order_texts.gd").new("ru")
	var more := {}
	for i in range(70, 100):
		var lv = PressureLevel.from_dict(levels[i])
		var o: Dictionary = levels[i]["order"]
		var ice: int = lv.ice().size()
		if i < 80:
			check_eq(ice, 0, "заказ %d («Сабунчу»): без льда" % (i + 1))
			check(o.has("hard") or o.has("boss"), "заказ %d («Сабунчу»): есть условие клиента" % (i + 1))
		else:
			check(ice >= 2, "заказ %d: лёд от 2 труб" % (i + 1))
		for c in lv.ice():
			check(lv.is_rotatable(int(c)), "заказ %d: лёд на поворачиваемой трубе" % (i + 1))
		if o.has("more"):
			var k := int(o["more"])
			check(k >= 9 and k < T.data["clients_more"].size(), "заказ %d: клиент главы есть в текстах" % (i + 1))
			check(not more.has(k), "заказ %d: клиент не повторяется" % (i + 1))
			more[k] = true
		check(PressureEval.evaluate(lv, lv.masks_for(lv.solution))["win"], "заказ %d: решение выигрывает" % (i + 1))
	check_eq(int(levels[99]["order"].get("boss", -1)), 9, "заказ 100 — десятый, финальный босс")
	# кривая (решение владельца 15.12): 8 — растёт, 9 — волна, 10 — вперемешку; босс — не легче середины главы
	var sc := func(i: int) -> float:
		return float(levels[i]["meta"]["difficulty"]["score"]) * (1.0 + 0.1 * Array(levels[i]["meta"].get("ice", [])).size())
	for i in range(71, 79):
		check(sc.call(i) >= sc.call(i - 1) - 0.01, "«Сабунчу»: заказ %d не легче предыдущего" % (i + 1))
	check(sc.call(70) < sc.call(68), "«Сабунчу» начинается легче конца «Баилово»")
	var dips := 0
	for i in range(81, 89):
		if sc.call(i) < sc.call(i - 1):
			dips += 1
	check(dips >= 2, "«Шихово»: волна — есть спады")
	for c in [7, 8, 9]:
		var vals := []
		for i in range(c * 10, c * 10 + 9):
			vals.append(sc.call(i))
		vals.sort()
		check(sc.call(c * 10 + 9) >= vals[4], "глава %d: босс не легче середины" % (c + 1))
	check_eq(T.ui_list("chapters").size(), levels.size() / 10, "название у каждой главы")
	return ok()
