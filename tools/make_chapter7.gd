## Глава 7 «Баилово» (T-68): 10 заказов со льдом из новогоднего события, headless:
##   godot --headless -s tools/make_chapter7.gd
## Дописывает позиции 61–70 в levels/packs/proto.json. Первые 60 заказов не трогает
## (они уже у игроков в проде). Всё детерминировано: тот же код — те же заказы.
## Лёд — только на трубах, которые в лучшем решении надо поворачивать (иначе он ничего не значит).
extends SceneTree

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Gen = preload("res://game/logic/pressure_generator.gd")
const Difficulty = preload("res://game/logic/difficulty.gd")
const Order = preload("res://game/logic/order.gd")

const PACK := "res://levels/packs/proto.json"
const FIRST := 60  ## индекс первого заказа главы (позиция 61)
const BOSS := 6    ## седьмой босс

## [w, h, кранов, условие ("none" — без условия, "" — любое), цель оценки, касаний от, льда, босс?]
## Начало мягче конца 6-й главы: новый элемент. Передышка — 65.
const SCHEMA := [
	[6, 6, 2, "none", 15.0, 6, 1],
	[6, 7, 3, "", 19.0, 7, 2],
	[6, 7, 3, "", 21.0, 8, 2],
	[7, 7, 3, "", 23.0, 8, 2],
	[7, 8, 3, "none", 20.0, 8, 3],
	[7, 8, 3, "", 25.0, 9, 3],
	[7, 9, 4, "", 27.0, 10, 3],
	[7, 9, 4, "", 28.5, 10, 3],
	[7, 9, 4, "", 30.0, 11, 4],
	[7, 9, 4, "", 33.0, 12, 4, true],
]
const TRIES := 24
const ICE_PAY := 0.1  ## +10% оплаты за каждую замёрзшую трубу


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var pack: Dictionary = JsonIo.read(PACK)
	var levels: Array = pack["levels"]
	if levels.size() < FIRST:
		push_error("в паке %d заказов, нужно минимум %d" % [levels.size(), FIRST])
		quit(1)
		return
	levels.resize(FIRST)  # перегенерация главы 7 — заменить, а не дописать второй раз
	for k in SCHEMA.size():
		var d := _make(k)
		if d.is_empty():
			push_error("позиция %d: не нашлось уровня" % (FIRST + k + 1))
			quit(1)
			return
		levels.append(d)
		print("%2d  %dx%d  кранов %d  %-9s  оценка %5.2f  льда %d  касаний %d  оплата %d" % [FIRST + k + 1, int(d["w"]), int(d["h"]),
			int(d["meta"]["taps"]), String(d["order"].get("hard", {}).get("type", "—")), float(d["meta"]["difficulty"]["score"]),
			d["meta"]["ice"].size(), int(d["order"]["min_moves"]), int(d["order"]["pay"])])
	pack["levels"] = levels
	JsonIo.write(PACK, JsonIo.ints(pack), " ")
	print("chapter7: %d заказов в паке, за %d с" % [levels.size(), (Time.get_ticks_msec() - t0) / 1000])
	quit(0)


func _make(k: int) -> Dictionary:
	var sc: Array = SCHEMA[k]
	var slot := FIRST + k
	var boss: bool = sc.size() > 7 and sc[7]
	var p := {"w": sc[0], "h": sc[1], "taps": sc[2], "order": true, "order_want": sc[3], "moves_floor": sc[5]}
	if boss:
		p["decoy_prob"] = 0.35
	var best := {}
	var best_d := INF
	for t in TRIES:
		var d := _try(p, 7000 + slot * 100 + t, int(sc[6]), boss)
		if d.is_empty():
			continue
		var dist := absf(float(d["meta"]["difficulty"]["score"]) - float(sc[4]))
		if sc[3] == "" and not d["order"].has("hard"):
			dist += 1.5  # с условием клиента интереснее
		if dist < best_d:
			best_d = dist
			best = d
		if dist <= maxf(0.3, float(sc[4]) * 0.06):
			break
	if best.is_empty():
		return {}
	best["meta"]["campaign_slot"] = slot + 1
	if boss:
		best["order"]["boss"] = BOSS
		best["order"]["pay"] = int(best["order"]["pay"]) * 2  # босс: двойная оплата
	else:
		best["order"]["more"] = k  # клиент из clients_more (свои 9 клиентов главы)
	return best


## Один уровень с seed: генерация, лёд на поворачиваемых трубах решения, минимум и оплата заново.
func _try(p: Dictionary, seed: int, ice_n: int, boss: bool) -> Dictionary:
	var lv = Gen.new(p).generate(seed)
	if lv == null:
		return {}
	if int(lv.order.get("min_moves", 0)) < int(p["moves_floor"]):
		return {}
	Difficulty.annotate(lv)
	var valve := -1
	if boss:
		valve = _empty_cell(lv)
		if valve < 0:
			return {}  # боссу нужна пустая клетка для «золотого вентиля»
	var sols: Array = Order.analyze(lv)
	var best = null
	for s in sols:
		if Order._hard_ok_solution(lv.order, s) and (best == null or int(s["moves"]) < int(best["moves"])):
			best = s
	if best == null:
		return {}
	var plan: PackedByteArray = best["plan"]
	var cand := []
	for i in lv.w * lv.h:
		if lv.is_rotatable(i) and plan[i] != lv.rots[i]:
			cand.append(i)
	if cand.size() < ice_n + 2:
		return {}  # льда меньше, чем поворотов: часть труб должна остаться без него
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ 0x1CE
	var ice := []
	while ice.size() < ice_n:
		var c: int = cand[rng.randi_range(0, cand.size() - 1)]
		if not ice.has(c):
			ice.append(c)
	ice.sort()
	lv.set_ice(ice)
	var slack := int(lv.order["bonus"]["n"]) - int(lv.order["min_moves"])
	sols = Order.analyze(lv)  # с учётом льда
	var m := 1 << 30
	for s in sols:
		if Order._hard_ok_solution(lv.order, s):
			m = mini(m, int(s["moves"]))
	lv.order["min_moves"] = m
	lv.order["bonus"]["n"] = m + slack
	lv.order["pay"] = int(round(Order.pay_for(lv) * (1.0 + ICE_PAY * ice_n) / 10.0)) * 10
	if boss:
		lv.order["valve"] = valve
	var d: Dictionary = lv.to_dict()
	d["winners"] = Order.encode_rots(sols)  # для подсказки мастера без решателя на телефоне
	return d


## Пустая клетка дальше от центра — туда прячется «золотой вентиль» босса; -1 — нет.
func _empty_cell(lv) -> int:
	var best := -1
	var best_d := -1.0
	for i in lv.w * lv.h:
		if lv.kinds[i] == 0:
			var d := absf(i % lv.w - (lv.w - 1) / 2.0) + absf(i / lv.w - (lv.h - 1) / 2.0)
			if d > best_d:
				best_d = d
				best = i
	return best
