extends "res://tests/test_case.gd"

const OrderTexts = preload("res://game/logic/order_texts.gd")

const MAX_LINE := 60  ## длинная реплика не влезет в верхнюю треть экрана


func test_texts_complete() -> bool:
	for l in OrderTexts.LANGS:
		_check_lang(l)
	return ok()


func _check_lang(l: String) -> void:
	var t = OrderTexts.new(l)
	check_eq(t.lang, l, "язык %s загружен" % l)
	var ids := {}
	for c in t.data["clients"]:
		for k in ["id", "name", "place", "complaint", "thanks"]:
			check(c.has(k) and String(c[k]).strip_edges() != "", "клиент %s: поле %s" % [str(c.get("id")), k])
		check(not ids.has(c["id"]), "повтор id %s" % c["id"])
		ids[c["id"]] = true
		check(String(c["complaint"]).length() <= MAX_LINE, "%s: жалоба длинная: %s" % [l, c["id"]])
		check(String(c["thanks"]).length() <= MAX_LINE, "%s: благодарность длинная: %s" % [l, c["id"]])
	check(ids.size() >= 30, "клиентов не меньше 30")
	for s in t.data["hard"]["max_tees"]:
		check(String(s).contains("{n}"), "в условии про развилки есть {n}: " + s)
	for s in t.data["bonus"]:
		check(String(s).contains("{n}"), "в бонусе есть {n}: " + s)


## Во всех языках те же клиенты (id, помещение), те же ключи интерфейса
## и те же подстановки {n}, {v}, {pay}… — иначе на другом языке пустые места.
func test_languages_match() -> bool:
	var ru = OrderTexts.new("ru")
	for l in ["az", "en"]:
		var t = OrderTexts.new(l)
		check_eq(t.data["clients"].size(), ru.data["clients"].size(), "%s: число клиентов" % l)
		for i in ru.data["clients"].size():
			var a: Dictionary = ru.data["clients"][i]
			var b: Dictionary = t.data["clients"][i]
			check(a["id"] == b["id"] and a["theme"] == b["theme"], "%s: клиент %d совпадает" % [l, i])
		for k in ru.data["hard"]:
			check_eq(t.data["hard"][k].size(), ru.data["hard"][k].size(), "%s: вариантов условия %s" % [l, k])
		check_eq(t.data["bonus"].size(), ru.data["bonus"].size(), "%s: вариантов бонуса" % l)
		_same_keys(ru.data["ui"], t.data["ui"], l + ".ui")
	check_eq(OrderTexts.detect("az_AZ"), "az", "телефон на азербайджанском")
	check_eq(OrderTexts.detect("ru_RU"), "ru", "телефон на русском")
	check_eq(OrderTexts.detect("tr_TR"), "en", "незнакомый язык — английский")
	check_eq(OrderTexts.next_lang("en"), "ru", "переключение по кругу")
	return ok()


func _same_keys(a, b, path: String) -> void:
	if a is Dictionary:
		check(b is Dictionary, path + ": не словарь")
		for k in a:
			check(b.has(k), "%s.%s: нет ключа" % [path, k])
			if b.has(k):
				_same_keys(a[k], b[k], "%s.%s" % [path, k])
	elif a is Array:
		check(b is Array and b.size() == a.size(), path + ": другой размер списка")
	else:
		var re := RegEx.create_from_string("\\{[a-zA-Z]+\\}")
		var pa := []
		var pb := []
		for m in re.search_all(String(a)):
			pa.append(m.get_string())
		for m in re.search_all(String(b)):
			pb.append(m.get_string())
		pa.sort()
		pb.sort()
		check_eq(pb, pa, "%s: подстановки" % path)


func test_texts_for_order() -> bool:
	var t = OrderTexts.new("ru")
	var order := {"client_id": 1234, "hard": {"type": "max_tees", "n": 2}, "bonus": {"type": "max_moves", "n": 11}, "pay": 50}
	check(t.hard_text(order).contains("2"), "условие подставило n")
	check(t.bonus_text(order).contains("11"), "бонус подставил n")
	check_eq(t.client(order)["id"], t.client(order.duplicate())["id"], "клиент детерминирован")
	check_eq(t.hard_text({"client_id": 1}), "", "без условия — пусто")
	check(t.ui("pay", {"pay": 50}).contains("50"), "строка интерфейса")
	return ok()
