## Новогоднее событие (T-52): 7 зимних заказов с замёрзшими трубами.
## Заказы — вне кампании, как заказ дня: ключ результата "winter:N" в main.daily.
## Все 7 выполнены — награда «Морозная» вода в Мастерской (не продаётся).
extends RefCounted

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Gen = preload("res://game/logic/pressure_generator.gd")
const Difficulty = preload("res://game/logic/difficulty.gd")
const Order = preload("res://game/logic/order.gd")

const FROM := "2026-12-10"  ## событие идёт с этой даты…
const TO := "2027-01-14"    ## …по эту (старый Новый год), включительно
const PACK := "res://levels/winter.json"
const PRIZE := "frost"      ## вода-награда (Shop: цена -1)
const PAY_MUL := 1.5        ## праздничная оплата

## Заказ k: [w, h, кранов, замёрзших труб]. Сложность растёт к 7-му.
const PLAN := [[5, 5, 2, 2], [5, 5, 2, 2], [6, 6, 2, 3], [6, 6, 2, 3], [6, 7, 3, 4], [7, 7, 3, 4], [7, 8, 3, 5]]
const COUNT := 7


## Для тестов и скриншотов: 1 — событие идёт, -1 — нет, 0 — по дате.
static var force := 0


## Идёт ли событие в этот день (ключ даты "YYYY-MM-DD").
static func active(day: String) -> bool:
	if force != 0:
		return force > 0
	return day >= FROM and day <= TO


static func key(k: int) -> String:
	return "winter:%d" % (k + 1)


static func index_of(k: String) -> int:
	return int(k.substr(7)) - 1 if k.begins_with("winter:") else -1


static func done_count(results: Dictionary) -> int:
	var n := 0
	for k in COUNT:
		if results.has(key(k)):
			n += 1
	return n


## Уровень k из готового пака, иначе генерация (так же, как заказ дня).
static func level(k: int, pack: Dictionary = {}) -> Dictionary:
	if pack.is_empty() and FileAccess.file_exists(PACK):
		pack = JsonIo.read(PACK)
	var list: Array = pack.get("levels", [])
	if k < list.size():
		return JsonIo.ints(list[k])
	return generate(k)


## Сгенерировать заказ k: обычный уровень с условием клиента + лёд на трубах,
## которые в лучшем решении надо поворачивать (иначе лёд ничего не значит).
static func generate(k: int) -> Dictionary:
	var p: Array = PLAN[k]
	for attempt in 40:
		var lv = Gen.new({"w": p[0], "h": p[1], "taps": p[2], "order": true}).generate(20261231 + k * 97 + attempt)
		if lv == null:
			continue
		Difficulty.annotate(lv)
		var sols: Array = Order.analyze(lv)
		var best = null
		for s in sols:
			if Order._hard_ok_solution(lv.order, s) and (best == null or int(s["moves"]) < int(best["moves"])):
				best = s
		if best == null:
			continue
		var plan: PackedByteArray = best["plan"]
		var cand := []
		for i in lv.w * lv.h:
			if lv.is_rotatable(i) and plan[i] != lv.rots[i]:
				cand.append(i)
		if cand.size() < int(p[3]):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = 7700 + k * 13 + attempt
		var ice := []
		while ice.size() < int(p[3]):
			var c: int = cand[rng.randi_range(0, cand.size() - 1)]
			if not ice.has(c):
				ice.append(c)
		ice.sort()
		lv.set_ice(ice)
		# минимум и премия заново — уже с учётом льда
		var slack := int(lv.order["bonus"]["n"]) - int(lv.order["min_moves"])
		sols = Order.analyze(lv)
		var m := 1 << 30
		for s in sols:
			if Order._hard_ok_solution(lv.order, s):
				m = mini(m, int(s["moves"]))
		lv.order["min_moves"] = m
		lv.order["bonus"]["n"] = m + slack
		lv.order["pay"] = int(round(Order.pay_for(lv) * PAY_MUL / 10.0)) * 10
		lv.order["winter"] = k
		var d: Dictionary = lv.to_dict()
		d["winners"] = Order.encode_rots(sols)
		d["meta"]["winter"] = k + 1
		return d
	return {}
