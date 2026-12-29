## Главы 8–10 Баку (T-70) — до 100 заказов к проду, headless, по главе на процесс:
##   godot --headless -s tools/make_chapter.gd -- --chapter 8 --out /tmp/ch8.json
## Пишет 10 уровней главы в --out (массив). Склейка в pack — tools/merge_chapters.py,
## по порядку глав; первые 70 заказов (уже у игроков или в 1.0.9) не трогаются.
## Алгоритм тот же, что в make_chapter7.gd: лёд — только на трубах, которые надо поворачивать.
## 1.0.13: глава 11 — Стамбул (первый город Мирового тура после Баку), насосы вместо льда:
##   godot --headless -s tools/make_chapter.gd -- --chapter 11 --out /tmp/ch11.json
## Склейка: python3 tools/merge_chapters.py --city 11 /tmp/ch11.json (первые 100 не трогаются).
## T-93: глава 12 — Москва: насосы во льду (FROZEN) и лёд на трубах. Каждый замёрзший насос
## нужен: пока он не оттаял, ни одно решение не проходит.
## T-94: глава 13 — Лондон, заглушки (CAPS); после генерации — tools/vary_conditions.gd. T-95: глава 14 — Нью-Йорк, насосы и заглушки вместе.
extends SceneTree

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Gen = preload("res://game/logic/pressure_generator.gd")
const Difficulty = preload("res://game/logic/difficulty.gd")
const Order = preload("res://game/logic/order.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")

## [w, h, кранов, условие ("none" — без условия, "" — любое, лучше с условием), цель оценки, касаний от, льда, босс?]
## 8 «Сабунчу» — без льда, условие клиента в каждом заказе (чистая головоломка).
## 9 «Шихово» — лёд и условия, льда больше, чем в «Баилово».
## 10 «Нефтяные Камни» — финал: максимум льда, финальный босс — заказ 100.
const CHAPTERS := {
	8: [
		[7, 7, 3, "", 24.0, 9, 0],
		[7, 8, 3, "", 26.0, 10, 0],
		[7, 8, 4, "", 27.0, 10, 0],
		[7, 9, 4, "", 28.0, 11, 0],
		[7, 8, 3, "", 23.0, 9, 0],
		[7, 9, 4, "", 29.0, 11, 0],
		[7, 9, 4, "", 30.0, 12, 0],
		[7, 9, 4, "", 31.0, 12, 0],
		[7, 9, 4, "", 32.0, 12, 0],
		[7, 9, 4, "", 34.0, 13, 0, true],
	],
	9: [
		[7, 8, 3, "", 24.0, 10, 2],
		[7, 8, 3, "", 26.0, 10, 3],
		[7, 9, 4, "", 27.0, 11, 3],
		[7, 9, 4, "", 28.0, 11, 3],
		[7, 8, 3, "", 24.0, 10, 3],
		[7, 9, 4, "", 29.0, 11, 4],
		[7, 9, 4, "", 30.0, 12, 4],
		[7, 9, 4, "", 31.0, 12, 4],
		[7, 9, 4, "", 32.0, 12, 5],
		[7, 9, 4, "", 34.0, 13, 5, true],
	],
	10: [
		[7, 9, 4, "", 27.0, 11, 3],
		[7, 9, 4, "", 28.0, 11, 4],
		[7, 9, 4, "", 29.0, 12, 4],
		[7, 9, 4, "", 30.0, 12, 4],
		[7, 9, 4, "", 27.0, 11, 4],
		[7, 9, 4, "", 31.0, 12, 5],
		[7, 9, 4, "", 32.0, 12, 5],
		[7, 9, 4, "", 33.0, 13, 5],
		[7, 9, 4, "", 34.0, 13, 6],
		[7, 9, 4, "", 36.0, 14, 6, true],
	],
	# 11 «Стамбул» — насос: первые заказы маленькие, чтобы понять деталь, дальше рост.
	11: [
		[6, 7, 2, "none", 14.0, 6, 0],
		[6, 7, 2, "", 17.0, 7, 0],
		[6, 8, 3, "", 20.0, 8, 0],
		[7, 8, 3, "", 22.0, 9, 0],
		[7, 8, 3, "", 24.0, 9, 0],
		[7, 9, 3, "", 26.0, 10, 0],
		[7, 9, 4, "", 28.0, 11, 0],
		[7, 9, 4, "", 30.0, 11, 0],
		[7, 9, 4, "", 31.0, 12, 0],
		[7, 9, 4, "", 33.0, 12, 0, true],
	],
	# 12 «Москва» — замёрзший насос: в первом заказе только он, потом добавляется лёд на трубах.
	12: [
		[6, 7, 2, "none", 15.0, 6, 0],
		[6, 8, 3, "", 20.0, 8, 0],
		[7, 8, 3, "", 22.0, 9, 1],
		[7, 8, 3, "", 24.0, 9, 1],
		[7, 9, 3, "", 26.0, 10, 1],
		[7, 9, 4, "", 28.0, 11, 1],
		[7, 9, 4, "", 29.0, 11, 2],
		[7, 9, 4, "", 30.0, 11, 2],
		[7, 9, 4, "", 31.0, 12, 2],
		[7, 9, 4, "", 33.0, 12, 3, true],
	],
	# 13 «Лондон» — заглушка: первый заказ только про неё, потом появляются лишние.
	13: [
		[6, 7, 2, "none", 14.0, 6, 0],
		[6, 8, 2, "", 18.0, 7, 0],
		[7, 8, 3, "", 21.0, 8, 0],
		[7, 8, 3, "", 23.0, 9, 0],
		[7, 9, 3, "", 25.0, 10, 0],
		[7, 9, 4, "", 27.0, 11, 0],
		[7, 9, 4, "", 28.0, 11, 0],
		[7, 9, 4, "", 30.0, 11, 0],
		[7, 9, 4, "", 31.0, 12, 0],
		[7, 9, 4, "", 33.0, 12, 0, true],
	],
	# 14 «Нью-Йорк» — насос и заглушка вместе.
	14: [
		[6, 7, 2, "none", 16.0, 6, 0],
		[6, 8, 3, "", 20.0, 8, 0],
		[7, 8, 3, "", 22.0, 9, 0],
		[7, 8, 3, "", 24.0, 9, 0],
		[7, 9, 3, "", 26.0, 10, 0],
		[7, 9, 4, "", 28.0, 11, 0],
		[7, 9, 4, "", 30.0, 11, 0],
		[7, 9, 4, "", 31.0, 12, 0],
		[7, 9, 4, "", 32.0, 12, 0],
		[7, 9, 4, "", 34.0, 12, 0, true],
	],
}
## Насосов в заказе по главам (1.0.13); у остальных глав — 0.
const PUMPS := {11: [1, 1, 1, 1, 1, 1, 2, 1, 2, 2], 12: [1, 1, 1, 1, 1, 2, 1, 2, 2, 2],
	14: [1, 1, 1, 1, 1, 1, 2, 1, 2, 2]}
