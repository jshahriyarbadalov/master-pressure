extends "res://tests/test_case.gd"

## T-104 (1.1.0): гонка на время с ботом и другом, рейтинг.

const Race = preload("res://game/logic/race.gd")
const Challenge = preload("res://game/logic/challenge.gd")
const Order = preload("res://game/logic/order.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const PlayGames = preload("res://game/ui/play_games.gd")
const SAVE := "user://test_progress_race.json"


class FakeApi extends RefCounted:
	signal userAuthenticated(ok)
	signal gameLoaded(json)
	var log := []
	func initialize() -> void: pass
	func isAuthenticated() -> void: pass
	func signIn() -> void: log.append("signIn")
	func unlockAchievement(_id: String) -> void: pass
	func loadGame(_n: String, _c: bool) -> void: pass
	func submitScore(id: String, pts: int) -> void: log.append("score %s %d" % [id, pts])
	func showLeaderboardForTimeSpan(id: String, span: int) -> void: log.append("show %s %d" % [id, span])


func _make() -> Control:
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
	m.menu.close()
	m.popup.close()
	m.coach.hide_coach()
	return m


func _solve(m: Control) -> void:
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(m._cur_dict()["winners"]))
	var lv = m.level
	for guard in 200:
		if m.level != lv:
			return  # в гонке из пяти уже открылся следующий заказ
		var h: Dictionary = Order.hint(m.level, m.level.order, sols, m.result["wet"])
		if m.won or h.is_empty():
			return
		m.tap_cell(h["cell"])


func test_rating_math() -> bool:
	check_eq([Race.delta(1000, 1000, true), Race.delta(1000, 1000, false)], [16, -16], "равные: ±16")
	check(Race.delta(1000, 1400, true) > 25 and Race.delta(1000, 800, true) < 10, "за сильного больше, за слабого меньше")
	check_eq(Race.delta(605, 605, false), -5, "ниже %d не падает" % Race.FLOOR)
	check_eq([Race.rank(600), Race.rank(1000), Race.rank(1100), Race.rank(2500)], [0, 1, 2, 5], "разряды")
	for r in [600, 1000, 1500, 2300]:
		for s in 4:
			check(absi(int(Race.BOTS[Race.bot_for(r, s)][1]) - r) <= 350 or r < 800 or r > 2100, "бот рядом по силе: %d" % r)
	var prev := 9999.0
	for b in Race.BOTS.size():
		var t := Race.bot_time(b, 10, 50)
		check(t < prev and t > 5.0, "бот %d быстрее слабого: %.1f" % [b, t])
		prev = t
	check_eq(Race.bot_time(3, 10, 77), Race.bot_time(3, 10, 77), "время бота не случайное")
	check_eq([Race.clock(75.34), Race.clock(75.34, true), Race.clock(0.0)], ["1:15", "1:15.3", "0:00"], "часы")
	var a := Race.finish(Race.empty(), 1000, true)["race"] as Dictionary
	check_eq(CloudMerge.merge({"done": {}, "race": Race.empty()}, {"done": {}, "race": a})["race"]["r"], 1016, "облако: где сыграно больше")
	check(not CloudMerge.merge({"done": {}}, {"done": {}}).has("race"), "старые сохранения не портит")
	return ok()


func test_code_with_time() -> bool:
	var code := Challenge.encode(1, 98765)
	var full := Challenge.with_time(code, 45.3)
	check_eq(Challenge.parse(full), {"code": code, "moves": 0, "time": 45.3}, "код с временем: " + full)
	check(not Challenge.parse(full.replace("T453", "T353")).has("time"), "исправленное время не принимаем")
	check(not Challenge.parse(code).has("time") and not Challenge.parse(Challenge.with_result(code, 12)).has("time"), "обычный вызов — не гонка")
	for l in OrderTexts.LANGS:
		var msg: String = OrderTexts.new(l).ui("race_share", {"code": full, "t": "0:45.3"}) + "\nhttps://play.google.com/x"
		check_eq(Challenge.parse(msg).get("time", 0.0), 45.3, "%s: сообщение целиком" % l)
	return ok()


