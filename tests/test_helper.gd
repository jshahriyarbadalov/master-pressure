extends "res://tests/test_case.gd"

## 1.0.13 (T-61): мастер-помощник — совет бесплатно, ход за монеты; лица всех персонажей.

const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const Order = preload("res://game/logic/order.gd")
const Advice = preload("res://game/logic/advice.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Face = preload("res://game/ui/face.gd")


func _make() -> Control:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	load("res://game/logic/winter.gd").force = -1
	scene.size = Vector2(720, 1280)
	scene.save_path = "user://test_progress_helper.json"
	scene.done = {}
	scene.money = 100
	scene.set_lang("ru")
	scene.load_pack(scene.levels, 0)
	scene.menu.close()
	scene._layout()
	return scene


## На каждом заказе, от старта и после касаний: пока заказ не выполнен, совет есть
## и он говорит правду о поле.
func test_advice_is_always_true() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2212
	var seen := {}
	for k in levels.size():
		var lv = PressureLevel.from_dict(levels[k])
		for step in 12:
			var r := PressureEval.evaluate(lv, lv.masks())
			var st := Order.check(lv, lv.order, r, 0)
			var a := Advice.advise(lv, lv.order, r)
			var at := "заказ %d, шаг %d" % [k + 1, step]
			if st["done"]:
				check(a.is_empty(), at + ": выполнен — советовать нечего")
			elif a.is_empty():
				check(false, at + ": совета нет")
			else:
				seen[a["key"]] = true
				_check_fact(lv, r, a, at)
			# сначала случайные касания, потом всё ближе к решению — чтобы встретить все советы
			for n in 3:
				var i := rng.randi_range(0, lv.w * lv.h - 1)
				if lv.is_rotatable(i):
					lv.rotate_cell(i)
			if step >= 5:
				for i in lv.w * lv.h:
					if lv.is_rotatable(i) and rng.randf() < 0.25 + 0.12 * (step - 5):
						lv.rots[i] = lv.solution[i]
	for key in ["start", "reach", "deadend", "ice", "low_leak"]:
		check(seen.has(key), "совет «%s» встретился на настоящих заказах" % key)
	return ok()


func _check_fact(lv, r: Dictionary, a: Dictionary, at: String) -> void:
	check(Advice.KEYS.has(a["key"]), "%s: известный совет %s" % [at, a["key"]])
	for c in a["cells"]:
		check(int(c) >= 0 and int(c) < lv.w * lv.h, "%s: клетка на поле" % at)
	match String(a["key"]):
		"reach", "deadend":
			var j: int = Array(lv.taps).find(int(a["cells"][1]))
			check(j >= 0 and r["taps"][j] == null, "%s: до показанного крана вода правда не дошла" % at)
			check(lv.is_rotatable(int(a["cells"][0])) or a["key"] == "deadend", "%s: показанную трубу можно повернуть" % at)
		"start":
			check(lv.is_rotatable(int(a["cells"][0])), "%s: трубу у бака можно повернуть" % at)
		"ice":
			check(lv.is_iced(int(a["cells"][0])), "%s: труба правда во льду" % at)
		"low_leak":
			check(int(r["leaks"]) > 0 and int(a["args"]["have"]) < int(a["args"]["need"]), "%s: протечка есть, напора мало" % at)
		"low_pump":
			check(r["wet"][int(a["cells"][0])] == 0, "%s: насос правда сухой" % at)
		"low_path":
			check_eq(int(r["leaks"]), 0, "%s: протечек нет — дело в длине пути" % at)


## Вода на всех кранах, но условие клиента нарушено — совет именно про это условие.
func test_advice_for_conditions() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	var seen := {}
	for k in levels.size():
		if not levels[k]["order"].has("hard") or seen.has(levels[k]["order"]["hard"]["type"]):
			continue
		var lv = PressureLevel.from_dict(levels[k])
		for rots in Order.decode_rots(levels[k].get("winners", [])):
			var r := PressureEval.evaluate(lv, lv.masks_for(rots))
			var m := Order.measure(lv, lv.order, r)
			if r["win"] and not m["ok"]:
				var a := Advice.advise(lv, lv.order, r)
				check_eq(String(a.get("key", "")), String(m["type"]), "заказ %d: совет про условие клиента" % (k + 1))
				seen[m["type"]] = true
				break
	check(seen.size() >= 3, "условия проверены на настоящих заказах: %s" % [seen.keys()])
	return ok()


func test_advice_texts() -> bool:
	for l in OrderTexts.LANGS:
		var t = OrderTexts.new(l)
		for key in Advice.KEYS:
			check(t.data["ui"]["advice"].has(key), "%s: есть совет %s" % [l, key])
			var s: String = t.advice({"key": key, "args": {"have": 4, "need": 7, "l": 2, "b": 3, "v": 5, "n": 4}})
			check(not s.contains("{") and s.length() <= 120, "%s.%s: подстановки на месте, не длиннее 120: %s" % [l, key, s])
	return ok()


## Первый уровень: трубы, деньги, ходы и премия не меняются.
func test_ask_master_is_free() -> bool:
	var m := _make()
	m.money = 0
	m._refresh()
	var rots: PackedByteArray = m.level.rots.duplicate()
	m._next_or_hint()
	check(m.helper.visible and m.helper.text_l.text != "", "мастер что-то сказал: " + m.helper.text_l.text)
	check(m.board.marks.size() > 0, "место подсвечено")
	check(m.level.rots == rots and m.moves == 0 and m.money == 0 and not m.hint_used, "трубы, ходы, деньги и премия на месте")
	check(m.helper.btn_move.disabled, "на ход денег нет — кнопка неактивна")
	check(m.helper.position.y + m.helper.size.y <= m.board.position.y + 1.0, "панель не закрывает поле")
	m._next_or_hint()
	check(not m.helper.visible and m.board.marks.is_empty(), "второе нажатие закрывает панель")
	m.queue_free()
	return ok()


## Второй уровень — ход за 20 монет, премия пропадает; любое касание поля закрывает совет.
func test_master_move_and_close() -> bool:
	var m := _make()
	m.ask_master()
	check(not m.helper.btn_move.disabled, "денег хватает — ход доступен")
	m.helper.btn_move.pressed.emit()
	check_eq(m.money, 80, "ход стоит 20 монет")
	check(m.hint_used and m.moves > 0, "мастер повернул трубу, премии не будет")
	check(not m.helper.visible, "после хода панель закрылась")
	m.ask_master()
	for i in m.level.w * m.level.h:
		if m.level.is_rotatable(i):
			check(m.tap_cell(i), "поле работает при открытой панели")
			break
	check(not m.helper.visible and m.board.marks.is_empty(), "касание поля закрывает совет")
	m.ask_master()
	m.helper.btn_ok.pressed.emit()
	check(not m.helper.visible and m.board.marks.is_empty(), "«Понятно» закрывает и убирает подсветку")
	m.ask_master()
	m.open_menu()
	check(not m.helper.visible, "в меню панели нет")
	m.queue_free()
	return ok()


func test_every_character_has_own_face() -> bool:
	var d: Dictionary = JsonIo.read("res://data/texts/clients_ru.json")
	var ids := []
	for s in ["clients", "clients_more", "winter"]:
		for c in d[s]:
			ids.append(String(c["id"]))
	for b in d["bosses"].size():
		ids.append("boss%d" % b)
	ids.append_array(d["secret"].keys())
	ids.append_array(["bot1", "bot2", "bot3", "bot4", "bot5", "bot6"])  # гонки на время (T-104)
	ids.append_array(["rauf", "friend"])  # соперник (T-97) и друг из вызова (T-100)
	var looks := {}
	for id in ids:
		check(Face.has(id), "лицо есть у %s" % id)
		var look := String(Face.SPEC.get(id, ""))
		check(not looks.has(look), "%s и %s на одно лицо" % [id, looks.get(look, "")])
		looks[look] = id
		Face.parse(id)
	check_eq(Face.SPEC.size(), ids.size(), "лишних лиц нет")
	return ok()


func test_face_follows_order() -> bool:
	var m := _make()
	check_eq(m.card.data["face"], m.texts.client(m.level.order)["id"], "на карточке лицо этого клиента")
	check_eq(m.card.mood(), "worried", "ждёт воду — встревожен")
	m.load_pack(m.levels, 9)
	check_eq(m.face_key(), "boss0", "у босса своё лицо")
	m.card.data["said_is_error"] = true
	check_eq(m.card.mood(), "upset", "условие нарушено — недоволен")
	m.card.data["done"] = true
	check_eq(m.card.mood(), "happy", "заказ выполнен — рад")
	m.queue_free()
	return ok()
