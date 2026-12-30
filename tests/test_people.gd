extends "res://tests/test_case.gd"

## T-100 (1.1.0): живые соперники — таблица недели в Play Games и результат друга в коде вызова.

const Week = preload("res://game/logic/week.gd")
const Challenge = preload("res://game/logic/challenge.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const Order = preload("res://game/logic/order.gd")
const PlayGames = preload("res://game/ui/play_games.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const SAVE := "user://test_progress_people.json"


class FakeApi extends RefCounted:
	signal userAuthenticated(ok)
	signal gameLoaded(json)
	var log := []
	func initialize() -> void: pass
	func isAuthenticated() -> void: pass
	func signIn() -> void: log.append("signIn")
	func unlockAchievement(_id: String) -> void: pass
	func loadGame(_n: String, _c: bool) -> void: pass
	func saveGame(_a, _b, _c, _d, _e) -> void: pass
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
	m.daily = {}
	m.week = {}
	m.friend_day = {}
	m.menu.close()
	m.popup.close()
	m.coach.hide_coach()
	return m


func _solve(m: Control) -> void:
	var d: Dictionary = m._cur_dict()
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(d["winners"]))
	for guard in 200:
		var h: Dictionary = Order.hint(m.level, m.level.order, sols, m.result["wet"])
		if m.won or h.is_empty():
			return
		m.tap_cell(h["cell"])


func test_week_math() -> bool:
	# 2026-12-27 — воскресенье; граница — 07:00 UTC (полночь UTC−7)
	var edge := int(Time.get_unix_time_from_datetime_string("2026-12-27T07:00:00"))
	check_eq(Week.id_at(edge) - Week.id_at(edge - 1), 1, "неделя сменяется в воскресенье, 00:00 UTC−7")
	check_eq(Week.id_at(edge), Week.id_at(edge + Week.LEN - 1), "и длится семь дней")
	var w := Week.add({}, 5, 20)
	w = Week.add(w, 5, 10)
	check_eq([Week.points(w, 5), Week.points(w, 6)], [30, 0], "новая неделя — с нуля")
	check_eq(Week.add(w, 6, 10), {"id": 6, "pts": 10}, "прошлые очки не переносятся")
	check_eq([Week.for_order(0, 3, false), Week.for_order(2, 3, false), Week.for_order(3, 3, false), Week.for_order(0, 2, true)], [30, 10, 0, 40], "очки только за новые звёзды")
	check_eq(Week.merge({"id": 5, "pts": 30}, {"id": 6, "pts": 10})["id"], 6, "облако: новее неделя")
	check_eq(CloudMerge.merge({"done": {}, "week": {"id": 5, "pts": 30}}, {"done": {}, "week": {"id": 5, "pts": 50}})["week"]["pts"], 50, "та же неделя — больше очков")
	return ok()


func test_points_in_game() -> bool:
	var m := _make()
	m.load_pack(m.levels, 1)
	_solve(m)
	var got := Week.points(m.week, Week.now_id())
	check_eq(got, m.last_stars * 10, "очки за звёзды")
	m.reset()
	_solve(m)
	check_eq(Week.points(m.week, Week.now_id()), got, "повтор очков не даёт")
	m.play_daily("2026-12-03")
	_solve(m)
	check(Week.points(m.week, Week.now_id()) > got, "заказ дня — даёт")
	var after := Week.points(m.week, Week.now_id())
	m.new_challenge(true)
	_solve(m)
	check_eq(Week.points(m.week, Week.now_id()), after, "свой вызов — нет: их можно создавать без конца")
	m.queue_free()
	return ok()


func test_board() -> bool:
	var pg = PlayGames.new()
	tree.root.add_child(pg)
	var api := FakeApi.new()
	var st := {"done": {}, "week": {"id": Week.now_id(), "pts": 40}}
	pg.state = func(): return st
	pg.start(api, {"game_id": "1", "leaderboards": {"week": ""}})
	check(not pg.has_week_board(), "номера таблицы нет — её не показываем")
	pg._boards = {"week": "W"}
	pg.show_week()
	check_eq(api.log, ["signIn"], "не вошёл — предлагаем войти")
	pg._on_auth(true)
	check(api.log.has("score W 40"), "вошёл — очки ушли")
	pg.progress_saved()
	check_eq(api.log.count("score W 40"), 1, "те же очки второй раз не шлём")
	st["week"] = Week.add(st["week"], Week.now_id(), 20)
	pg.progress_saved()
	check(api.log.has("score W 60"), "новые — шлём")
	st["week"] = {"id": Week.now_id() - 1, "pts": 500}
	pg.progress_saved()
	check(not api.log.has("score W 500"), "прошлую неделю не шлём")
	pg.show_week()
	check_eq(api.log.back(), "show W 1", "таблица за неделю")
	pg.queue_free()
	return ok()


func test_code_with_result() -> bool:
	var code := Challenge.encode(1, 123456)
	var full := Challenge.with_result(code, 12)
	check_eq(Challenge.parse(full), {"code": code, "moves": 12}, "код с результатом")
	check_eq(Challenge.parse(code), {"code": code, "moves": 0}, "старый код без результата")
	check_eq(Challenge.parse(full.replace("-12", "-11"))["moves"], 0, "исправленный результат не принимаем")
	check_eq(Challenge.parse("PP-0000000-12A"), {}, "опечатка в коде")
	check_eq(Challenge.parse("привет"), {}, "не код")
	for l in OrderTexts.LANGS:
		var msg: String = OrderTexts.new(l).ui("challenge_share", {"code": full, "m": 12, "min": 9}) + "\nhttps://play.google.com/x"
		check_eq(Challenge.parse(msg), {"code": code, "moves": 12}, "%s: сообщение друга целиком" % l)
	return ok()


func test_friend_race() -> bool:
	var m := _make()
	var code := Challenge.encode(0, 4242)
	m.play_challenge(code, true)
	var least := int(m.level.order["min_moves"])
	check_eq(m.rival, 0, "без результата друга — обычный вызов")
	m.play_challenge(Challenge.with_result(code, least + 4), true)
	check_eq([m.rival, m.card.bonus_l.text], [least + 4, m.texts.ui("friend_row")], "друг — соперник")
	_solve(m)
	check(m.won and m.order_state["bonus_ok"] and m.parts == 1, "обогнал друга — деталь")
	check(m.popup.rows.any(func(r): return r[0] == m.texts.ui("friend_beat_row")), "счёт с другом в окне")
	check(m.share_challenge().contains(Challenge.with_result(code, m.moves)), "отвечаешь своим результатом")
	m.play_challenge(Challenge.with_result(code, least + 9), true)
	_solve(m)
	check_eq(m.parts, 1, "за тот же код второй детали нет")
	for k in 5:
		var c := Challenge.encode(0, 5000 + k)
		m.play_challenge(c, true)
		m.play_challenge(Challenge.with_result(c, int(m.level.order["min_moves"])), true)
		check_eq(int(m.level.order["bonus"]["n"]), int(m.level.order["min_moves"]), "друг прошёл идеально — повторить тоже победа")
		_solve(m)
	check_eq(m.parts, m.FRIEND_PARTS, "не больше %d деталей в день" % m.FRIEND_PARTS)
	m.queue_free()
	return ok()


func test_screen() -> bool:
	var m := _make()
	m.menu.open("challenge")
	var n: int = m.menu._buttons.size()
	var api := FakeApi.new()
	m.pgs.start(api, {"game_id": "1", "leaderboards": {"week": "W"}})
	m.pgs.signed_in = true
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		m.menu.open("challenge")
		check_eq(m.menu._buttons.size(), n + 1, "%s: кнопка таблицы" % l)
		var tb: Button = m.menu._buttons.back()
		check(tb.position.y > 440, "%s: не налезает на очки: %.0f" % [l, tb.position.y])
	m.menu._buttons.back().pressed.emit()
	check_eq(api.log.back(), "show W 1", "открывает таблицу")
	m.queue_free()
	return ok()