## Заглушек в сети и лишних заглушек на поле (T-94).
const CAPS := {13: [1, 1, 1, 1, 1, 2, 1, 2, 2, 2], 14: [1, 1, 1, 1, 1, 1, 1, 2, 1, 2]}
const CAP_FILL := {13: [0, 0, 1, 1, 1, 1, 2, 1, 2, 2], 14: [0, 0, 0, 1, 1, 1, 1, 1, 2, 2]}
## Главы, где все насосы на старте во льду (T-93).
const FROZEN := [12]
var FIRST := 0
var BOSS := 0
var CH := 0
var SCHEMA: Array = []
const TRIES := 24
const ICE_PAY := 0.1  ## +10% оплаты за каждую замёрзшую трубу


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var args := OS.get_cmdline_user_args()
	var out := ""
	var only := []
	for j in args.size():
		if args[j] == "--chapter" and j + 1 < args.size():
			CH = int(args[j + 1])
		if args[j] == "--out" and j + 1 < args.size():
			out = args[j + 1]
		if args[j] == "--slots" and j + 1 < args.size():  # "0,2,4": только эти позиции (считать главу в несколько процессов)
			only = Array(args[j + 1].split(",")).map(func(x): return int(x))
	if not CHAPTERS.has(CH) or out == "":
		push_error("нужно --chapter %s --out файл" % [CHAPTERS.keys()])
		quit(1)
		return
	SCHEMA = CHAPTERS[CH]
	FIRST = (CH - 1) * 10
	BOSS = CH - 1
	var res := []
	for k in SCHEMA.size():
		if not only.is_empty() and not only.has(k):
			continue
		var d := _make(k)
		if d.is_empty():
			push_error("позиция %d: не нашлось уровня" % (FIRST + k + 1))
			quit(1)
			return
		res.append(d)
		print("%3d  %dx%d  кранов %d  %-9s  оценка %5.2f  льда %d  насосов %d  касаний %d  оплата %d" % [FIRST + k + 1, int(d["w"]), int(d["h"]),
			int(d["meta"]["taps"]), String(d["order"].get("hard", {}).get("type", "—")), float(d["meta"]["difficulty"]["score"]),
			Array(d["meta"].get("ice", [])).size(), Array(d.get("pumps", [])).size(), int(d["order"]["min_moves"]), int(d["order"]["pay"])])
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(JsonIo.ints(res), " "))
	f.close()
	print("chapter %d: за %d с" % [CH, (Time.get_ticks_msec() - t0) / 1000])
	quit(0)


