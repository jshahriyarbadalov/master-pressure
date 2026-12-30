extends "res://tests/test_case.gd"

## T-94: Лондон — заглушка. Один конец: принимает воду и дальше не пускает, протечки нет.

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const PressureSolver = preload("res://game/logic/pressure_solver.gd")
const Pieces = preload("res://game/logic/pieces.gd")
const Order = preload("res://game/logic/order.gd")
const Advice = preload("res://game/logic/advice.gd")
const Tour = preload("res://game/logic/tour.gd")
const City = preload("res://tests/city_case.gd")


## Бак — тройник — кран, под тройником заглушка (поворот cap: 0 — вверх, к тройнику).
func _tee(cap: int):
	var lv = PressureLevel.from_rows(["SYT", ".C."], 6, [1], {Vector2i(2, 0): 4})
	lv.set_rots_from_rows(["010", "0%d0" % cap])  # тройник: запад, восток, юг
	return lv


func test_cap_stops_leak() -> bool:
	var open = _tee(1)
	var shut = _tee(0)
	var a := PressureEval.evaluate(open, open.masks())
	var b := PressureEval.evaluate(shut, shut.masks())
	check_eq(int(a["leaks"]), 1, "заглушка отвёрнута — протечка")
	check_eq(int(b["leaks"]), 0, "заглушка закрывает конец — протечки нет")
	check(b["connected"] and b["wet"][4] == 1, "вода до заглушки доходит")
	check(int(b["taps"][0]) > int(a["taps"][0]), "и напор выше")
	check_eq(String(Advice.advise(open, {}, a).get("key", "")), "low_cap" if not a["win"] else "", "совет: поверни заглушку")
	return ok()


func test_cap_piece() -> bool:
	check_eq(Pieces.from_char("C"), Pieces.CAP, "буква C в уровне")
	check_eq(Pieces.to_char(Pieces.CAP), "C", "и обратно")
	check_eq(Pieces.distinct_rots(Pieces.CAP).size(), 4, "четыре разных поворота")
	var lv = _tee(1)
	check(lv.is_rotatable(4), "заглушку можно крутить")
	var back = PressureLevel.from_dict(JSON.parse_string(JSON.stringify(lv.to_dict())))
	check_eq(back.kinds, lv.kinds, "сохраняется в JSON")
	return ok()


## Решатель с заглушками сходится с полным перебором всех поворотов.
func test_solver_matches_brute_force() -> bool:
	var rows := ["SYIT", "LCYL", "TLIC"]
	for hh in [4, 6, 8]:
		var lv = PressureLevel.from_rows(rows, hh, [1], {Vector2i(3, 0): 1, Vector2i(0, 2): 1})
		var cells := []
		var opts := []
		for i in lv.w * lv.h:
			if lv.is_rotatable(i):
				cells.append(i)
				opts.append(Pieces.distinct_rots(lv.kinds[i]))
		var wins := {}
		var idx := []
		idx.resize(cells.size())
		idx.fill(0)
		var rots := PackedByteArray()
		rots.resize(lv.w * lv.h)
		while true:
			for j in cells.size():
				rots[cells[j]] = opts[j][idx[j]]
			var m: PackedByteArray = lv.masks_for(rots)
			var r := PressureEval.evaluate(lv, m)
			if r["win"]:  # одна мокрая сеть — одно решение
				var key := ""
				for i in lv.w * lv.h:
					key += "%d," % (m[i] if r["wet"][i] == 1 else -1)
				wins[key] = true
			var j := 0
			while j < cells.size():
				idx[j] += 1
				if idx[j] < opts[j].size():
					break
				idx[j] = 0
				j += 1
			if j == cells.size():
				break
		check_eq(int(PressureSolver.count_winners(lv)["winners"]), wins.size(), "H=%d: решений столько же" % hh)
	return ok()


func test_london_orders() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	var sp := Tour.span("london", levels.size())
	check_eq(sp, Vector2i(120, 130), "Лондон — заказы 121–130")
	for i in range(sp.x, sp.y):
		var lv = PressureLevel.from_dict(levels[i])
		check(lv.kinds.has(Pieces.CAP), "заказ %d: есть заглушка" % (i + 1))
		check(PressureEval.evaluate(lv, lv.masks_for(lv.solution))["win"], "заказ %d: решение выигрывает" % (i + 1))
		var bare = lv.clone()
		for c in lv.w * lv.h:
			if lv.kinds[c] == Pieces.CAP:
				bare.kinds[c] = Pieces.WALL
		for s in Order.from_rots(lv, Order.decode_rots(levels[i]["winners"])):
			check(not PressureEval.evaluate(bare, bare.masks_for(s["rots"]))["win"], "заказ %d: без заглушек не пройти" % (i + 1))
	check(not levels[sp.x]["order"].has("hard"), "первый заказ — без условия, только новая деталь")
	return ok()


func test_play_through_and_coach() -> bool:
	var c = City.new()
	c.tree = tree
	c.play_city("london", "coach_cap")
	failures.append_array(c.failures)
	return ok()
