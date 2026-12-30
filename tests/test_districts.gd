extends "res://tests/test_case.gd"

## T-99 (1.1.0): районы у Рауфа; обошёл его в шести заказах — район твой.

const Districts = preload("res://game/logic/districts.gd")
const Order = preload("res://game/logic/order.gd")
const Tour = preload("res://game/logic/tour.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const SAVE := "user://test_progress_districts.json"


func _make(i: int, done := {}) -> Control:
	var m: Control = load("res://game/ui/main.tscn").instantiate()
	m.save_path = SAVE
	tree.root.add_child(m)
	if m.board == null:
		m._ready()
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	load("res://game/logic/winter.gd").force = -1
	m.size = Vector2(720, 1280)
	m.save_path = SAVE
	m.popup_delay = 0.0
	m.settings["scenes"] = false
	m.set_lang("ru")
	m.reset_progress()
	m.done = done
	m.menu.close()
	m.load_pack(m.levels, i)
	m.popup.close()
	m.coach.hide_coach()
	return m


func _solve(m: Control) -> void:
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(m.levels[m.index]["winners"]))
	for guard in 200:
		var h: Dictionary = Order.hint(m.level, m.level.order, sols, m.result["wet"])
		if m.won or h.is_empty():
			return
		m.tap_cell(h["cell"])


func test_counting() -> bool:
	var d := {0: 1, 1: 2, 2: 3, 3: 2, 4: 2, 5: 2, 10: 2}
	check_eq([Districts.water(d, 0), Districts.beaten(d, 0), Districts.mine(d, 0)], [6, 5, false], "пять побед — ещё не твой")
	d[0] = 2
	check(Districts.mine(d, 0), "переиграл и обошёл — шестая, район твой")
	check_eq(Districts.owned(d, 0, 11), [0], "твоих один")
	return ok()


func test_capture() -> bool:
	var m := _make(7, {1: 2, 2: 2, 3: 2, 4: 2, 5: 2, 6: 1})
	var pumps: int = m.tools["pump"]
	_solve(m)
	check(m.won and m.districts == [0] and m._captured == 0, "шестая победа — район взят")
	check_eq(m.tools["pump"], pumps + 1, "насос в подарок")
	check(m.popup.kind == "win" and m.popup.rows.any(func(r): return str(r[1]) == "6 / 6"), "в окне победы — счёт района")
	m._on_popup("next")
	check(m.popup.visible and m.popup.kind == "district" and m.popup.line.contains("Ясамал"), "окно: район твой")
	check_eq(m.index, 7, "пока на том же заказе")
	m._on_popup("next")
	check_eq(m.index, 8, "и дальше")
	_solve(m)
	check(not m.popup.rows.any(func(r): return String(r[0]).contains("Ясамал")), "свой район больше не считаем")
	m.load_pack(m.levels, 7)
	_solve(m)
	check_eq([m.tools["pump"], m._captured], [pumps + 1, -1], "второй раз не награждаем")
	m.queue_free()
	return ok()


## Последний район Баку — финал: награда один раз.
func test_whole_city() -> bool:
	var d := {}
	for i in 100:
		if i % 10 < 6 and i != 95:
			d[i] = 2
	var m := _make(95, d)
	m.districts = range(9)
	_solve(m)
	check_eq(m._captured, 9, "десятый район")
	var money: int = m.money
	m._on_popup("next")
	check(m.popup.title.contains("Баку") and m.money == money + m.CITY_PRIZE, "Баку твой: " + m.popup.title)
	check_eq(m.won_cities, ["baku"], "запомнили")
	m._on_popup("map")
	check(m.menu.visible and m.menu.screen == "map", "и на карту")
	m.queue_free()
	return ok()


