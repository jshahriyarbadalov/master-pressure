extends "res://tests/test_case.gd"

## 1.0.13: насос — вода после него получает +boost напора (Стамбул).

const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const PressureSolver = preload("res://game/logic/pressure_solver.gd")


## S─I─I─I─T: 3 прямые, напор H=4, кран получает 4 − 3 = 1.
func _line(H: int, req: int):
	var lv = PressureLevel.from_rows(["SIIIT"], H, [1], {Vector2i(4, 0): req})
	lv.set_rots_from_rows(["01110"])  # прямые лёжа
	return lv


func test_pump_adds_boost() -> bool:
	var lv = _line(4, 1)
	var r0 := PressureEval.evaluate(lv, lv.masks())
	check_eq(r0["taps"][0], 1, "без насоса 4 − 3")
	lv.pumps.append(2)
	var r1 := PressureEval.evaluate(lv, lv.masks())
	check_eq(r1["taps"][0], 1 + lv.boost, "через насос +boost")
	check(r1["cell_p"][3] > r0["cell_p"][3], "после насоса в трубе напор выше")
	check_eq(r1["cell_p"][1], r0["cell_p"][1], "до насоса напор тот же")
	return ok()


func test_pump_only_when_water_passes() -> bool:
	# насос на сухой ветке не помогает: S─I─T, насос ниже, не подключён
	var lv = PressureLevel.from_rows(["SIT", ".I."], 4, [1], {Vector2i(2, 0): 1})
	lv.set_rots_from_rows(["010", "000"])
	lv.pumps.append(4)
	var r := PressureEval.evaluate(lv, lv.masks())
	check_eq(r["taps"][0], 3, "насос в стороне — напор как без него")
	return ok()


func test_pump_requirement_needs_pump() -> bool:
	# кран требует больше, чем даёт источник: без насоса не решить
	var lv = _line(4, 3)
	check(not PressureEval.evaluate(lv, lv.masks())["win"], "без насоса не хватает")
	lv.pumps.append(2)
	check(PressureEval.evaluate(lv, lv.masks())["win"], "с насосом хватает")
	# решатель не отсекает ветку с насосом по границе напора
	lv.set_rots_from_rows(["00000"])
	var sol := PressureSolver.count_winners(lv, 10000, 10)
	check(int(sol["winners"]) >= 1, "решатель находит решение через насос")
	return ok()


func test_pump_json_roundtrip() -> bool:
	var lv = _line(4, 3)
	lv.pumps.append(2)
	var d: Dictionary = lv.to_dict()
	check(d.has("pumps") and d.has("boost"), "насос пишется в JSON")
	var back = PressureLevel.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(back.is_pump(2) and back.boost == lv.boost, "насос читается из JSON")
	check(not PressureLevel.from_dict(_line(4, 1).to_dict()).is_pump(2), "без насосов — пусто")
	check(lv.clone().is_pump(2), "clone копирует насос")
	return ok()