func test_beat_bot() -> bool:
	var m := _make()
	m.new_race(true, true)
	check(m.is_race() and m.popup.kind == "race" and not m.board.visible, "до старта поле закрыто")
	check(m.popup.line.contains(m.race_opp["name"]) and m.popup.line.contains("бот"), "бот подписан ботом")
	var cell: int = range(m.level.w * m.level.h).filter(func(i): return m.level.is_rotatable(i))[0]
	check(not m.tap_cell(cell), "до старта не крутится")
	m._on_popup("race_go")
	check(m.race_running() and m.board.visible and not m.race_live.is_empty(), "часы пошли")
	check(m.btn_next.disabled and not m.ask_master() and not m.hint(), "в гонке без подсказок")
	check(not m.btn_tool.visible, "и без инструментов")
	_solve(m)
	check(m.won and m.popup.kind == "race_end" and m.popup.good, "успел раньше")
	check(int(m.race["r"]) > 1000 and m.race["w"] == 1 and m.race_live.is_empty(), "рейтинг вырос: %d" % m.race["r"])
	check_eq([m.money, m.daily.size()], [Race.PAY, 0], "20 монет, в журнал заказов дня не пишем")
	var r: int = m.race["r"]
	m.open_menu()
	check_eq([m.race["r"], m.daily_key], [r, ""], "после финиша выйти можно")
	m.queue_free()
	return ok()


func test_lose_and_leave() -> bool:
	var m := _make()
	m.new_race(true, true)
	m._on_popup("race_go")
	m._race_t0 -= int(float(m.race_opp["time"]) * 1000.0) + 200
	m.race_tick()
	check(not m.won and m.popup.kind == "race_end" and not m.popup.good, "бот закончил первым")
	check(int(m.race["r"]) < 1000 and m.race["n"] == 1 and m.money == 0, "рейтинг упал")
	m.popup.close()
	_solve(m)
	check(not m.won and m.money == 0, "доделать и получить оплату нельзя")
	var r: int = m.race["r"]
	m.new_race(true, true)
	m._on_popup("race_menu")
	check_eq(m.race["r"], r, "ушёл до старта — без потерь")
	m.new_race(true, true)
	m._on_popup("race_go")
	m.open_menu()
	check(int(m.race["r"]) < r and m.race_live.is_empty(), "вышел посреди гонки — поражение")
	r = m.race["r"]
	m.new_race(true, true)
	m._on_popup("race_go")
	m.queue_free()
	var n: Control = load("res://game/ui/main.tscn").instantiate()  # игру закрыли посреди гонки
	n.save_path = SAVE
	tree.root.add_child(n)
	if n.board == null:
		n._ready()
	check(int(n.race["r"]) < r and n.race_live.is_empty(), "закрыл игру — тоже поражение")
	n.reset_progress()
	n.queue_free()
	return ok()


func test_friend_race() -> bool:
	var m := _make()
	var code: String = m.new_race(false, true)
	check(not m.popup.line.contains("бот"), "без соперника")
	m._on_popup("race_go")
	m._race_t0 -= 30000
	m.race_tick()
	_solve(m)
	check(m.won and m.race["n"] == 0, "без соперника рейтинг не меняется")
	var msg: String = m.share_race()
	var c := Challenge.parse(msg)
	check(c["code"] == code and absf(c["time"] - 30.0) < 2.0, "в сообщении код и время")
	m.play_challenge(msg, true)
	check(m.is_race() and m.race_opp["kind"] == "friend", "код с временем открывает гонку")
	m._on_popup("race_go")
	_solve(m)
	check(m.popup.good and int(m.race["r"]) == 1016, "обогнал друга")
	m.play_challenge(msg, true)
	m._on_popup("race_go")
	_solve(m)
	check_eq([m.race["r"], m.race["n"]], [1016, 1], "за тот же код второй раз — ничего")
	m.play_challenge(Challenge.with_time(Challenge.encode(0, 321), 5.0), true)
	m._on_popup("race_go")
	m._race_t0 -= 6000
	m.race_tick()
	check(m.race_running() and int(m.race["r"]) < 1016, "друг быстрее — но доделать можно")
	var left: int = m.race["r"]
	var had: int = m.money
	_solve(m)
	check(m.won and not m.popup.good and m.race["r"] == left and m.money == had, "второй раз не наказываем и не платим")
	check(m.share_race() != "", "и ответить своим временем")
	m.play_challenge(Challenge.encode(0, 99), true)
	check(m.is_challenge() and not m.is_race(), "обычный вызов работает как раньше")
	m.queue_free()
	return ok()


func test_rank_reward() -> bool:
	var m := _make()
	m.race["r"] = 1095
	m.race["best"] = 1095
	m.new_race(true, true)
	m._on_popup("race_go")
	_solve(m)
	check_eq(m.parts, Race.RANK_PARTS, "новый разряд — детали")
	check(m.popup.rows.any(func(r): return String(r[0]).contains("Мастер")), "видно в окне")
	m.race["r"] = 1090
	m.new_race(true, true)
	m._on_popup("race_go")
	_solve(m)
	check_eq(m.parts, Race.RANK_PARTS, "вернулся в разряд — второй раз не платим")
	m.queue_free()
	return ok()