func test_saves() -> bool:
	var m := _make(1)
	var d := {}
	for i in 26:
		d[str(i)] = 2 if i < 16 else 1
	m._apply_save({"done": d})
	check_eq([m.districts, m._captured, m.won_cities], [[0, 1], -1, []], "прежние победы засчитаны без окон")
	m.save_progress()
	var s: Dictionary = m.save_dict()
	m.districts = []
	m._apply_save(JSON.parse_string(JSON.stringify(s)))
	check_eq(m.districts, [0, 1], "сохраняется")
	check_eq(CloudMerge.merge({"done": {}, "districts": [0]}, {"done": {}, "districts": [1, 0]})["districts"], [0, 1], "облако складывает")
	m.reset_progress()
	check_eq(m.districts, [], "сброс")
	m.queue_free()
	return ok()


func test_map_screen() -> bool:
	var m := _make(1, {0: 2, 1: 2, 2: 1})
	m.menu.open("home")
	check(m.menu.home_map != null, "картинка города — кнопка")
	m.menu.home_map.pressed.emit()
	check_eq(m.menu.screen, "map", "открывает карту районов")
	check_eq(m.menu.map_tiles.size(), m.levels.size() / 10, "все районы на карте")
	for w in [720, 960, 1100]:
		m.menu.size = Vector2(w, 1280)
		m.menu.open("map")
		var back: Button = m.menu._buttons.back()
		for b in m.menu.map_tiles:
			check(b.position.y + b.size.y <= back.position.y and b.position.x + b.size.x <= w and b.size.y > 120, "ширина %d: плитка на месте" % w)
	m.menu.size = Vector2(720, 1280)
	m.menu.open("map")
	m.menu.map_tiles[0].pressed.emit()
	check_eq([m.menu.screen, m.menu.chapter], ["orders", 0], "район — его заказы")
	m.menu.open("map")
	m.menu.map_tiles[10].pressed.emit()
	check_eq(m.menu.screen, "tour", "закрытый город — на карту тура за билетом")
	var font: Font = m.menu.get_theme_default_font()
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		var t: String = m.texts.ui("map_hint", {"n": 6})
		check(font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, 656, 20).y <= 60, "%s: пояснение в две строки" % l)
	m.queue_free()
	return ok()


## T-101: сюжет идёт по порядку побед, целиком помещается на экран и в окно на всех языках.
func test_story() -> bool:
	var m := _make(1)
	var font: Font = m.menu.get_theme_default_font()
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		var lines: Array = m.texts.ui_list("story")
		check_eq(lines.size(), 10, "%s: по кусочку на район Баку" % l)
		check(m.menu._story_height(font, lines, 604.0, 17) < 880.0, "%s: вся история на одном экране" % l)
		for ch in 10:
			var t: String = m.texts.ui("district_won", {"name": m.chapter_name(ch), "story": lines[ch]})
			check(font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_CENTER, 604.0, 28).y <= 5 * 40.0, "%s: окно района %d — не больше пяти строк" % [l, ch + 1])
		check(font.get_multiline_string_size(m.texts.ui("city_won_baku", {"n": 500}), HORIZONTAL_ALIGNMENT_CENTER, 604.0, 28).y <= 5 * 40.0, "%s: финал помещается" % l)
	m.set_lang("ru")
	m.districts = [3]
	m._captured = 3
	m._show_captured()
	check(m.popup.line.contains(m.texts.ui_list("story")[0]), "первая победа — начало истории, какой бы район ни был")
	m.popup.close()
	m.districts = [3, 10]
	m._captured = 10
	m._show_captured()
	check_eq(m.story_open(), 1, "Стамбул бакинскую историю не двигает")
	for s in m.texts.ui_list("story"):
		check(not m.popup.line.contains(s), "и кусок истории за него не показываем")
	for k in range(100, 110):
		m.done[k] = 2
	m.won_cities = []
	m._captured = 10
	m._show_captured()
	check_eq(m.popup.line, m.texts.ui("city_won", {"n": m.CITY_PRIZE}), "финал Стамбула — без слов о Баку")
	m.popup.close()
	m.menu.open("map")
	m.menu._buttons[m.menu._buttons.size() - 2].pressed.emit()
	check_eq(m.menu.screen, "story", "с карты — история")
	m.queue_free()
	return ok()
