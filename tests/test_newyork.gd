extends "res://tests/test_case.gd"

## T-95: Нью-Йорк — насос и заглушка в каждом заказе, и нужны оба.

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const Pieces = preload("res://game/logic/pieces.gd")
const Order = preload("res://game/logic/order.gd")
const Tour = preload("res://game/logic/tour.gd")
const City = preload("res://tests/city_case.gd")


func test_newyork_orders() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	var sp := Tour.span("newyork", levels.size())
	check_eq(sp, Vector2i(130, 140), "Нью-Йорк — заказы 131–140")
	for i in range(sp.x, sp.y):
		var lv = PressureLevel.from_dict(levels[i])
		var n := i + 1
		check(not lv.pumps.is_empty() and lv.kinds.has(Pieces.CAP), "заказ %d: есть и насос, и заглушка" % n)
		check(PressureEval.evaluate(lv, lv.masks_for(lv.solution))["win"], "заказ %d: решение выигрывает" % n)
		var dry = lv.clone()
		dry.pumps = PackedInt32Array()
		check(not PressureEval.evaluate(dry, dry.masks_for(lv.solution))["win"], "заказ %d: без насоса решение не проходит" % n)
		var bare = lv.clone()
		for c in lv.w * lv.h:
			if lv.kinds[c] == Pieces.CAP:
				bare.kinds[c] = Pieces.WALL
		for s in Order.from_rots(lv, Order.decode_rots(levels[i]["winners"])):
			check(not PressureEval.evaluate(bare, bare.masks_for(s["rots"]))["win"], "заказ %d: без заглушек не пройти" % n)
	return ok()


func test_play_through() -> bool:
	var c = City.new()
	c.tree = tree
	c.play_city("newyork", "coach_pump")
	failures.append_array(c.failures)
	return ok()