func _make(k: int) -> Dictionary:
	var sc: Array = SCHEMA[k]
	var slot := FIRST + k
	var boss: bool = sc.size() > 7 and sc[7]
	var p := {"w": sc[0], "h": sc[1], "taps": sc[2], "order": true, "order_want": sc[3], "moves_floor": sc[5]}
	if PUMPS.has(CH):
		p["pumps"] = int(PUMPS[CH][k])
	if CAPS.has(CH):
		p["caps"] = int(CAPS[CH][k])
		p["cap_fill"] = int(CAP_FILL[CH][k])
		p["decoy_prob"] = 0.2  # лишний открытый конец — работа для заглушки, а не ничья протечка
	if CH >= 12:  # длинный перебор — самая дорогая часть генерации: такие поля бросаем раньше
		p["solver_nodes"] = 40000
	if boss:
		p["decoy_prob"] = 0.35
	var best := {}
	var best_d := INF
	for t in TRIES:
		var d := _try(p, 7000 + slot * 100 + t, int(sc[6]), boss)
		if CH >= 12:
			print("  позиция %d, попытка %d: %s, %d с" % [slot + 1, t, "нет" if d.is_empty() else str(d["meta"]["difficulty"]["score"]), Time.get_ticks_msec() / 1000])
		if d.is_empty():
			continue
		var dist := absf(float(d["meta"]["difficulty"]["score"]) - float(sc[4]))
		if sc[3] == "" and not d["order"].has("hard"):
			dist += 6.0 if CH == 8 else (4.0 if CH >= 12 else 1.5)  # в «Сабунчу» условие клиента в каждом заказе, в новых городах — почти в каждом
		if dist < best_d:
			best_d = dist
			best = d
		if dist <= maxf(0.3, float(sc[4]) * (0.06 if CH < 12 else 0.1)):
			break
	if best.is_empty():
		return {}
	best["meta"]["campaign_slot"] = slot + 1
	if boss:
		best["order"]["boss"] = BOSS
		best["order"]["pay"] = int(best["order"]["pay"]) * 2  # босс: двойная оплата
	else:
		best["order"]["more"] = (CH - 7) * 9 + k  # клиент из clients_more: по 9 на главу, с 7-й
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
	if ice_n > 0 and cand.size() < ice_n + 2:
		return {}  # льда меньше, чем поворотов: часть труб должна остаться без него
	var frozen: bool = FROZEN.has(CH)
	if frozen and not _pumps_needed(lv, sols):
		return {}
	if ice_n == 0 and not frozen:  # глава без льда: как обычный заказ кампании
		lv.order["pay"] = Order.pay_for(lv)
		if boss:
			lv.order["valve"] = valve
		var d0: Dictionary = lv.to_dict()
		d0["winners"] = Order.encode_rots(sols)
		return d0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ 0x1CE
	var ice := Array(lv.pumps) if frozen else []
	cand = cand.filter(func(c): return not ice.has(c))
	var total := ice.size() + ice_n
	while ice.size() < total:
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
	lv.order["pay"] = int(round(Order.pay_for(lv) * (1.0 + ICE_PAY * ice.size()) / 10.0)) * 10
	if boss:
		lv.order["valve"] = valve
	var d: Dictionary = lv.to_dict()
	d["winners"] = Order.encode_rots(sols)  # для подсказки мастера без решателя на телефоне
	return d


## Замёрзший насос не украшение: заморозить любой один — и ни одно решение не проходит.
func _pumps_needed(lv, sols: Array) -> bool:
	for p in lv.pumps:
		var one = lv.clone()
		one.set_ice([p])
		for s in sols:
			if PressureEval.evaluate(one, s["mask"])["win"]:
				return false
	return true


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
