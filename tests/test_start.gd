extends "res://tests/test_case.gd"

## T-96: новый игрок выбирает город. Первые 10 заказов те же, а клиенты — местные.

const Tour = preload("res://game/logic/tour.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const Face = preload("res://game/ui/face.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const SAVE := "user://test_progress_start.json"


func _make(save: Dictionary = {}) -> Control:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if not save.is_empty():
		JsonIo.write(SAVE, save)
	var m: Control = load("res://game/ui/main.tscn").instantiate()
	m.save_path = SAVE
	tree.root.add_child(m)
	if m.board == null:
		m._ready()
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	load("res://game/logic/winter.gd").force = -1
	m.size = Vector2(720, 1280)
	m.popup_delay = 0.0
	m.coach_delay = 0.0
	m.settings["scenes"] = false
	m.set_lang("ru")
	return m


func test_first_launch_asks() -> bool:
	var m := _make()
	check_eq(m.home, "", "город ещё не выбран")
	m._maybe_tutorial()
	check_eq(m.menu.screen, "start", "первый экран — выбор города")
	var ids: Array = m.menu.tour_cards.map(func(b): return b.get_meta("city"))
	check_eq(ids.size(), Tour.CITIES.size(), "все города на экране")
	check_eq(ids[0], "moscow", "для русского языка первой стоит Москва")
	for l in OrderTexts.LANGS:
		check_eq(Tour.start_order(l)[0], Tour.LANG_CITY[l], "%s: свой город первым" % l)
	for b in m.menu.tour_cards:
		check(b.position.y + b.size.y <= 1280 and b.position.x + b.size.x <= 720, "%s помещается" % b.get_meta("city"))
	m.menu.tour_cards[ids.find("london")].pressed.emit()
	check_eq([m.home, m.city, m.shown_city()], ["london", "baku", "london"], "выбран Лондон")
	check(m.tut_lesson == 0, "после выбора — обучение")
	m.finish_tutorial()
	check_eq(m.index, 0, "и первый заказ")
	check_eq(String(m.texts.client(m.level.order)["id"]), "l01", "клиент — из Лондона")
	check_eq(String(JsonIo.read(SAVE)["home"]), "london", "выбор сохранён")
	m.queue_free()
	var m2: Control = load("res://game/ui/main.tscn").instantiate()
	m2.save_path = SAVE
	tree.root.add_child(m2)
	if m2.board == null:
		m2._ready()
	m2._maybe_tutorial()
	check(m2.home == "london" and m2.menu.screen != "start", "второй раз не спрашивает")
	m2.queue_free()
	return ok()


## Старые игроки ничего не замечают.
func test_old_saves_stay_in_baku() -> bool:
	for d in [{"done": {"0": 1, "1": 2}, "index": 2, "money": 50}, {"done": {}, "settings": {"seen_howto": true}}]:
		var m := _make(d)
		check_eq(m.home, "baku", "играл раньше — Баку")
		m._maybe_tutorial()
		check(m.menu.screen != "start", "и не спрашивает")
		check(not m.levels[0]["order"].has("start"), "клиенты прежние")
		check_eq(m.shown_city(), "baku", "на главной Баку")
		m.queue_free()
	return ok()


func test_clients_in_every_city_and_language() -> bool:
	for l in OrderTexts.LANGS:
		var t = OrderTexts.new(l)
		for id in Tour.start_order(l):
			if id == "baku":
				continue
			check_eq(t.data["starts"][id].size(), 9, "%s: девять клиентов — %s" % [l, id])
			var seen := {}
			for k in Tour.START:
				var o := {"start": {"city": id, "k": k}, "client_id": 5}
				if k == 9:
					o["boss"] = 0
				var c: Dictionary = t.client(o)
				for f in ["name", "place", "complaint", "thanks", "theme"]:
					check(String(c.get(f, "")).strip_edges() != "", "%s %s %d: %s" % [l, id, k, f])
				check(Face.has(Face.key_of(o, c)), "%s %d: есть лицо" % [id, k])
				check(k == 9 or (String(c["complaint"]).length() <= 60 and String(c["thanks"]).length() <= 60), "%s %s %d: реплика не длинная" % [l, id, k])
				check(not seen.has(c["name"]), "%s %s: клиент не повторяется" % [l, id])
				seen[c["name"]] = true
				if k < 9:
					for x in t.data["clients_more"]:
						if x["id"] == c["id"]:
							check(x["complaint"] != c["complaint"], "%s: в главе города у него другая беда" % c["id"])
	return ok()


## Заказы не изменились: только подпись клиента.
func test_same_puzzles() -> bool:
	var m := _make()
	var raw: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	m.choose_home("newyork")
	for k in Tour.START:
		check_eq(m.levels[k]["rows"], raw[k]["rows"], "заказ %d: то же поле" % (k + 1))
		check_eq(int(m.levels[k]["order"]["pay"]), int(raw[k]["order"]["pay"]), "и та же оплата")
	check(not m.levels[10]["order"].has("start"), "с 11-го заказа — Баку")
	m.choose_home("baku")
	check(not m.levels[0]["order"].has("start"), "выбрал Баку — всё как раньше")
	m.queue_free()
	return ok()


## Дорога игрока: свой город → Баку → бесплатный билет обратно в свой город.
func test_journey() -> bool:
	var m := _make()
	m.choose_home("istanbul")
	m.menu.open("tour")
	check_eq([m.menu.tour_state("istanbul"), m.menu.tour_state("baku"), m.menu.tour_state("moscow")], ["start", "after", "need"], "карта в начале")
	check_eq(m.menu.city_chapters(), Vector2i(0, 1), "видна только глава своего города")
	check_eq(m.chapter_name(0), "Стамбул", "она названа городом")
	m.menu._tour_tap("baku")
	check_eq(m.menu.screen, "tour", "в Баку пока нельзя")
	m.menu._tour_tap("istanbul")
	check_eq([m.menu.screen, m.menu.chapter], ["orders", 0], "свой город — его заказы")
	m.menu.close()
	for k in 9:
		m.done[k] = 1
	m._on_play_requested(9)
	check_eq(String(m.texts.client(m.level.order)["name"]), String(m.texts.data["start_boss"]["name"]), "десятый — босс")
	m.done[9] = 1
	m._check_chapter()
	check(m.toast.text.contains("Стамбул") and m.toast.text.contains("Баку"), "город пройден, дальше Баку: " + m.toast.text)
	m.won = true
	m.next_level()
	check_eq(m.menu.screen, "tour", "открывается карта тура")
	check_eq([m.menu.tour_state("baku"), m.menu.tour_state("istanbul"), m.shown_city()], ["here", "need", "baku"], "теперь игрок в Баку")
	check_eq(m.next_unsolved(), 10, "«Продолжить» — 11-й заказ")
	for k in Tour.need("istanbul"):
		m.done[k] = 1
	m.money = 0
	check_eq(m.buy_ticket("istanbul"), "bought", "в свой город билет бесплатный")
	check_eq([m.money, m.city, m.shown_city()], [0, "istanbul", "istanbul"], "монеты не списаны, переехали")
	check_eq(m.buy_ticket("moscow"), "need" if Tour.need("moscow") > Tour.need("istanbul") else "short", "в чужой — как обычно")
	m.queue_free()
	return ok()


## Все первые заказы проходятся с местными клиентами, сценка и окно босса не падают.
func test_play_start() -> bool:
	var m := _make()
	m.choose_home("london")
	m.menu.close()
	for i in Tour.START:
		m.money = 100000
		m._on_play_requested(i)
		m.popup.close()
		m.coach.hide_coach()
		var guard := 0
		while not m.won and guard < 80 and m.hint():
			guard += 1
		check(m.won, "заказ %d проходится" % (i + 1))
	check(not m.start_left(), "свой город пройден")
	m.settings["scenes"] = true
	m.done = {}
	m.scenes_seen = []
	m._on_play_requested(0)
	check(m.scene != null and m.scene.big == "Лондон" and m.scene.chapter == Tour.chapters("london", m.levels.size()).x, "сценка — улица Лондона")
	m.queue_free()
	return ok()


## Подписи плиток карты помещаются целиком на всех языках.
func test_tour_labels_fit() -> bool:
	var m := _make()
	var font: Font = m.menu.get_theme_default_font()
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		var subs := [m.texts.ui("tour_home_free")]
		for c in Tour.CITIES:
			subs.append(m.texts.ui("tour_after_start", {"city": m.texts.ui("city_" + String(c["id"]))}))
			subs.append(m.texts.ui("tour_need", {"n": Tour.need(c["id"])}))
		for s in subs:
			var fs: int = m.menu.tour_sub_size(font, s, 288.0)
			check(font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= 288.0, "%s: «%s» помещается" % [l, s])
	m.queue_free()
	return ok()


func test_reset_and_cloud() -> bool:
	var m := _make()
	m.choose_home("moscow")
	m.done = {0: 1}
	m.menu.open("reset")
	m.menu._reset()
	check_eq(m.menu.screen, "start", "после сброса можно начать в другом городе")
	m.menu._start_tap("baku")
	check_eq(m.home, "baku", "выбран другой")
	var out := CloudMerge.merge({"done": {}, "home": "", "uid": "a"}, {"done": {"0": 1}, "home": "london", "uid": "b", "rev": 3})
	check_eq(out["home"], "london", "новый телефон — город из облака")
	out = CloudMerge.merge({"done": {"0": 1}, "home": "moscow", "uid": "a"}, {"done": {"1": 1}, "home": "london", "uid": "b", "rev": 3})
	check_eq(out["home"], "moscow", "уже играет здесь — город не меняется")
	m.queue_free()
	return ok()


## 1.1.0: соперник, район и подарок — в городе, где игрок начал.
func test_goals_in_start_city() -> bool:
	var OrderTexts = load("res://game/logic/order_texts.gd")
	var Order = load("res://game/logic/order.gd")
	var m := _make()
	m.done = {}
	m.districts = []
	m.won_cities = []
	m.seen_coach = ["bonus"]
	m.popup_delay = 0.0
	m.settings["seen_howto"] = true
	m.settings["scenes"] = false
	m.set_lang("ru")
	m.choose_home("moscow")
	m.menu.close()
	m.load_pack(m.levels, 1)
	m.popup.close()
	m.coach.hide_coach()
	m._contextual_coach()
	check(m.popup.kind == "rival" and m.popup.line.contains("Приехал"), "Рауф приехал, а не «районы тут мои»: " + m.popup.line)
	m.popup.close()
	m.coach.hide_coach()
	m.menu.open("map")
	check_eq(m.menu.city_chapters(), Vector2i(0, 1), "пока один район — свой")
	m.menu.close()
	for k in 9:
		m.done[k] = 2 if k < 5 else 1
	m.load_pack(m.levels, 9)
	m.popup.close()
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(m.levels[9]["winners"]))
	for guard in 200:
		var h: Dictionary = Order.hint(m.level, m.level.order, sols, m.result["wet"])
		if m.won or h.is_empty():
			break
		m.tap_cell(h["cell"])
	m._on_popup("next")
	check(m.popup.kind == "gift" and m.popup.line.contains("из Баку"), "первый босс дарит подарок и зовёт в Баку")
	m._on_popup("next")
	check(m.popup.kind == "district" and m.popup.line.begins_with("Москва: первый район"), "район своего города: " + m.popup.line)
	m._on_popup("next")
	check_eq([m.menu.visible, m.menu.screen], [true, "tour"], "дальше — мировой тур")
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		var font: Font = m.menu.get_theme_default_font()
		for id in ["istanbul", "moscow", "london", "newyork"]:
			var t: String = m.texts.ui("district_won_start", {"name": m.texts.ui("city_" + id), "story": m.story_line(0)})
			check(font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, 604.0, 28).y <= 5 * 40.0, "%s %s: окно района" % [l, id])
		check(m.gift_info(0)["from"].contains(m.texts.ui("city_moscow")), "%s: от кого подарок" % l)
	m.queue_free()
	return ok()
