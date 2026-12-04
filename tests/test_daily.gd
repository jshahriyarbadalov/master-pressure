extends "res://tests/test_case.gd"

## Заказ дня (T-23).

const Daily = preload("res://game/logic/daily.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")


func test_dates() -> bool:
	check_eq(Daily.number(Daily.START), 1, "первый заказ дня — №1")
	check_eq(Daily.number("2027-01-01"), 32, "1 января — №32")
	check_eq(Daily.shift("2026-12-31", 1), "2027-01-01", "переход через год")
	check_eq(Daily.weekday("2026-12-07"), 1, "7 декабря 2026 — понедельник")
	check_eq(Daily.seed_for("2026-12-07"), 20261207, "seed — дата")
	return ok()


## Пак и генерация на месте дают один и тот же уровень: у всех игроков он одинаков.
func test_pack_matches_generation() -> bool:
	var pack: Dictionary = JsonIo.read(Daily.PACK)
	check(pack["levels"].size() >= 180, "в паке хотя бы полгода заказов")
	var key := "2026-12-07"  # понедельник, 5×5 — быстро
	var from_pack: Dictionary = Daily.level_for(key, pack)
	var fresh: Dictionary = Daily.generate(key)
	check_eq(from_pack["rows"], fresh["rows"], "клетки совпадают")
	check_eq(from_pack["rots"], fresh["rots"], "стартовые повороты совпадают")
	check_eq(from_pack["order"], JsonIo.ints(fresh["order"]), "заказ совпадает")
	for k in ["2026-12-01", "2027-03-15"]:
		var lv = PressureLevel.from_dict(Daily.level_for(k, pack))
		check(not lv.order.is_empty() and not Daily.level_for(k, pack)["winners"].is_empty(), "%s: заказ и решения есть" % k)
	return ok()


func test_streak() -> bool:
	var r := {"2026-12-01": {}, "2026-12-02": {}, "2026-12-03": {}}
	check_eq(Daily.streak(r, "2026-12-03"), 3, "три дня подряд, сегодня сыграно")
	check_eq(Daily.streak(r, "2026-12-04"), 3, "сегодня ещё не сыграно — серия не прервана")
	check_eq(Daily.streak(r, "2026-12-05"), 0, "пропущен день — серия сброшена")
	return ok()


func test_share_text() -> bool:
	var t = OrderTexts.new("ru")
	var txt := Daily.share_text(t, "2026-12-03", {"moves": 12, "min": 10, "bonus": true, "hint": false}, 5)
	check(txt.contains("№3") and txt.contains("12") and txt.contains("10"), "номер и повороты: " + txt)
	check(txt.contains("серия: 5") and txt.contains(Daily.STORE_URL), "серия и ссылка на игру")
	var txt2 := Daily.share_text(t, "2026-12-03", {"moves": 15, "min": 10, "bonus": false, "hint": true}, 1)
	check(txt2.contains("подсказкой") and not txt2.contains("серия"), "подсказка видна, серии из одного дня нет")
	return ok()


## Сыграть заказ дня через игру: оплата один раз, запись результата, «Поделиться», выход в меню.
func test_daily_in_game() -> bool:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(720, 1280)
	scene.save_path = "user://test_progress_daily.json"
	scene.set_lang("ru")
	scene.daily = {}
	scene.money = 1000
	var key := "2026-12-07"
	scene.play_daily(key)
	check_eq(scene.daily_key, key, "играется заказ дня")
	check_eq(scene.level.w, 5, "понедельник — поле 5×5")
	var used := 0
	while not scene.won and used < 40:
		scene.hint()
		used += 1
	check(scene.won, "заказ дня выполнен")
	check(scene.daily.has(key) and scene.daily[key]["hint"], "результат записан (с подсказкой)")
	check_eq(scene.btn_next.text, "Поделиться", "после победы — «Поделиться»")
	var txt: String = scene.share_daily()
	check(txt.contains("№7"), "текст для отправки: " + txt)
	scene.next_level()
	check(scene.daily_key == "" and scene.menu.visible, "«Дальше» из заказа дня — в меню")
	scene.queue_free()
	return ok()
