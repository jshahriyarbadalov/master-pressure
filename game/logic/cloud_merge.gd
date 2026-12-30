## Слияние сохранения телефона с облачным (T-55, 1.0.15). Прогресс никогда не теряется:
## берётся лучшее из двух. Настройки (звук, язык, рука) остаются от телефона.
extends RefCounted

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Week = preload("res://game/logic/week.gd")
const Race = preload("res://game/logic/race.gd")


static func valid(c: Variant) -> bool:
	return c is Dictionary and c.get("done") is Dictionary


## Своё же, более старое облако не нужно: иначе потраченные монеты вернулись бы,
## а сброшенный прогресс — ожил. uid — метка установки, rev растёт с каждым сохранением.
static func needed(local: Dictionary, cloud: Dictionary) -> bool:
	return String(cloud.get("uid", "")) != String(local.get("uid", "")) or int(cloud.get("rev", 0)) > int(local.get("rev", 0))


static func merge(local_in: Dictionary, cloud_in: Dictionary) -> Dictionary:
	var a: Dictionary = JsonIo.ints(local_in)
	var b: Dictionary = JsonIo.ints(cloud_in)
	var out := a.duplicate(true)
	for k in ["done", "daily"]:
		var m: Dictionary = out.get(k, {})
		var other: Dictionary = b.get(k, {})
		for x in other:
			if not m.has(x):
				m[x] = other[x]
			elif k == "done":
				m[x] = maxi(int(m[x]), int(other[x]))
		out[k] = m
	for k in ["money", "perfect", "rev"]:
		out[k] = maxi(int(a.get(k, 0)), int(b.get(k, 0)))
	if a.has("parts") or b.has("parts"):  # инструменты (T-98): как монеты — где больше
		out["parts"] = maxi(int(a.get("parts", 0)), int(b.get("parts", 0)))
		var ta: Dictionary = a.get("tools", {})
		var tb: Dictionary = b.get("tools", {})
		out["tools"] = {}
		for k in ["pump", "torch"]:
			out["tools"][k] = maxi(int(ta.get(k, 0)), int(tb.get(k, 0)))
	if a.has("week") or b.has("week"):
		out["week"] = Week.merge(a.get("week", {}), b.get("week", {}))
	if a.has("race") or b.has("race"):
		out["race"] = Race.merge(a.get("race", {}), b.get("race", {}))
	out["gold"] = bool(a.get("gold", false)) or bool(b.get("gold", false))
	for k in ["owned", "seen_coach", "valves", "chapters_done", "scenes_seen", "tickets", "districts", "won_cities"]:
		var l: Array = Array(a.get(k, [])).duplicate()
		for x in b.get(k, []):
			if not l.has(x):
				l.append(x)
		out[k] = l
	if Dictionary(a.get("done", {})).is_empty():  # новый телефон: и город, и вид труб — как были
		for k in ["index", "city", "home", "look"]:
			if b.has(k):
				out[k] = b[k]
	return out
