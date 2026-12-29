extends "res://tests/test_case.gd"

## 1.0.13: Мировой тур — Баку и Стамбул, билет за монеты, насосы в каждом заказе Стамбула.

const Tour = preload("res://game/logic/tour.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")


func _make() -> Control:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	load("res://game/logic/winter.gd").force = -1
	scene.size = Vector2(720, 1280)
	scene.save_path = "user://test_progress_tour.json"
	scene.done = {}
	scene.money = 0
	scene.tickets = []
	scene.city = "baku"
	scene.set_lang("ru")
	return scene


func test_cities() -> bool:
	check_eq(Tour.city_of(0), "baku", "заказ 1 — Баку")
	check_eq(Tour.city_of(99), "baku", "заказ 100 — Баку")
	check_eq(Tour.city_of(100), "istanbul", "заказ 101 — Стамбул")
	check_eq(Tour.span("istanbul", 110), Vector2i(100, 110), "Стамбул — 10 заказов")
	check_eq(Tour.chapters("istanbul", 110), Vector2i(10, 11), "Стамбул — глава 11")
	# города идут подряд, без дыр, по 10 заказов, и пак кончается вместе с последним
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	var at := 0
	for c in Tour.CITIES:
		if c.get("soon", false):
			continue
		check_eq(int(c["first"]), at, "%s начинается сразу после прошлого города" % c["id"])
		at = int(c["end"])
		check_eq(Tour.city_of(at - 1), String(c["id"]), "последний заказ — тоже %s" % c["id"])
		if c["id"] != "baku":
			check(Tour.price(c["id"]) > 0 and Tour.need(c["id"]) > 0, "%s: билет и порог" % c["id"])
			for l in ["ru", "az", "tr", "en"]:
				check(load("res://game/logic/order_texts.gd").new(l).data["ui"].has("city_" + String(c["id"])), "%s: название города %s" % [l, c["id"]])
	check_eq(levels.size(), at, "в паке ровно заказы городов")
	return ok()


func test_istanbul_orders_have_pumps() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	check(levels.size() >= 110, "100 заказов Баку + 10 Стамбула")
	for i in range(100, mini(110, levels.size())):
		var lv = PressureLevel.from_dict(levels[i])
		check(not lv.pumps.is_empty(), "заказ %d: есть насос" % (i + 1))
		check(PressureEval.evaluate(lv, lv.masks_for(lv.solution))["win"], "заказ %d: решение выигрывает" % (i + 1))
		var no_pump = lv.clone()
		no_pump.pumps = PackedInt32Array()
		check(not PressureEval.evaluate(no_pump, no_pump.masks_for(lv.solution))["win"], "заказ %d: без насоса не пройти" % (i + 1))
		check(int(levels[i]["order"].get("more", -1)) >= 36 or levels[i]["order"].has("boss"), "заказ %d: клиент Стамбула" % (i + 1))
	check_eq(int(levels[109]["order"].get("boss", -1)), 10, "босс Стамбула — 11-й")
	check(not levels[100]["order"].has("hard"), "первый заказ Стамбула — без условия, только насос")
	return ok()


func test_ticket_rules() -> bool:
	var m := _make()
	check(not m.is_open(100), "без билета Стамбул закрыт")
	check(m.is_open(0), "Баку открыт")
	check_eq(m.buy_ticket("istanbul"), "need", "мало заказов в Баку")
	for i in Tour.need("istanbul"):
		m.done[i] = 1
	m.money = Tour.price("istanbul") - 1
	check_eq(m.buy_ticket("istanbul"), "short", "не хватает монет")
	check(not m.has_ticket("istanbul"), "билета нет")
	m.money = Tour.price("istanbul") + 5
	check_eq(m.buy_ticket("istanbul"), "bought", "билет куплен")
	check_eq(m.money, 5, "монеты списаны")
	check_eq(m.city, "istanbul", "переехали")
	check(m.is_open(100) and not m.is_open(101), "в Стамбуле открыт первый заказ")
	check_eq(m.next_unsolved(), 100, "«Продолжить» — первый заказ Стамбула")
	m.done[100] = 2
	check(m.is_open(101), "после первого открыт второй")
	check(m.is_open(Tour.need("istanbul")), "в Баку очередь своя: следующий за выполненными открыт")
	m.set_city("baku")
	check_eq(m.next_unsolved(), Tour.need("istanbul"), "в Баку «Продолжить» — следующий заказ Баку")
	# сохранение
	m.save_progress()
	var m2 := _make()
	m2.save_path = m.save_path
	m2._load_progress(m2.levels.size())
	check(m2.has_ticket("istanbul"), "билет сохраняется")
	check_eq(m2.city, "baku", "текущий город сохраняется")
	m.reset_progress()
	check(not m.has_ticket("istanbul") and m.city == "baku", "сброс прогресса забирает билет")
	m.queue_free()
	m2.queue_free()
	return ok()


