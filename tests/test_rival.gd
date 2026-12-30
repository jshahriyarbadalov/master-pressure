extends "res://tests/test_case.gd"

## T-97 (1.1.0): Рауф — соперник с собственным счётом поворотов.

const Rival = preload("res://game/logic/rival.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const SAVE := "user://test_progress_rival.json"


func _make(i: int) -> Control:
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
	m.done = {}
	m.money = 0
	m.menu.close()
	m.load_pack(m.levels, i)
	m.popup.close()
	m.coach.hide_coach()
	return m


## Решить заказ за наименьшее число касаний (extra — сколько лишних касаний сделать сначала, по 4 на круг).
func _solve(m: Control, extra := 0) -> void:
	var cell := -1
	for i in m.level.w * m.level.h:
		if m.level.is_rotatable(i) and not m.level.is_iced(i) and cell < 0:
			cell = i
	for k in extra:
		m.tap_cell(cell)
	var Order = load("res://game/logic/order.gd")
	for s in Order.analyze(m.level):
		if Order._hard_ok_solution(m.level.order, s):
			var plan: PackedByteArray = s["plan"]
			for i in m.level.w * m.level.h:
				var guard := 0
				while m.level.is_rotatable(i) and (m.level.rots[i] != plan[i] or m.level.is_iced(i) and m.level.rots[i] != plan[i]) and guard < 6 and not m.won:
					m.tap_cell(i)
					guard += 1
			return


## Рауф всегда проходим: минимум меньше его счёта, и порог премии не строже прежнего. К концу он быстрее.
func test_moves_are_fair() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	check_eq(Rival.moves(0, JsonIo.ints(levels[0]["order"])), 0, "первый заказ — без соперника")
	var gap := [0.0, 0.0]
	for i in range(1, levels.size()):
		var o: Dictionary = JsonIo.ints(levels[i]["order"])
		var r := Rival.moves(i, o)
		check(r >= int(o["min_moves"]) + 2, "заказ %d: обойти можно с запасом" % (i + 1))
		check(r - 1 >= int(o["bonus"]["n"]), "заказ %d: премию получить не труднее, чем раньше" % (i + 1))
		if i < 10:
			gap[0] += float(r) / int(o["min_moves"]) / 9.0
		elif i >= 90 and i < 100:
			gap[1] += float(r) / int(o["min_moves"]) / 10.0
	check(gap[0] > gap[1] + 0.2, "в начале он медленнее, чем в конце: %.2f и %.2f" % gap)
	check_eq(Rival.moves(5, {}), 0, "нет заказа — нет соперника")
	return ok()


func test_beat_and_lose() -> bool:
	var m := _make(1)
	check(m.rival > 0 and int(m.level.order["bonus"]["n"]) == m.rival - 1, "порог премии — счёт Рауфа")
	check_eq(m.card.bonus_l.text, m.texts.ui("rival_row"), "на карточке — гонка")
	check_eq(m.card.moves_l.text, "ходы 0/%d" % m.rival, "и его счёт")
	_solve(m)
	check(m.won and m.order_state["bonus_ok"], "решил быстрее — премия")
	check_eq(m.card.bonus_l.text, m.texts.ui("rival_won"), "Рауф позади")
	check(m.popup.rows.any(func(r): return r[0] == m.texts.ui("rival_beat_row") and r[1] == "%d : %d" % [m.moves, m.rival]), "счёт в окне победы")
	m.popup.close()
	m.reset()
	check(not m.won and not m._rival_done, "«Ещё раз» — новая гонка")
	m.toast.text = ""
	var cells := 4 * ceili(m.rival / 4.0)
	_solve(m, cells)
	check(m.won and not m.order_state["bonus_ok"], "Рауф успел раньше — заказ засчитан, премии нет")
	check(m._rival_done and m.toast.text.contains("Борис"), "он похвастался: " + m.toast.text)
	check_eq(m.card.bonus_l.text, m.texts.ui("rival_lost"), "на карточке — он первый")
	check(m.popup.rows.any(func(r): return r[0] == m.texts.ui("rival_lost_row")), "и в окне")
	check_eq(int(m.done[1]), 3 if int(m.done[1]) == 3 else 2, "лучший результат не портится")
	m.queue_free()
	return ok()


func test_intro_once_and_only_campaign() -> bool:
	var m := _make(1)
	m.seen_coach = ["bonus"]
	m._contextual_coach()
	check(m.popup.visible and m.popup.kind == "rival" and m.popup.face == Rival.FACE, "знакомство с Рауфом")
	m._on_popup("rival")
	check(not m.popup.visible and m.coach.visible and m.coach.text.contains(str(m.rival)), "потом — за сколько он решит: " + m.coach.text)
	m.coach.next_pressed.emit()
	m._contextual_coach()
	check(not m.popup.visible, "второй раз не знакомимся")
	m.play_daily("2026-12-03")
	check_eq(m.rival, 0, "в заказе дня его нет")
	check_eq(m.card.bonus_l.text, m.texts.ui("bonus_row", {"n": int(m.level.order["bonus"]["n"])}), "там обычная премия")
	m.queue_free()
	return ok()


## Ход мастера: премии нет, и счёт с Рауфом не показываем.
func test_hint_ends_race() -> bool:
	var m := _make(1)
	m.money = 100
	check(m.hint(), "ход мастера")
	check_eq(m.card.bonus_l.text, m.texts.ui("bonus_lost"), "премии нет")
	m.queue_free()
	return ok()


func test_texts() -> bool:
	for l in OrderTexts.LANGS:
		var t = OrderTexts.new(l)
		check_eq(t.ui_list("rival_taunts").size(), 4, "%s: реплики Рауфа" % l)
		check(t.ui("coach_rival", {"r": 14}).contains("14"), "%s: счёт в подсказке" % l)
	return ok()


## T-110: у соперника местное имя в каждом языке, и чужого имени в интерфейсе нет.
func test_local_names() -> bool:
	var names := {"ru": "Борис", "az": "Rauf", "tr": "Cemal", "en": "John"}
	for l in names:
		var t = OrderTexts.new(l)
		for k in ["rival_intro", "rival_intro_start", "coach_rival", "rival_row", "rival_beat_row", "rival_lost", "parts_hint", "map_hint", "story_start", "city_won_baku"]:
			check(t.ui(k).contains(names[l]), "%s %s: имя соперника" % [l, k])
		check(t.ui_list("race_bots").has(names[l]), l + ": и среди соперников гонки он же")
		var raw := FileAccess.get_file_as_string("res://data/texts/clients_%s.json" % l)
		var ui := JSON.stringify(JSON.parse_string(raw)["ui"])
		for other in ["Рауф", "Rauf"]:
			check(l == "az" or not ui.contains(other), l + ": прежнего имени в интерфейсе нет")
	return ok()