func test_rating_board() -> bool:
	var pg = PlayGames.new()
	tree.root.add_child(pg)
	var api := FakeApi.new()
	var st := {"done": {}, "race": Race.empty()}
	pg.state = func(): return st
	pg.start(api, {"game_id": "1", "leaderboards": {"week": "", "rating": ""}})
	check(not pg.has_rating_board(), "номера нет — таблицы нет")
	pg._boards = {"rating": "R"}
	pg._on_auth(true)
	check(api.log.is_empty(), "не играл — не отправляем")
	st["race"] = Race.finish(Race.empty(), 1000, true)["race"]
	pg.progress_saved()
	pg.progress_saved()
	check_eq(api.log, ["score R 1016"], "лучший рейтинг — один раз")
	pg.show_rating()
	check_eq(api.log.back(), "show R 2", "таблица за всё время")
	pg.queue_free()
	return ok()


func test_texts_fit() -> bool:
	var m := _make()
	var font: Font = m.menu.get_theme_default_font()
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		var u: OrderTexts = m.texts
		check_eq([u.ui_list("race_bots").size(), u.ui_list("race_ranks").size()], [Race.BOTS.size(), Race.RANKS.size()], "%s: имена и разряды" % l)
		for a in [u.ui("race_vs_bot", {"name": u.ui_list("race_bots")[7], "r": 2100, "t": "0:45.3"}), u.ui("race_vs_friend", {"t": "0:45.3"}), u.ui("race_solo")]:
			check(font.get_multiline_string_size(a, HORIZONTAL_ALIGNMENT_CENTER, 604.0, 28).y <= 5 * 40.0, "%s: окно старта — пять строк: %s" % [l, a])
		for a in ["race_won_line", "race_lost_line", "race_solo_done"]:
			check(font.get_multiline_string_size(u.ui(a), HORIZONTAL_ALIGNMENT_CENTER, 604.0, 26).y <= 2 * 37.0, "%s: %s — две строки" % [l, a])
		for k in u.ui_list("race_ranks").size():
			check(font.get_string_size(u.ui("race_row_rank", {"rank": u.ui_list("race_ranks")[k]}), HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x <= 470.0, "%s: строка разряда %d" % [l, k])
			check(font.get_string_size(u.ui_list("race_ranks")[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x <= 440.0, "%s: разряд %d" % [l, k])
		m.menu.open("race")
		var rects := []
		for b in m.menu._buttons:
			var r := Rect2(b.position, b.size)
			check(r.position.y > 860.0, "%s: кнопки ниже соперников" % l)
			for o in rects:
				check(not r.intersects(o), "%s: кнопки не налезают" % l)
			rects.append(r)
	m.queue_free()
	return ok()


## ---------- Пять заказов подряд (T-106) ----------

func test_five_math() -> bool:
	var code := Challenge.encode(0, 4711)
	var legs := Race.legs(code)
	check_eq(legs.size(), 5, "пять заказов")
	for s in 300:
		var l := Race.leg_codes(Challenge.encode(0, s * 9973))
		check(l.size() == 5 and l.all(func(c): return l.count(c) == 1), "без повторов")
	check_eq(JSON.stringify(legs), JSON.stringify(Race.legs(code)), "у друга те же")
	var cuts := Race.splits(legs, 2, 99)
	for k in 4:
		check(cuts[k + 1] > cuts[k], "соперник идёт вперёд")
	var fr := Race.splits(legs, 0, 0, 200.0)
	check(absf(fr.back() - 200.0) < 0.2, "друг: общее время сходится")
	check_eq([Race.place(cuts, 0.0), Race.place(cuts, cuts[1]), Race.place(cuts, cuts[4] + 1.0)], [0.0, 0.4, 1.0], "место на дорожке")
	var full := Challenge.with_total(code, 215.4)
	check_eq(Challenge.parse(full), {"code": code, "moves": 0, "total": 215.4}, "код пяти заказов")
	check(not Challenge.parse(full.replace("M2154", "M1154")).has("total"), "исправленное не принимаем")
	for l in OrderTexts.LANGS:
		check_eq(Challenge.parse(OrderTexts.new(l).ui("five_share", {"code": full, "t": "3:35.4"})).get("total", 0.0), 215.4, "%s: сообщение целиком" % l)
	return ok()


func _run_five(m: Control) -> void:
	for k in 5:
		_solve(m)


## Готовый набор: код открывает то, что построил бы генератор, у каждого поля есть решение.
func test_pack() -> bool:
	var pack := Race.pack()
	for p in 3:
		check(Race._by_preset[p].size() >= 50, "полей размера %d: %d" % [p, Race._by_preset[p].size()])
	for c in pack:
		var d: Dictionary = pack[c]
		check(d["meta"]["challenge"] == c and int(d["order"]["min_moves"]) > 0 and not d["winners"].is_empty(), "поле %s" % c)
	var one: String = Race._by_preset[0][0]
	check_eq(JSON.stringify(JSON.parse_string(JSON.stringify(Challenge.generate(one)))), JSON.stringify(JSON.parse_string(JSON.stringify(pack[one]))), "генератор строит то же самое")
	return ok()


func test_five_win_and_gifts() -> bool:
	var m := _make()
	m.new_five(true)
	check(m.is_five() and m.popup.kind == "race" and not m.board.visible, "окно старта, поле закрыто")
	check_eq(m.race_opp["time"], m.relay["splits"].back(), "время соперника — на все пять")
	m._on_popup("race_go")
	var t0: int = m._race_t0
	var first: Dictionary = m.daily_level
	_solve(m)
	check_eq(m.relay["k"], 1, "решил первый — сразу второй")
	check(m.daily_level != first and not m.won and m.race_running() and m._race_t0 == t0, "часы не останавливались")
	check(not m.popup.visible, "без окон по дороге")
	check(absf(m.relay_place() - 0.2) < 0.2 and m.card.data["race"].has("splits") and not m.card.said_l.visible, "дорожки на карточке")
	for k in 4:
		_solve(m)
	check(m.won and m.race["n"] == 1 and m.race["w"] == 1 and m.race["five"] == 1, "победа, рейтинг один раз за всю гонку")
	check_eq(m.money, Race.PAY_FIVE, "оплата один раз")
	check_eq([m.popup.kind, m.popup.gift], ["gift", "cup"], "сначала подарок — кубок")
	check(m.has_gift(1001), "он на полке")
	m._on_popup("race_prize")
	check_eq(m.popup.kind, "race_end", "потом итог")
	check(Challenge.parse(m.share_race()).has("total"), "можно позвать друга")
	var got := []
	for n in 4:
		m._on_popup("race_again")
		m.new_five(true)
		m._on_popup("race_go")
		_run_five(m)
		got.append(m.popup.gift)
		m._on_popup("race_prize")
	check_eq(got, Race.GIFTS, "дальше — детали и инструменты по кругу")
	check_eq([m.tools["pump"], m.tools["torch"]], [1, 1], "они в ящике")
	m.queue_free()
	return ok()


func test_five_lose() -> bool:
	var m := _make()
	m.new_five(true)
	m._on_popup("race_go")
	_solve(m)
	m._race_t0 -= int(float(m.race_opp["time"]) * 1000.0) + 300
	m.race_tick()
	check(m.popup.kind == "race_end" and not m.popup.good and m.race["five"] == 0 and m.money == 0, "соперник первый — подарка нет")
	check(m.popup.rows[0][1].contains("1"), "видно, сколько успел: %s" % m.popup.rows[0][1])
	m._relay_next()
	check_eq(m.relay["k"], 1, "после финиша дальше не пускаем")
	var r: int = m.race["r"]
	m.new_five(true)
	m._on_popup("race_go")
	_solve(m)
	m.open_menu()
	check(int(m.race["r"]) < r, "вышел посреди — поражение")
	m.new_race(true, true)
	check(not m.is_five() and m.relay.is_empty(), "обычная гонка после — обычная")
	m.queue_free()
	return ok()


func test_five_friend() -> bool:
	var m := _make()
	var msg: String = "вот " + Challenge.with_total(Challenge.encode(0, 777), 300.0)
	m.play_challenge(msg, true)
	check(m.is_five() and m.race_opp["kind"] == "friend" and absf(float(m.race_opp["time"]) - 300.0) < 0.3, "код друга открывает пять заказов")
	m._on_popup("race_go")
	_run_five(m)
	check_eq(m.popup.gift, "cup", "обогнал друга — подарок")
	m._on_popup("race_prize")
	m.play_challenge(msg, true)
	m._on_popup("race_go")
	_run_five(m)
	check_eq([m.popup.kind, m.race["five"]], ["race_end", 1], "за тот же код второй раз — без подарка")
	var UiFont: Font = m.menu.get_theme_default_font()
	for l in OrderTexts.LANGS:
		var u := OrderTexts.new(l)
		var a: String = u.ui("five_vs_bot", {"name": u.ui_list("race_bots")[7], "r": 2100, "t": "3:45.3"})
		check(UiFont.get_multiline_string_size(a, HORIZONTAL_ALIGNMENT_CENTER, 604.0, 28).y <= 5 * 40.0, "%s: окно старта — пять строк" % l)
		check(UiFont.get_multiline_string_size(u.ui("race_hint"), HORIZONTAL_ALIGNMENT_LEFT, 672.0, 22).y <= 2 * 32.0, "%s: подсказка — две строки" % l)
		for b in u.ui_list("race_bots"):
			check(UiFont.get_string_size(u.ui("five_row", {"k": 5, "name": b}), HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x <= 430.0, "%s: строка заказа" % l)
	m.queue_free()
	return ok()