func test_tour_screen() -> bool:
	var m := _make()
	m.menu.open("tour")
	check_eq(m.menu.tour_cards.size(), Tour.CITIES.size(), "карточка на каждый город")
	check_eq(m.menu.tour_state("baku"), "here", "Баку — ты здесь")
	check_eq(m.menu.tour_state("istanbul"), "need", "Стамбул — после 30 заказов")
	check_eq(m.menu.tour_state("moscow"), "need", "Москва — после 50 заказов")
	for w in [720, 960, 1100]:  # телефон, планшет, раскладушка
		m.menu.size = Vector2(w, 1280)
		m.menu.open("tour")
		var back: Button = m.menu._buttons.back()
		for b in m.menu.tour_cards:
			check(b.position.y + b.size.y <= back.position.y and b.position.x + b.size.x <= w, "ширина %d: %s не залезает на «Назад»" % [w, b.get_meta("city")])
	m.menu.size = Vector2(720, 1280)
	m.menu.open("tour")
	for i in Tour.need("istanbul"):
		m.done[i] = 1
	m.money = 5000
	check_eq(m.menu.tour_state("istanbul"), "buy", "можно купить билет")
	m.menu.tour_cards[1].pressed.emit()
	check_eq(m.menu.screen, "orders", "после покупки — заказы Стамбула")
	check_eq(m.menu.chapter, 10, "глава Стамбула")
	check(not m.menu._tiles[0].disabled and m.menu._tiles[1].disabled, "открыт только первый заказ")
	m.menu.swipe_chapter(-1)
	check_eq(m.menu.chapter, 10, "из Стамбула свайпом в Баку не уйти — только через карту")
	m.queue_free()
	return ok()


func test_city_picture_on_home() -> bool:
	var m := _make()
	m.menu.open("home")
	var r: Rect2 = m.menu.home_city_rect
	check(r.size.y > 150.0, "на 720×1280 под карточкой тура есть место для картинки города")
	check(r.position.y >= m.menu.home_card.position.y + m.menu.home_card.size.y, "картинка ниже карточки тура")
	m.menu.queue_redraw()
	m.queue_free()
	return ok()


func test_language_list() -> bool:
	var m := _make()
	m.menu.open("settings")
	m.menu._buttons[0].pressed.emit()
	check_eq(m.menu.screen, "lang", "кнопка «Язык» открывает список языков")
	check_eq(m.menu.lang_buttons.size(), 5, "«Как в телефоне» и четыре языка")
	var names := []
	for b in m.menu.lang_buttons:
		names.append(b.text)
	check(names.has("✓ Русский"), "текущий язык с галочкой")
	check(names.has("Türkçe") and names.has("Azərbaycanca") and names.has("English"), "языки подписаны на самих себе")
	for b in m.menu.lang_buttons:
		if b.get_meta("lang") == "tr":
			b.pressed.emit()
	check_eq(m.texts.lang, "tr", "выбран турецкий")
	check_eq(m.menu.screen, "settings", "после выбора — назад в настройки")
	# вернуться к языку телефона (1.0.13)
	m.menu.open("lang")
	check(not m.menu.lang_buttons[0].text.begins_with("✓"), "язык выбран вручную — «Как в телефоне» без галочки")
	m.menu.lang_buttons[0].pressed.emit()
	check_eq(String(m.settings["lang"]), "", "в настройках — «как в телефоне»")
	check_eq(m.texts.lang, load("res://game/logic/order_texts.gd").detect(OS.get_locale()), "язык снова как у системы")
	m.menu.open("lang")
	check(m.menu.lang_buttons[0].text.begins_with("✓"), "галочка на «Как в телефоне»")
	m.set_lang("ru")
	m.queue_free()
	return ok()
