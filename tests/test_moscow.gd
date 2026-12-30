extends "res://tests/test_case.gd"

## T-93: Москва — замёрзший насос. Пока на нём лёд, вода идёт, но напора он не добавляет.

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const Order = preload("res://game/logic/order.gd")
const Advice = preload("res://game/logic/advice.gd")
const Tour = preload("res://game/logic/tour.gd")
const City = preload("res://tests/city_case.gd")
const SAVE := "user://test_progress_moscow.json"


## Бак — насос — труба — кран в одну линию: повороты уже верные, мешает только лёд.
func _line():
	var lv = PressureLevel.from_rows(["SIIT"], 3, [1], {Vector2i(3, 0): 3})
	lv.set_rots_from_rows(["0110"])
	lv.pumps.append(1)
	return lv


func test_frozen_pump_gives_nothing() -> bool:
	var lv = _line()
	var warm: int = PressureEval.evaluate(lv, lv.masks())["taps"][0]
	lv.set_ice([1])
	var cold := PressureEval.evaluate(lv, lv.masks())
	check_eq(int(cold["taps"][0]), warm - lv.boost, "насос во льду не добавляет напор")
	check(cold["connected"], "но вода через него идёт")
	check_eq(int(PressureEval.evaluate(lv, lv.masks(), true)["taps"][0]), warm, "thawed: считаем лёд сколотым")
	lv.thaw(1)
	check_eq(int(PressureEval.evaluate(lv, lv.masks())["taps"][0]), warm, "лёд сколот — работает")
	lv.set_ice([2])
	check_eq(int(PressureEval.evaluate(lv, lv.masks())["taps"][0]), warm, "лёд на обычной трубе напор не меняет")
	return ok()


## Повернуть нечего, но лёд с насоса сколоть надо: это одно касание, и подсказка его показывает.
func test_thaw_is_a_move() -> bool:
	var lv = _line()
	lv.set_ice([1])
	var sols: Array = Order.analyze(lv)
	check_eq(sols.size(), 1, "решатель видит решение с оттаявшим насосом")
	check_eq(int(sols[0]["moves"]), 1, "минимум — одно касание: сколоть лёд")
	check_eq(int(Order.hint(lv, {}, sols).get("cell", -1)), 1, "подсказка мастера — на насос")
	var a := Advice.advise(lv, {}, PressureEval.evaluate(lv, lv.masks()))
	check_eq(String(a.get("key", "")), "low_frozen", "совет: сколоть лёд с насоса")
	check(Array(a["cells"]).has(1), "и показать насос")
	return ok()


func test_moscow_orders() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	var sp := Tour.span("moscow", levels.size())
	check_eq(sp, Vector2i(110, 120), "Москва — заказы 111–120")
	for i in range(sp.x, sp.y):
		var lv = PressureLevel.from_dict(levels[i])
		var n := i + 1
		check(not lv.pumps.is_empty(), "заказ %d: есть насос" % n)
		for p in lv.pumps:
			check(lv.is_frozen_pump(p), "заказ %d: насос во льду" % n)
		var sols: Array = Order.from_rots(lv, Order.decode_rots(levels[i]["winners"]))
		var best := 1 << 30
		for s in sols:
			check(PressureEval.evaluate(lv, s["mask"], true)["win"], "заказ %d: решение выигрывает" % n)
			for p in lv.pumps:
				var one = lv.clone()
				one.set_ice([p])
				check(not PressureEval.evaluate(one, s["mask"])["win"], "заказ %d: без оттаявшего насоса не пройти" % n)
			if Order._hard_ok_solution(lv.order, s):
				best = mini(best, int(s["moves"]))
		check_eq(int(lv.order["min_moves"]), best, "заказ %d: минимум касаний" % n)
		check(int(lv.order["bonus"]["n"]) >= best, "заказ %d: премия достижима" % n)
	check(not levels[sp.x]["order"].has("hard"), "первый заказ — без условия, только новая деталь")
	check_eq(PressureLevel.from_dict(levels[sp.x]).ice().size(), 1, "и во льду только насос")
	return ok()


## Отмена и «Заново» возвращают лёд на насос.
func test_undo_and_restart() -> bool:
	var m: Control = load("res://game/ui/main.tscn").instantiate()
	m.save_path = SAVE
	tree.root.add_child(m)
	if m.board == null:
		m._ready()
	m.save_path = SAVE
	m.popup_delay = 0.0
	m.settings["scenes"] = false
	m.menu.close()
	m.index = 110
	m._load_current()
	m.coach.hide_coach()
	var ice0 := Array(m.level.ice()).duplicate()
	var p: int = m.level.pumps[0]
	check(m.tap_cell(p) and not m.level.is_iced(p) and m.moves == 1, "касание скалывает лёд с насоса")
	m.undo()
	check(m.level.is_iced(p) and m.moves == 0, "отмена замораживает обратно")
	m.tap_cell(p)
	m.reset()
	check_eq(m.level.ice(), ice0, "«Заново» возвращает лёд")
	m.queue_free()
	return ok()


func test_play_through_and_coach() -> bool:
	for l in ["ru", "az", "tr", "en"]:
		var u: Dictionary = load("res://game/logic/order_texts.gd").new(l).data["ui"]
		for k in ["coach_frozen_pump", "tour_welcome_moscow"]:
			check(String(u.get(k, "")).length() > 10, "%s: %s" % [l, k])
	var c = City.new()
	c.tree = tree
	c.play_city("moscow", "coach_frozen_pump")
	failures.append_array(c.failures)
	return ok()
