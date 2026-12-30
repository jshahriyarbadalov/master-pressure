## Мастер-помощник, первый уровень подсказки (T-61, 1.0.13): мастер говорит, ЧТО не так
## и ГДЕ, но трубы не крутит. Бесплатно, премию не отнимает (решение владельца 22.12).
##
## Советы — только факты о текущем поле: где протечка, до какого крана вода не дошла,
## чего не хватает. Решение уровня совет не подглядывает: иначе бесплатными нажатиями
## заказ проходился бы сам, а второй уровень (ход за 20 монет) потерял бы смысл.
##
## advise() → {"key": строка ui.advice, "args": подстановки, "cells": клетки для подсветки} или {}.
extends RefCounted

const Pieces = preload("res://game/logic/pieces.gd")
const Dir = preload("res://addons/master_core/grid/dir.gd")
const Grid = preload("res://addons/master_core/grid/grid.gd")
const Order = preload("res://game/logic/order.gd")

const KEYS := ["start", "reach", "deadend", "reach_tap", "ice", "low_leak", "low_cap", "low_frozen", "low_pump", "low_path",
	"no_leaks", "max_tees", "max_pipes", "tap_min"]


static func advise(lv, order: Dictionary, r: Dictionary) -> Dictionary:
	if r.is_empty():
		return {}
	if r["win"]:
		return _condition(lv, order, r)
	var dry := _far_taps(lv, r)
	if not dry.is_empty():
		return _reach(lv, r, dry)
	return _low(lv, r)


## Вода на всех кранах, но условие клиента нарушено.
static func _condition(lv, order: Dictionary, r: Dictionary) -> Dictionary:
	var m := Order.measure(lv, order, r)
	if m.is_empty() or m["ok"]:
		return {}
	var args := {"v": int(m["value"]), "n": int(m["n"])}
	var cells := []
	match String(m["type"]):
		"no_leaks":
			for code in r["leak_list"]:
				if not cells.has(int(code) >> 2):
					cells.append(int(code) >> 2)
		"max_tees":
			for i in lv.w * lv.h:
				if r["wet"][i] == 1 and (lv.kinds[i] == Pieces.TEE or lv.kinds[i] == Pieces.CROSS):
					cells.append(i)
		"max_pipes":
			for code in r["leak_list"]:  # ветка, которая никуда не ведёт, — первый кандидат
				if not cells.has(int(code) >> 2):
					cells.append(int(code) >> 2)
		"tap_min":
			cells.append(int(order["hard"]["tap"]))
	return {"key": String(m["type"]), "args": args, "cells": cells}


## Краны, до которых вода не дошла.
static func _far_taps(lv, r: Dictionary) -> Array:
	var out := []
	for j in lv.taps.size():
		if r["taps"][j] == null:
			out.append(int(lv.taps[j]))
	return out


static func _reach(lv, r: Dictionary, dry: Array) -> Dictionary:
	# ближайшая пара «открытый конец — сухой кран»; концы, упёршиеся в стену, — в последнюю очередь
	var best := {}
	for code in r["leak_list"]:
		var i: int = int(code) >> 2
		var q := Grid.neighbor(lv.w, lv.h, i, int(code) & 3)
		var pipe: bool = q >= 0 and Pieces.is_pipe(lv.kinds[q]) and lv.is_rotatable(q)
		for tap in dry:
			var dist := _dist(lv, q if pipe else i, tap) + (0 if pipe else 1000)
			if best.is_empty() or dist < int(best["dist"]):
				best = {"dist": dist, "i": i, "q": q, "pipe": pipe, "tap": tap}
	if best.is_empty():
		return {"key": "reach_tap", "args": {}, "cells": [dry[0]]}
	var i: int = best["i"]
	var q: int = best["q"]
	if not best["pipe"]:
		return {"key": "deadend", "args": {}, "cells": [i, best["tap"]]}
	if lv.is_iced(q):
		return {"key": "ice", "args": {}, "cells": [q]}
	if lv.kinds[i] == Pieces.SOURCE:
		return {"key": "start", "args": {}, "cells": [q]}
	return {"key": "reach", "args": {}, "cells": [q, best["tap"]]}


## Вода дошла до всех кранов, но напора мало: показываем кран с самой большой нехваткой.
static func _low(lv, r: Dictionary) -> Dictionary:
	var tap := -1
	var have := 0
	var need := 0
	for j in lv.taps.size():
		var t := int(lv.taps[j])
		var gap := int(lv.req[t]) - int(r["taps"][j])
		if gap > 0 and (tap < 0 or gap > need - have):
			tap = t
			have = int(r["taps"][j])
			need = int(lv.req[t])
	if tap < 0:
		return {}
	var args := {"have": maxi(have, 0), "need": need, "l": int(lv.L), "b": int(lv.boost)}
	if int(r["leaks"]) > 0:
		for code in r["leak_list"]:  # T-94: рядом с открытым концом стоит заглушка
			var q := Grid.neighbor(lv.w, lv.h, int(code) >> 2, int(code) & 3)
			if q >= 0 and lv.kinds[q] == Pieces.CAP:
				return {"key": "low_cap", "args": args, "cells": [q, int(code) >> 2]}
		var at := -1
		for code in r["leak_list"]:
			var i: int = int(code) >> 2
			if at < 0 or _dist(lv, i, tap) < _dist(lv, at, tap):
				at = i
		return {"key": "low_leak", "args": args, "cells": [at, tap]}
	for p in lv.pumps:  # T-93: вода идёт через насос, но он во льду
		if r["wet"][p] == 1 and lv.is_frozen_pump(p):
			return {"key": "low_frozen", "args": args, "cells": [int(p), tap]}
	for p in lv.pumps:
		if r["wet"][p] == 0:
			return {"key": "low_pump", "args": args, "cells": [int(p), tap]}
	return {"key": "low_path", "args": args, "cells": [tap]}


static func _dist(lv, a: int, b: int) -> int:
	return absi(a % lv.w - b % lv.w) + absi(a / lv.w - b / lv.w)
