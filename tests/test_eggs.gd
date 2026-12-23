extends "res://tests/test_case.gd"

## Пасхалки (T-38). Спойлеры — docs/EASTER_EGGS.md.

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const Pieces = preload("res://game/logic/pieces.gd")
const Order = preload("res://game/logic/order.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")

## Буква «M», как её рисует вода (x, y).
const M := ["1,1", "1,2", "1,3", "1,4", "1,5", "1,6", "1,7", "2,1", "2,2", "2,3", "2,4", "3,4",
	"4,4", "4,3", "4,2", "4,1", "5,1", "5,2", "5,3", "5,4", "5,5", "5,6", "5,7"]


func _make() -> Control:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(720, 1280)
	scene.save_path = "user://test_progress_eggs.json"
	scene.settings["scenes"] = false  # сценки проверяет test_scenes.gd
	scene.set_lang("ru")
	scene.done = {}
	scene.daily = {}
	scene.money = 0
	scene.perfect = 0
	scene.gold = false
	scene.clock_hour = 12
	scene.load_pack(scene.levels, 0)
	return scene


## Любое решение секретного заказа — ровно буква «M» из воды.
func test_secret_level_draws_m() -> bool:
	var d: Dictionary = JsonIo.read("res://levels/secret/master.json")
	var lv = PressureLevel.from_dict(d)
	var sols: Array = Order.from_rots(lv, Order.decode_rots(d["winners"]))
	check(not sols.is_empty(), "решения есть")
	check(not PressureEval.evaluate(lv, lv.masks())["win"], "на старте не решено")
	for s in sols:
		var wet := []
		for i in lv.w * lv.h:
			if s["wet"][i] == 1 and Pieces.is_pipe(lv.kinds[i]):
				wet.append("%d,%d" % [i % lv.w, i / lv.w])
		wet.sort()
		var m := M.duplicate()
		m.sort()
		check_eq(wet, m, "вода — буква «M»")
	for l in OrderTexts.LANGS:
		check_eq(String(OrderTexts.new(l).client(lv.order)["theme"]), "garage", "%s: секретный клиент есть" % l)
	return ok()


## 7 касаний по заголовку «ДАВЛЕНИЕ» на главном экране открывают секретный заказ (T-63).
func test_gauge_taps_open_secret() -> bool:
	var m := _make()
	m.menu.open("home")
	check(m.menu.gauge_rect().size.x > 0, "заголовок на экране")
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	ev.position = m.menu.gauge_rect().get_center()
	for k in 6:
		m.menu._gui_input(ev)
	check(m.menu.visible and m.daily_key == "", "6 касаний — ещё ничего")
	m.menu._gui_input(ev)
	check_eq(m.daily_key, "secret:master", "7-е касание — секретный заказ")
	check(not m.menu.visible and m.level.w == 7 and m.level.h == 9, "открылся уровень 7×9")
	check(not m.is_daily(), "это не заказ дня: «Поделиться» не нужно")
	m.queue_free()
	return ok()


## Ночная смена: в 3 часа ночи клиент говорит особую реплику, оплата вдвое.
func test_night_shift() -> bool:
	var m := _make()
	m.clock_hour = 3
	m._refresh()
	check(m.card.said_l.text.contains("Три часа ночи"), "ночная реплика")
	check(m.card.data["night"], "штамп ночной смены")
	var pay := int(m.level.order["pay"])
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(m.levels[0]["winners"]))
	var plan: PackedByteArray = sols[0]["plan"]
	for i in m.level.w * m.level.h:
		var g := 0
		while m.level.is_rotatable(i) and m.level.rots[i] != plan[i] and g < 4:
			m.tap_cell(i)
			g += 1
	check(m.won, "заказ выполнен")
	check(m.money >= pay * 2, "оплата вдвое (%d при цене %d)" % [m.money, pay])
	m.queue_free()
	return ok()


## Золотые трубы: 10 заказов ровно за минимум касаний без подсказки.
func test_golden_pipes() -> bool:
	var m := _make()
	m.perfect = 9
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(m.levels[0]["winners"]))
	Order.recompute_moves(m.level, sols)
	var plan: PackedByteArray = sols[0]["plan"]
	for i in m.level.w * m.level.h:
		var g := 0
		while m.level.is_rotatable(i) and m.level.rots[i] != plan[i] and g < 4:
			m.tap_cell(i)
			g += 1
	check(m.won and m.moves == int(m.level.order["min_moves"]), "решено ровно за минимум")
	check_eq(m.perfect, 10, "десятый идеальный заказ")
	check(m.gold and m.owned.has("gold") and m.look["pipe"] == "gold", "золотые трубы получены и включены")
	m.look["pipe"] = "copper"
	m.apply_look()
	m.queue_free()
	return ok()



## Босс: заставка, «золотой вентиль» (+50 монет, один раз), награда за главу.
func test_boss_valve_and_chapter() -> bool:
	var m := _make()
	m.popup_delay = 0.0
	m.valves = []
	m.chapters_done = []
	m._boss_seen = {}
	m.menu.open("home")
	m.load_pack(m.levels, 9)
	check(m.level.order.has("boss"), "10-й заказ — босс")
	check(not m.popup.visible, "поверх главной окно босса не открывается (1.0.13)")
	m._on_play_requested(9)
	check(m.popup.visible and m.popup.kind == "boss", "заставка «БОСС-ЗАКАЗ»")
	m._on_popup("fix")
	m._drop_coach()  # после окна босса — подсказка про новое условие (1.0.14)
	check(m.card.data["boss"], "карточка босса (золотая рамка)")
	var v := int(m.level.order["valve"])
	check_eq(m.board.valve, v, "вентиль нарисован на поле")
	var money0: int = m.money
	check(m.tap_cell(v), "касание вентиля засчитано")
	check(m.money == money0 + 50 and m.valves.has(0) and m.board.valve == -1, "+50 монет, вентиль найден")
	check(not m.tap_cell(v), "второй раз — ничего")
	# глава: отметить 9 заказов и выиграть босса
	for i in 9:
		m.done[i] = 1
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(m.levels[9]["winners"]))
	var ok_sol = null
	for s in sols:
		if Order.check(m.level, m.level.order, PressureEval.evaluate(m.level, s["mask"]), 0)["hard_ok"]:
			ok_sol = s
			break
	var plan: PackedByteArray = ok_sol["plan"]
	var before: int = m.money
	for i in m.level.w * m.level.h:
		var g := 0
		while m.level.is_rotatable(i) and m.level.rots[i] != plan[i] and g < 4:
			m.tap_cell(i)
			g += 1
	check(m.won, "босс побеждён")
	check(m.chapters_done.has(0), "глава 1 закрыта")
	check(m.money >= before + int(m.level.order["pay"]) + 100, "оплата босса и +100 монет за главу")
	m.queue_free()
	return ok()
