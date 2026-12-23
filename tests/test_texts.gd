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
	for c in t.data["clients_more"]:
		for k in ["id", "name", "place", "complaint", "thanks", "theme"]:
			check(c.has(k) and String(c[k]).strip_edges() != "", "%s: клиент главы %s: поле %s" % [l, str(c.get("id")), k])
		check(String(c["complaint"]).length() <= MAX_LINE and String(c["thanks"]).length() <= MAX_LINE, "%s: клиент главы %s: длинная реплика" % [l, c["id"]])
	for s in t.data["hard"]["max_tees"]:
		check(String(s).contains("{n}"), "в условии про развилки есть {n}: " + s)
	for s in t.data["bonus"]:
		check(String(s).contains("{n}"), "в бонусе есть {n}: " + s)


## Во всех языках те же клиенты (id, помещение), те же ключи интерфейса
## и те же подстановки {n}, {v}, {pay}… — иначе на другом языке пустые места.
func test_languages_match() -> bool:
	var ru = OrderTexts.new("ru")
	for l in ["az", "tr", "en"]:
		var t = OrderTexts.new(l)
		check_eq(t.data["clients"].size(), ru.data["clients"].size(), "%s: число клиентов" % l)
		for i in ru.data["clients"].size():
			var a: Dictionary = ru.data["clients"][i]
			var b: Dictionary = t.data["clients"][i]
			check(a["id"] == b["id"] and a["theme"] == b["theme"], "%s: клиент %d совпадает" % [l, i])
		for k in ru.data["hard"]:
			check_eq(t.data["hard"][k].size(), ru.data["hard"][k].size(), "%s: вариантов условия %s" % [l, k])
		check_eq(t.data["bonus"].size(), ru.data["bonus"].size(), "%s: вариантов бонуса" % l)
		# T-68: клиенты новых глав и боссы — те же на всех языках
		check_eq(t.data["clients_more"].size(), ru.data["clients_more"].size(), "%s: клиентов новых глав" % l)
		for i in ru.data["clients_more"].size():
			check_eq(t.data["clients_more"][i]["theme"], ru.data["clients_more"][i]["theme"], "%s: помещение клиента главы %d" % [l, i])
		check_eq(t.data["bosses"].size(), ru.data["bosses"].size(), "%s: боссов" % l)
		check_eq(t.ui_list("chapters").size(), t.data["bosses"].size(), "%s: глав столько же, сколько боссов" % l)
		_same_keys(ru.data["ui"], t.data["ui"], l + ".ui")
	check_eq(OrderTexts.detect("az_AZ"), "az", "телефон на азербайджанском")
	check_eq(OrderTexts.detect("ru_RU"), "ru", "телефон на русском")
	check_eq(OrderTexts.detect("tr_TR"), "tr", "телефон на турецком (1.0.12)")
	check_eq(OrderTexts.detect("de_DE"), "en", "незнакомый язык — английский")
	check_eq(OrderTexts.next_lang("az"), "tr", "турецкий после азербайджанского")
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


## 1.0.7: валюта — золотые монеты. Знака «₼» нет ни в одном языке, деньги в
## текстах — «{coin}», а ui() превращает его в знак монеты из шрифта.
func test_gold_coins_no_currency_sign() -> bool:
	var keys := ["pay", "done", "done_bonus", "wallet", "helper_move", "not_enough", "valve_found", "chapter_done"]
	for l in OrderTexts.LANGS:
		var raw := FileAccess.get_file_as_string("res://data/texts/clients_%s.json" % l)
		check(not raw.contains("₼"), "%s: нет знака ₼" % l)
		var t = OrderTexts.new(l)
		for k in keys:
			check(String(t.data["ui"][k]).contains(OrderTexts.COIN_TOKEN), "%s.%s: монета {coin}" % [l, k])
			var s: String = t.ui(k, {"pay": 50, "money": 7, "cost": 20, "n": 5, "k": 1, "name": "X"})
			check(s.contains(OrderTexts.COIN) and not s.contains("{coin}"), "%s.%s: знак монеты подставлен" % [l, k])
		check(t.ui("helper_move", {"cost": 20}).contains("20 " + OrderTexts.COIN), "%s: «20 монета» не разрываются" % l)
	check_eq(OrderTexts.money(80), "80 " + OrderTexts.COIN, "число с монетой")
	check_eq(OrderTexts.money(5, "+"), "+5 " + OrderTexts.COIN, "+число с монетой")
	return ok()
