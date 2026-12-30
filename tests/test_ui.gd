extends "res://tests/test_case.gd"

## Smoke-тест интерфейса headless: сцена создаётся, касание по клетке
## поворачивает участок, касание мимо/по неповорачиваемой ничего не делает.

const Pieces = preload("res://game/logic/pieces.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")


func _make() -> Control:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	load("res://game/logic/winter.gd").force = -1  # T-52: тесты не зависят от даты события
	scene.size = Vector2(720, 1280)
	# тесты начинают с чистого прогресса и не пишут в настоящий файл
	scene.save_path = "user://test_progress_ui.json"
	scene.done = {}
	scene.money = 0
	# тексты в тестах проверяются по-русски, независимо от языка машины
	scene.set_lang("ru")
	# и с первого заказа, а не с того, где остановился user://progress.json машины
	scene.load_pack(scene.levels, 0)
	if scene.menu != null:
		scene.menu.close()
	scene._layout()
	return scene


func test_tap_rotates() -> bool:
	var m := _make()
	var lv = m.level
	check(lv != null, "уровень загружен")
	var rotatable := -1
	var fixed := -1
	for i in lv.w * lv.h:
		if lv.is_rotatable(i) and rotatable < 0:
			rotatable = i
		if not lv.is_rotatable(i) and fixed < 0:
			fixed = i
	var before: int = lv.rots[rotatable]
	check(m.tap_cell(rotatable), "поворачиваемая клетка повернулась")
	check_eq(lv.rots[rotatable], (before + 1) & 3, "поворот на 90°")
	check(not m.tap_cell(fixed), "неповорачиваемая клетка не крутится")
	# касание через доску: центр клетки -> индекс клетки
	var b = m.board
	var r: Rect2 = b.cell_rect(rotatable)
	check_eq(b.cell_at(r.get_center()), rotatable, "попадание касанием в клетку")
	check_eq(b.cell_at(Vector2(-5, -5)), -1, "касание мимо поля")
	check(b.cell >= b.MIN_CELL or lv.w * b.MIN_CELL > b.size.x, "клетка не меньше 48 dp, если влезает")
	m.queue_free()
	return ok()


func test_layout_one_hand() -> bool:
	var m := _make()
	check(m.board.position.y >= 1280 / 3.0 - 1, "поле не выше нижних двух третей")
	check(m.board.position.y + m.board.size.y <= 1280, "поле на экране")
	m.queue_free()
	return ok()


func test_play_example_to_win() -> bool:
	var m := _make()
	var ex: Array = load_json("res://tests/fixtures/examples.json")
	var want := [[3], [2, 2], [4, 2]]
	for k in 3:
		m.load_pack([ex[k]["level"]], 0)
		var lv = m.level
		check(not m.won, "пример %d: старт не решён" % (k + 1))
		check(m.btn_next.disabled, "пример %d: «Дальше» выключена до победы" % (k + 1))
		# докрутить каждую клетку касаниями до решения
		for i in lv.w * lv.h:
			if not lv.is_rotatable(i):
				continue
			var guard := 0
			while lv.rots[i] != lv.solution[i] and guard < 4 and not m.won:
				m.tap_cell(i)
				guard += 1
		check(m.won, "пример %d: решён касаниями" % (k + 1))
		check_eq(str(m.result["taps"]), str(want[k]), "пример %d: напор на кранах как в документе" % (k + 1))
		check(not m.btn_next.disabled, "пример %d: «Дальше» включилась" % (k + 1))
		check(not m.tap_cell(0) or not lv.is_rotatable(0), "после победы поле не крутится")
	m.queue_free()
	return ok()


func test_undo_and_reset() -> bool:
	var m := _make()
	var lv = m.level
	var start: PackedByteArray = lv.rots.duplicate()
	var cells := []
	for i in lv.w * lv.h:
		if lv.is_rotatable(i):
			cells.append(i)
	m.tap_cell(cells[0])
	m.tap_cell(cells[1])
	m.undo()
	m.undo()
	check_eq(lv.rots, start, "два «Отменить» вернули старт")
	m.tap_cell(cells[0])
	m.reset()
	check_eq(lv.rots, start, "«Заново» вернуло старт")
	m.queue_free()
	return ok()


func test_pack_and_progress() -> bool:
	var m := _make()
	m.save_path = "user://test_progress.json"
	check_eq(m.levels.size(), load("res://game/logic/tour.gd").CITIES.back()["end"], "загружен пак: 10 глав Баку и все города тура")
	check_eq(m.boss_count(), m.levels.size() / 10, "золотой вентиль у каждого босса")
	# размеры не убывают; босс (каждый 10-й) может быть больше следующих заказов
	var last := 0
	for i in mini(m.levels.size(), 70):  # 71–100: поле уже максимальное, порядок задаёт кривую сложности (T-70)
		var d: Dictionary = m.levels[i]
		var a := int(d["w"]) * int(d["h"])
		if d["order"].has("boss"):
			check(a >= last, "заказ %d (босс): поле не меньше предыдущего" % (i + 1))
			continue
		# новая глава может начаться с поля чуть меньше — передышка после босса
		check(a >= last or i % 10 == 0, "заказ %d: поле не меньше предыдущего (%d < %d)" % [i + 1, a, last])
		last = a
	m.load_pack(m.levels, 0)
	var lv = m.level
	# решаем решением, которое выполняет заказ (задуманное генератором может нарушать условие клиента)
	var Order = load("res://game/logic/order.gd")
	var plan: PackedByteArray = PackedByteArray()
	for sl in Order.analyze(lv):
		var rr = PressureEval.evaluate(lv, sl["mask"])
		if Order.check(lv, lv.order, rr, 0)["done"]:
			plan = sl["plan"]
			break
	check(not plan.is_empty(), "у первого заказа есть решение под условием")
	for i in lv.w * lv.h:
		if lv.is_rotatable(i) and not plan.is_empty():
			var guard := 0
			while lv.rots[i] != plan[i] and guard < 4 and not m.won:
				m.tap_cell(i)
				guard += 1
	check(m.won, "первый уровень пака решается")
	m.next_level()
	check_eq(m.index, 1, "перешли на второй уровень")
	check_eq(m.load_progress(30), 1, "прогресс сохранён и читается")
	m.queue_free()
	return ok()


## Докрутить клетки касаниями до заданных поворотов.
func _tap_to(m, rots: PackedByteArray) -> void:
	var lv = m.level
	for i in lv.w * lv.h:
		if lv.is_rotatable(i):
			var guard := 0
			while lv.rots[i] != rots[i] and guard < 4 and not m.won:
				m.tap_cell(i)
				guard += 1


func test_order_screen_pay_and_bonus() -> bool:
	var Order = load("res://game/logic/order.gd")
	var m := _make()
	m.save_path = "user://test_progress_orders.json"
	m.money = 0
	m.load_pack(m.levels, 0)
	var lv = m.level
	check(not lv.order.is_empty(), "у уровня пака есть заказ")
	check(m.card.visible and m.card.said_l.text.contains("«"), "на карточке реплика клиента")
	var sols: Array = Order.analyze(lv)
	_tap_to(m, sols[0]["plan"])
	check(m.won, "заказ выполнен самым коротким решением")
	check(m.order_state["bonus_ok"], "бонус за минимум поворотов: %d ≤ %d" % [m.moves, int(lv.order["bonus"]["n"])])
	check_eq(m.money, roundi(int(lv.order["pay"]) * 1.5), "оплата с премией в кошельке")
	m.next_level()
	check_eq(m.money, roundi(int(lv.order["pay"]) * 1.5), "оплата не начислена повторно")
	# «Отменить» возвращает поворот
	var lv2 = m.level
	var cell := -1
	for i in lv2.w * lv2.h:
		if lv2.is_rotatable(i):
			cell = i
			break
	m.tap_cell(cell)
	m.tap_cell(cell)
	m.undo()
	check_eq(m.moves, 1, "отмена вернула поворот")
	m.queue_free()
	return ok()


func test_order_hard_condition_blocks_win() -> bool:
	var Order = load("res://game/logic/order.gd")
	var m := _make()
	m.save_path = "user://test_progress_orders.json"
	var idx := -1
	for k in m.levels.size():
		var o: Dictionary = m.levels[k].get("order", {})
		if o.has("hard") and o["hard"]["type"] == "no_leaks":
			idx = k
			break
	check(idx >= 0, "в паке есть заказ «без протечек»")
	if idx < 0:
		return ok()
	m.load_pack(m.levels, idx)
	var sols: Array = Order.analyze(m.level)
	var leaky := -1
	var clean := -1
	for k in sols.size():
		if int(sols[k]["leaks"]) > 0 and leaky < 0:
			leaky = k
		if int(sols[k]["leaks"]) == 0 and clean < 0:
			clean = k
	check(leaky >= 0 and clean >= 0, "есть решение с протечкой и без")
	_tap_to(m, sols[leaky]["plan"])
	check(m.result["win"], "напор в норме")
	check(not m.won, "но условие «без протечек» не выполнено — заказ не засчитан")
	check(m.card.said_l.text.contains("без протечек"), "игроку сказано, что не так")
	check(m.card.meas_l.text.begins_with("протечек") and not m.card.data["measure_ok"], "живой счётчик протечек красный")
	m.reset()
	_tap_to(m, sols[clean]["plan"])
	check(m.won, "без протечек — заказ выполнен")
	m.queue_free()
	return ok()


func test_rooms_change_every_level() -> bool:
	var m := _make()
	var prev := ""
	var clients := {}
	for k in m.levels.size():
		m.load_pack(m.levels, k)
		var near_boss: bool = m.level.order.has("boss") or (k > 0 and m.levels[k - 1]["order"].has("boss"))
		check(near_boss or m.board.room != prev, "уровень %d: помещение сменилось (%s)" % [k + 1, m.board.room])
		prev = m.board.room
		clients[int(m.level.order["client_id"]) % 30] = true
	check_eq(clients.size(), 30, "все 30 клиентов разные")
	m.queue_free()
	return ok()


func test_sounds_synthesized() -> bool:
	var Sfx = load("res://game/ui/sfx.gd")
	for n in ["rotate", "plink", "win", "coin", "undo", "fail"]:
		var st: AudioStreamWAV = Sfx.get_stream(n)
		check(st.data.size() > 1000, "звук %s не пустой" % n)
		check(st.get_length() < 1.0, "звук %s короткий: %.2f с" % [n, st.get_length()])
		var peak := 0
		for i in range(0, st.data.size(), 2):
			peak = maxi(peak, absi(st.data.decode_s16(i)))
		check(peak < 32767 and peak > 2000, "звук %s без перегруза и слышен (пик %d)" % [n, peak])
	return ok()


func test_rotation_animation_ends() -> bool:
	var m := _make()
	var lv = m.level
	var cell := -1
	for i in lv.w * lv.h:
		if lv.is_rotatable(i):
			cell = i
			break
	m.tap_cell(cell)
	check(m.board._rot_start.has(cell), "поворот анимируется")
	var BoardView = load("res://game/ui/board_view.gd")
	check(absf(BoardView.back_out(1.0) - 1.0) < 0.001, "пружинка заканчивается ровно в положении")
	var over := 0.0
	for k in 20:
		over = maxf(over, BoardView.back_out(k / 20.0))
	check(over > 1.0, "есть перелёт (пружинка)")
	m.queue_free()
	return ok()


func test_menu_flow() -> bool:
	var m := _make()
	var menu = m.menu
	menu.open("home")
	check(menu.visible, "меню открыто")
	# T-107: у новичка на главной только главное
	check_eq(menu.home_icons.map(func(b): return String(b.get_meta("caption", ""))), ["Код друга", "Заказы"], "новичок: код друга и заказы")
	check(menu._buttons.size() == 5 and menu.home_map == null, "и ничего лишнего: %d" % menu._buttons.size())
	for k in range(100, 110):  # десять сделанных заказов в другом городе: открыто всё
		m.done[k] = 1
	menu.open("home")
	# T-63: шестерёнка, заказ дня, карточка прогресса, «Продолжить», Мастерская, Вызов, Гонка, Заказы
	check_eq(menu._buttons.size(), 8, "на главном 8 элементов")
	var texts: Array = menu._buttons.map(func(b): return b.text)
	check(texts.any(func(t): return t.begins_with("Заказ дня №")), "есть плитка заказа дня")
	check(texts.has("Продолжить"), "есть «Продолжить» (T-51: без номера заказа)")
	var caps: Array = menu.home_icons.map(func(b): return String(b.get_meta("caption", "")))
	check_eq(caps, ["Мастерская", "Вызов", "Гонка", "Заказы"], "нижний ряд — квадратные иконки с подписями")
	m.done = {}
	# открыт только первый заказ
	menu.open("orders")
	check_eq(menu._tiles.size(), 11, "первая глава — «0 · Обучение» и 10 заказов")
	check_eq(menu._tile_idx[0], -1, "плитка 0 — обучение")
	check_eq(menu.chapter, 0, "открыта глава с текущим заказом")
	check(not menu._tiles[1].disabled and menu._tiles[2].disabled, "открыт только первый")
	for t in menu._tiles:
		check(t.size.x >= 96.0, "плитка ≥ 48 dp")
	# сыграть первый: после победы открывается второй, прогресс сохраняется
	menu.play_requested.emit(0)
	check(not menu.visible, "меню закрылось при выборе заказа")
	_solve(m)
	check(m.won, "заказ выполнен")
	check_eq(m.level_status(0) >= 1, true, "отмечен выполненным")
	check_eq(m.unlocked_count(), 2, "открылся следующий")
	var money_after: int = m.money
	m.load_pack(m.levels, 0)
	_solve(m)
	check_eq(m.money, money_after, "повтор заказа денег не даёт")
	m.queue_free()
	return ok()


func test_settings_and_left_hand() -> bool:
	var m := _make()
	m.menu.open("settings")
	var right_x: float = m.btn_menu.position.x
	m.menu._toggle("left_hand")
	check(m.settings["left_hand"], "левша включён")
	check(m.btn_menu.position.x > right_x, "для левши кнопки зеркальны (≡ справа)")
	m.menu._toggle("sound")
	check(not m.sound_on, "звук выключен")
	m.menu._toggle("vibration")
	check(not m.vibration_on, "вибрация выключена")
	check_eq(m.load_progress(m.levels.size()) >= 0, true, "настройки читаются")
	check(not m.settings["sound"] and m.settings["left_hand"], "настройки сохранились")
	# T-63: сброс — отдельное окно: «Сбросить прогресс» только открывает его, «Отмена» ничего не трогает
	m.done = {0: 1}
	m.money = 50
	m.menu.open("settings")
	var reset_btn = m.menu._buttons.filter(func(b): return b.text == "Сбросить прогресс")[0]
	reset_btn.pressed.emit()
	check_eq(m.menu.screen, "reset", "открылось окно подтверждения")
	check_eq(m.money, 50, "само окно ничего не сбрасывает")
	m.menu._buttons.filter(func(b): return b.text == "Отмена")[0].pressed.emit()
	check(m.menu.screen == "settings" and m.money == 50, "«Отмена» — назад в настройки, прогресс цел")
	m.menu.open("reset")
	m.menu._buttons.filter(func(b): return b.text == "Сбросить")[0].pressed.emit()
	check(m.money == 0 and m.done.is_empty(), "«Сбросить» — сбрасывает")
	m.queue_free()
	return ok()


func test_howto_first_launch() -> bool:
	var m := _make()
	m.settings["seen_howto"] = false
	m.menu.open("howto")
	check(m.menu.visible, "«Как играть» открыт")
	check_eq(m.menu._buttons.size(), 1, "одна кнопка «Понятно»")
	var b: Button = m.menu._buttons[0]
	check(b.position.y >= 1280 * 2.0 / 3.0 - 1 and b.size.y >= 84.0, "«Понятно» в нижней трети и ≥ 48 dp")
	b.pressed.emit()
	check(m.settings["seen_howto"], "отмечено как показанное")
	check(not m.menu.visible, "после первого показа сразу игра")
	check_eq(m.load_progress(m.levels.size()) >= 0, true, "прогресс читается")
	check(m.settings["seen_howto"], "отметка сохранилась в файл")
	# повторный показ из настроек возвращает в настройки
	m.menu.open("howto")
	m.menu._buttons[0].pressed.emit()
	check(m.menu.visible and m.menu.screen == "settings", "из настроек — обратно в настройки")
	m.queue_free()
	return ok()


## Заказ «не больше N труб» (баг с заказа 2 старого пака): напор в норме при лишних трубах,
## а игрок не видел почему. Теперь счётчик «труб 7/6» и реплика с числами.
func test_max_pipes_counter_shows_why() -> bool:
	var Order = load("res://game/logic/order.gd")
	var m := _make()
	m.save_path = "user://test_progress_orders.json"
	var first := -1
	for k in m.levels.size():
		var oo: Dictionary = m.levels[k].get("order", {})
		if oo.has("hard") and oo["hard"]["type"] == "max_pipes":
			first = k
			break
	check(first >= 0, "в паке есть заказ «не больше N труб»")
	m.load_pack(m.levels, maxi(0, first))
	var o: Dictionary = m.level.order
	check_eq(String(o["hard"]["type"]), "max_pipes", "у заказа условие на число труб")
	var n := int(o["hard"]["n"])
	var sols: Array = Order.analyze(m.level)
	var over := -1
	var fit := -1
	for k in sols.size():
		if int(sols[k]["pipes"]) > n and over < 0:
			over = k
		if int(sols[k]["pipes"]) <= n and fit < 0:
			fit = k
	check(over >= 0 and fit >= 0, "есть решение с лишними трубами и подходящее")
	if over < 0 or fit < 0:
		return ok()
	_tap_to(m, sols[over]["plan"])
	check(m.result["win"] and not m.won, "напор в норме, но заказ не засчитан")
	var want := "труб %d/%d" % [int(sols[over]["pipes"]), n]
	check_eq(m.card.meas_l.text, want, "счётчик на плашке условия")
	check(not m.card.data["measure_ok"], "плашка красная")
	check(m.card.said_l.text.contains("труб %d" % int(sols[over]["pipes"])), "реплика называет число труб")
	m.reset()
	_tap_to(m, sols[fit]["plan"])
	check(m.won, "уложились в %d труб — заказ выполнен" % n)
	check(m.card.data["measure_ok"], "плашка зелёная")
	m.queue_free()
	return ok()


## Решить текущий заказ решением, которое его выполняет.
func _solve(m) -> void:
	var Order = load("res://game/logic/order.gd")
	var lv = m.level
	for sl in Order.analyze(lv):
		if Order.check(lv, lv.order, PressureEval.evaluate(lv, sl["mask"]), 0)["done"]:
			_tap_to(m, sl["plan"])
			return


## Подсказка мастера (T-30): за 20 монет одна труба встаёт правильно; подсказками
## заказ всегда доводится до выполнения условия клиента, премии нет.
func test_hint_solves_order_without_bonus() -> bool:
	var m := _make()
	var k := -1
	for i in m.levels.size():
		if m.levels[i].get("order", {}).has("hard"):
			k = i
			break
	m.load_pack(m.levels, k)
	m.money = 0
	m._refresh()
	check(not m.btn_next.disabled, "без денег совет мастера доступен — он бесплатный (1.0.13)")
	check(not m.hint(), "без денег хода мастера нет")
	m.money = 1000
	m._refresh()
	check(not m.btn_next.disabled and m.btn_next.text.begins_with("Подсказка"), "кнопка «Подсказка» вместо «Дальше»")
	var used := 0
	while not m.won and used < 60:
		check(m.hint(), "подсказка %d сработала" % (used + 1))
		used += 1
	check(m.won, "подсказки довели заказ до выполнения (%d шт.)" % used)
	check(m.order_state["hard_ok"], "условие клиента выполнено")
	check(not m.order_state["bonus_ok"], "с подсказкой премии нет")
	check_eq(m.money, 1000 - 20 * used + int(m.level.order["pay"]), "списано 20 монет за подсказку, оплата без премии")
	check_eq(m.btn_next.text, "Дальше", "после выполнения — снова «Дальше»")
	check(m.card.bonus_l.text.contains("премии нет"), "на карточке видно, что премии не будет")
	m.queue_free()
	return ok()


## Мастерская (T-32): купить на заработанное, выбрать, сохранить.
func test_workshop() -> bool:
	var PixelArt = load("res://game/ui/pixel_art.gd")
	var m := _make()
	m.owned = ["copper", "blue"]
	m.look = {"pipe": "copper", "water": "blue"}
	m.money = 100
	m.menu.open("shop")
	for tab in [["pipe", 8], ["water", 9], ["board", 5]]:
		m.menu.open_shop_tab(tab[0])
		check_eq(m.menu._tiles.size(), tab[1], "товаров на вкладке " + tab[0])
		for t in m.menu._tiles:
			check(t.size.x >= 96.0, "плитка ≥ 48 dp")
	m.menu.open_shop_tab("pipe")
	check_eq(m.shop_tap("chrome"), "short", "на хром (300 монет) не хватает")
	check_eq(m.money, 100, "деньги не списаны")
	check_eq(m.shop_tap("pvc"), "bought", "пластик за 80 монет куплен")
	check_eq(m.money, 20, "списано 80 монет")
	check(PixelArt.pipe_mat == "pvc", "трубы стали пластиковыми")
	check_eq(m.shop_tap("copper"), "selected", "медь выбирается бесплатно")
	check_eq(m.shop_tap("pvc"), "selected", "купленное выбирается снова без оплаты")
	check_eq(m.money, 20, "повторный выбор денег не стоит")
	m.save_progress()
	m.owned = ["copper", "blue"]
	m.look = {"pipe": "copper", "water": "blue"}
	m._load_progress(m.levels.size())
	check(m.owned.has("pvc") and m.look["pipe"] == "pvc", "покупка и выбор сохранились")
	PixelArt.pipe(0b0110, "pvc")
	var a: Image = PixelArt._images["pipe_%d_pvc" % 0b0110]
	var b: Image = PixelArt._images["pipe_%d" % 0b0110]
	var diff := 0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y).a > 0.0 and not a.get_pixel(x, y).is_equal_approx(b.get_pixel(x, y)):
				diff += 1
	check(diff > 20, "текстура трубы перекрашена (%d пикселей)" % diff)
	m.look = {"pipe": "copper", "water": "blue"}
	m.apply_look()
	m.queue_free()
	return ok()


## Окно «Заказ выполнен!» (T-45): звёзды, оплата, «Ещё раз» / «Дальше».
func test_win_popup() -> bool:
	var Order = load("res://game/logic/order.gd")
	var m := _make()
	m.popup_delay = 0.0
	var sols: Array = Order.from_rots(m.level, Order.decode_rots(m.levels[0]["winners"]))
	Order.recompute_moves(m.level, sols)
	var plan: PackedByteArray = sols[0]["plan"]
	for i in m.level.w * m.level.h:
		var g := 0
		while m.level.is_rotatable(i) and m.level.rots[i] != plan[i] and g < 4:
			m.tap_cell(i)
			g += 1
	check(m.won and m.popup.visible and m.popup.kind == "win", "после победы — окно «Заказ выполнен!»")
	check_eq(m.popup.stars, 3, "ровно за минимум без подсказки — три звезды")
	check_eq(m.done[0], 3, "звёзды сохранены")
	check(m.popup.total > 0, "показана оплата")
	m._on_popup("again")
	check(not m.popup.visible and not m.won and m.moves == 0, "«Ещё раз» — тот же заказ сначала")
	for i in m.level.w * m.level.h:
		var g := 0
		while m.level.is_rotatable(i) and m.level.rots[i] != plan[i] and g < 4:
			m.tap_cell(i)
			g += 1
	check(m.popup.visible and m.popup.total == 0, "повтор — без оплаты")
	m._on_popup("next")
	check(not m.popup.visible and m.index == 1, "«Дальше» — следующий заказ")
	m.queue_free()
	return ok()


## Окно «Почти!»: вода дошла, но условие нарушено — объяснение и выход.
func test_almost_popup() -> bool:
	var Order = load("res://game/logic/order.gd")
	var m := _make()
	m.popup_delay = 0.0
	var k := -1
	for i in m.levels.size():
		var o: Dictionary = m.levels[i]["order"]
		if o.has("hard") and o["hard"]["type"] == "max_pipes":
			k = i
			break
	m.load_pack(m.levels, k)
	var bad := -1
	var sols: Array = Order.analyze(m.level)
	for s in sols:
		if int(s["pipes"]) > int(m.level.order["hard"]["n"]):
			bad = sols.find(s)
			break
	check(bad >= 0, "есть решение с лишними трубами")
	if bad < 0:
		return ok()
	var plan: PackedByteArray = sols[bad]["plan"]
	for i in m.level.w * m.level.h:
		var g := 0
		while m.level.is_rotatable(i) and m.level.rots[i] != plan[i] and g < 4:
			m.tap_cell(i)
			g += 1
	check(m.result["win"] and not m.won, "напор есть, заказ не засчитан")
	check(m.popup.visible and m.popup.kind == "almost", "окно «Почти!»")
	check(m.popup.line.contains("труб"), "объяснение с числами: " + m.popup.line)
	m._on_popup("fix")
	check(not m.popup.visible, "«Исправлю» закрывает окно")
	m.queue_free()
	return ok()


## 1.0.7: золотые монеты вместо «₼» — знак монеты в шрифте и во всех денежных надписях.
func test_gold_coins_in_ui() -> bool:
	var OrderTexts = load("res://game/logic/order_texts.gd")
	var coin: String = OrderTexts.COIN
	var m := _make()
	# CI запускает тесты без импорта ресурсов, шрифт проекта там не загружен, —
	# поэтому проверяем сам файл шрифта и строку fallback в настройках импорта.
	var cf := FontFile.new()
	check_eq(cf.load_dynamic_font("res://assets/fonts/coin.ttf"), OK, "шрифт монеты читается")
	check(cf.has_char(coin.unicode_at(0)), "в coin.ttf есть знак монеты U+E000")
	var imp := FileAccess.get_file_as_string("res://assets/fonts/NotoSans-SemiBold.ttf.import")
	var line := ""
	for l in imp.split("\n"):
		if l.begins_with("fallbacks="):
			line = l
	check(line.contains("res://assets/fonts/coin.ttf"), "coin.ttf — fallback основного шрифта: " + line)
	m.money = 120
	m._update_info()
	check(m.card.pay_l.text.ends_with(coin), "оплата на карточке: число и монета — " + m.card.pay_l.text)
	check(m.card.wallet_l.text.contains("120 " + coin), "кошелёк с монетой — " + m.card.wallet_l.text)
	check_eq(String(m.btn_next.get_meta("badge", "")), "", "совет бесплатный — ценника на «Подсказке» нет (1.0.13)")
	check_eq(m.btn_next.text, "Подсказка", "на кнопке крупно одно слово")
	m.ask_master()
	check(m.helper.btn_move.text.contains("20\u00a0" + coin), "цена хода — на кнопке мастера: " + m.helper.btn_move.text)
	m.close_helper()
	m.shop_tap("chrome")  # 300 — не хватает, всплывает подсказка
	check(m.toast.visible and m.toast.text.contains(coin), "«не хватает» с монетой — " + m.toast.text)
	var bad := []
	var stack: Array = [m]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var txt := ""
		if n is Label:
			txt = n.text
		elif n is Button:
			txt = n.text
		if txt.contains("₼") or txt.contains("{coin}"):
			bad.append(txt)
	check(bad.is_empty(), "нигде нет «₼» и «{coin}»: %s" % [bad])
	m.queue_free()
	return ok()


## 1.0.7: шире ассортимент Мастерской — у каждого товара есть название на 3 языках
## и палитра, а все плитки влезают на экран над кнопкой «Назад» и не налезают друг на друга.
func test_workshop_assortment() -> bool:
	var Shop = load("res://game/logic/shop.gd")
	var PixelArt = load("res://game/ui/pixel_art.gd")
	var OrderTexts = load("res://game/logic/order_texts.gd")
	var pipes := 0
	var waters := 0
	for it in Shop.ITEMS:
		var id: String = it[0]
		if it[1] == "pipe":
			pipes += 1
			check(PixelArt.MATERIALS.has(id), "палитра материала " + id)
		elif it[1] == "board":
			check(load("res://game/ui/game_theme.gd").BOARDS.has(id), "палитра фона " + id)
		else:
			waters += 1
			check(PixelArt.WATERS.has(id), "палитра воды " + id)
		for l in OrderTexts.LANGS:
			check(OrderTexts.new(l).data["ui"]["items"].has(id), "%s: название %s" % [l, id])
	check(pipes >= 8 and waters >= 8, "по 8 труб и цветов воды: %d и %d" % [pipes, waters])
	var m := _make()
	m.menu.open("shop")
	var view := Rect2(Vector2.ZERO, m.menu.size)
	for tab in Shop.KINDS:
		m.menu.open_shop_tab(tab)
		var back: Button = m.menu._buttons[m.menu._buttons.size() - 1]
		var rects := [m.menu._shop_preview_rect()]
		for t in m.menu._buttons.slice(0, Shop.KINDS.size()) + m.menu._tiles:
			var r := Rect2(t.position, t.size)
			check(view.encloses(r), "%s: плитка на экране: %s" % [tab, r])
			check(r.end.y < back.position.y, "%s: плитка выше кнопки «Назад»" % tab)
			for o in rects:
				check(not r.intersects(o), "%s: плитки не налезают" % tab)
			rects.append(r)
	m.queue_free()
	return ok()


## T-51 (1.0.8): кнопки в цветах игры, текст не доходит до краёв, «Продолжить» без номера.
func _text_fits(b: Button, UiStyle) -> bool:
	var fs := b.get_theme_font_size("font_size")
	var w := b.get_theme_font("font").get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	return fs >= UiStyle.MIN_FONT and w <= b.size.x - 2 * UiStyle.PAD_X


func test_buttons_game_style() -> bool:
	var UiStyle = load("res://game/ui/ui_style.gd")
	var Daily = load("res://game/logic/daily.gd")
	var m := _make()
	for lang in ["ru", "az", "tr", "en"]:
		m.set_lang(lang)
		m.daily[Daily.today_key()] = {"moves": 5, "min": 5, "bonus": true, "hint": false}  # длинная надпись «Заказ дня №… — готово · серия …»
		m.menu.open("home")
		var cont: Button = null
		for b in m.menu._buttons:
			check(_text_fits(b, UiStyle), "%s: «%s» не доходит до краёв (шрифт %d, ширина %d)" % [lang, b.text, b.get_theme_font_size("font_size"), int(b.size.x)])
			if b.text == m.texts.ui("btn_continue"):
				cont = b
		check(cont != null, "%s: на главной есть «Продолжить»" % lang)
		if cont != null:
			check(not cont.text.contains("·") and not cont.text.to_lower().contains("30"), "%s: без номера заказа — %s" % [lang, cont.text])
			# T-60: цвет кнопки — жидкость в стеклянной трубке (слой Liquid), фон стиля прозрачный
			var liq: Color = cont.get_meta("liquid", Color.BLACK)
			check(liq.is_equal_approx(Color(UiStyle.KIT["primary"][0])), "%s: «Продолжить» налита водой из палитры игры" % lang)
			check(cont.has_node("Liquid") and cont.get_node("Liquid").show_behind_parent, "%s: жидкость под текстом" % lang)
			check(cont.get_meta("live", false), "%s: вода в «Продолжить» живая" % lang)
		for b in [m.btn_menu, m.btn_undo, m.btn_reset, m.btn_next]:
			check(_text_fits(b, UiStyle), "%s: нижняя кнопка «%s» влезает" % [lang, b.text])
	m.set_lang("ru")
	m.queue_free()
	return ok()


## T-52: лёд — первое касание скалывает (ход, без поворота); «Отменить» замораживает, «Заново» тоже.
func _solve_by_taps(m, plan: PackedByteArray) -> void:
	for i in m.level.w * m.level.h:
		var g := 0
		while m.level.is_rotatable(i) and (m.level.rots[i] != plan[i]) and g < 6:
			m.tap_cell(i)
			g += 1


func test_ice_tap_undo_reset() -> bool:
	var m := _make()
	m.play_winter(0)
	var ice: Array = m.level.ice().duplicate()
	check(ice.size() >= 2, "в заказе есть лёд")
	var i: int = ice[0]
	var r0: int = m.level.rots[i]
	check(m.tap_cell(i), "касание по льду засчитано")
	check(not m.level.is_iced(i) and m.level.rots[i] == r0, "лёд сколот, труба не повернулась")
	check_eq(m.moves, 1, "это ход")
	m.tap_cell(i)
	check_eq(m.level.rots[i], (r0 + 1) & 3, "теперь труба крутится")
	m.undo()
	m.undo()
	check(m.level.is_iced(i) and m.level.rots[i] == r0 and m.moves == 0, "две отмены — снова лёд и ноль ходов")
	m.tap_cell(i)
	m.reset()
	check_eq(m.level.ice(), ice, "«Заново» возвращает лёд")
	m.queue_free()
	return ok()


## T-52: событие на главном, 7 заказов, оплата, «Дальше» и награда за все семь.
func test_winter_event_flow() -> bool:
	var Winter = load("res://game/logic/winter.gd")
	var Order = load("res://game/logic/order.gd")
	var m := _make()
	m.popup_delay = 0.0
	Winter.force = 1
	for k in range(100, 110):
		m.done[k] = 1
	m.menu.open("home")
	check_eq(m.menu._buttons.size(), 9, "на главном +1 плитка события")
	check(m.menu._buttons.any(func(b): return b.text.begins_with("Новый год")), "плитка «Новый год 0/7»")
	m.menu.open("winter_orders")
	check_eq(m.menu._tiles.size(), 7, "экран события: 7 заказов")
	for k in 7:
		m.play_winter(k)
		var sols: Array = Order.from_rots(m.level, Order.decode_rots(m.daily_level["winners"]))
		var plan := PackedByteArray()
		for s in sols:
			if Order._hard_ok_solution(m.level.order, s):
				plan = s["plan"]
				break
		var money0: int = m.money
		_solve_by_taps(m, plan)
		check(m.won, "заказ %d выполнен" % (k + 1))
		check(m.money > money0, "заказ %d оплачен" % (k + 1))
		check(m.daily.has(Winter.key(k)), "результат сохранён")
		if k < 6:
			check(m.popup.visible and m.popup._buttons.size() == 2, "в окне есть «Дальше»")
	check(m.owned.has("frost") and m.look["water"] == "frost", "все 7 — «Морозная» вода")
	m.menu.open("home")
	check(m.menu._buttons.any(func(b): return b.text == "Новый год\n7 / 7"), "счётчик 7/7")
	Winter.force = -1
	m.queue_free()
	return ok()


## T-63 (1.0.10): главный экран — выбранная владельцем раскладка на ru/az/en, с событием и без.
func test_home_layout() -> bool:
	var Winter = load("res://game/logic/winter.gd")
	var UiStyle = load("res://game/ui/ui_style.gd")
	var m := _make()
	for k in range(100, 110):
		m.done[k] = 1
	for ev in [-1, 1]:
		Winter.force = ev
		for lang in ["ru", "az", "tr", "en"]:
			m.set_lang(lang)
			m.menu.open("home")
			var menu = m.menu
			var view := Rect2(Vector2.ZERO, menu.size)
			var cont: Button = null
			for b in menu._buttons:
				check(view.encloses(Rect2(b.position, b.size)), "%s: «%s» на экране" % [lang, b.text])
				if b.text != "":
					check(_text_fits(b, UiStyle), "%s: «%s» не доходит до краёв" % [lang, b.text])
				if b.text == m.texts.ui("btn_continue"):
					cont = b
			check(cont != null and cont.position.y >= menu.size.y * 2.0 / 3.0, "%s: «Продолжить» внизу, под пальцем" % lang)
			if cont != null:
				for b in menu._buttons:
					if b != cont:
						check(b.size.x * b.size.y <= cont.size.x * cont.size.y, "%s: «Продолжить» — самая крупная" % lang)
			check(menu.home_gear != null and menu.home_gear.position.y < 120, "%s: шестерёнка сверху" % lang)
			check(menu.home_card != null and menu.home_card.position.y < cont.position.y, "%s: карточка тура над «Продолжить»" % lang)
			check(menu.home_card.position.y < menu.size.y * 0.45, "%s: плитки и карточка сразу под заголовком, как в макете" % lang)
			for ib in menu.home_icons:
				check(ib.position.y > cont.position.y and ib.size.y < cont.size.y, "%s: квадратные иконки под «Продолжить»" % lang)
			var tiles: Array = menu._buttons.filter(func(b): return b.position.y < menu.home_card.position.y and b != menu.home_gear)
			check_eq(tiles.size(), 2 if ev > 0 else 1, "%s: плиток %s" % [lang, "событие + заказ дня" if ev > 0 else "только заказ дня"])
			var rects := []
			for b in menu._buttons:
				var r := Rect2(b.position, b.size)
				for o in rects:
					check(not r.intersects(o), "%s: элементы не налезают" % lang)
				rects.append(r)
	menu_flow_home_nav(m)
	Winter.force = -1
	m.set_lang("ru")
	m.queue_free()
	return ok()


func menu_flow_home_nav(m) -> void:
	m.menu.open("home")
	m.menu.home_card.pressed.emit()
	check_eq(m.menu.screen, "tour", "карточка «Мировой тур» открывает карту тура (1.0.13)")
	m.menu.open("home")
	m.menu.home_gear.pressed.emit()
	check_eq(m.menu.screen, "settings", "шестерёнка открывает настройки")


## T-60 «Стекло и медь»: кнопки — стеклянные трубки, цвет в жидкости под текстом.
func test_glass_buttons() -> bool:
	var m := _make()
	m.menu.open("home")
	for b in m.menu._buttons:
		if not b.has_meta("hl"):
			continue
		check(b.has_node("Liquid"), "«%s»: есть слой жидкости" % b.text)
		if b.has_node("Liquid"):
			var layer: Control = b.get_node("Liquid")
			check(layer.show_behind_parent, "«%s»: жидкость под текстом" % b.text)
			check(layer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "«%s»: слой не ловит касания" % b.text)
		check(b.get_theme_stylebox("normal").bg_color.a < 0.01, "«%s»: фон стиля прозрачный — видно стекло" % b.text)
	check(m.menu.home_card.get_meta("empty_glass", false), "карточка тура — пустое стекло, прогресс в трубке")
	m.queue_free()
	return ok()


## T-60: вода заливает трубы волной — от высокого напора к низкому, сухие клетки — 0.
func test_fill_wave() -> bool:
	var GlassPipe = load("res://game/ui/glass_pipe.gd")
	var w: Dictionary = GlassPipe.widths(100.0)
	check(w["out"] > w["glass"] and w["glass"] > w["water"] and w["water"] > w["streak"], "толщины: контур > стекло > вода > блик")
	var m := _make()
	var lv = m.level
	for i in lv.w * lv.h:  # собрать решение — вода по всей сети
		if lv.is_rotatable(i):
			lv.rots[i] = lv.solution[i]
	m._refresh()
	var bv = m.board
	bv.set_result({})
	bv.set_result(m.result)
	var r: Dictionary = m.result
	var wet := []
	for i in m.level.w * m.level.h:
		if r["wet"][i] == 1:
			wet.append(i)
		else:
			check_eq(bv.wet_amount(i), 0.0, "сухая клетка %d не залита" % i)
	check(wet.size() >= 2, "в первом заказе есть мокрые клетки")
	for a in wet:
		for b in wet:
			if int(r["cell_p"][a]) > int(r["cell_p"][b]) and int(r["cell_p"][b]) >= 0:
				check(float(bv._wet_since[a]) <= float(bv._wet_since[b]), "клетка %d (напор выше) заливается не позже %d" % [a, b])
	var top: int = wet[0]
	for i in wet:
		if int(r["cell_p"][i]) > int(r["cell_p"][top]):
			top = i
	check(bv.wet_amount(top) < 1.0, "сразу после хода вода ещё течёт")
	bv._wet_since[top] = bv.now() - 1.0
	check_eq(bv.wet_amount(top), 1.0, "через секунду клетка залита полностью")
	m.queue_free()
	return ok()


## Нижние кнопки поля: иконка с контуром ниже блика, подпись крупная.
func test_bar_buttons() -> bool:
	var m := _make()
	for b in [m.btn_menu, m.btn_undo, m.btn_reset, m.btn_next]:
		var ic: Texture2D = b.get_meta("top_icon", null)
		check(ic != null and ic.get_width() > 36, "«%s»: иконка с контуром" % b.text)
		check(b.get_combined_minimum_size().y <= m.BAR_H - m.PAD * 2 + 0.5, "«%s»: кнопка не выше полосы (не вылезает за экран): %s" % [b.text, b.get_combined_minimum_size()])
		check(int(b.get_meta("fit_base", 0)) == m.BAR_FONT, "«%s»: подпись крупнее прежних 17" % b.text)
	m.money = 0
	m._update_next_button()
	check(not m.btn_next.disabled, "денег нет — «Подсказка» всё равно работает: первый уровень бесплатный")
	m.queue_free()
	return ok()


## Мелкие правки: «в 1 месте», окно открытое до раскладки, высота окна по содержимому.
func test_small_polish() -> bool:
	var m := _make()
	m.set_lang("ru")
	var one: String = m.texts.fail_text({"type": "no_leaks", "value": 1, "n": 0})
	check(one.contains("в 1 месте") and not one.contains("местах"), "ru: «в 1 месте» — " + one)
	check(m.texts.fail_text({"type": "no_leaks", "value": 3, "n": 0}).contains("в 3 местах"), "ru: «в 3 местах»")
	check(m.texts.fail_text({"type": "no_leaks", "value": 11, "n": 0}).contains("в 11 местах"), "ru: «в 11 местах»")
	m.set_lang("en")
	check(m.texts.fail_text({"type": "no_leaks", "value": 1, "n": 0}).contains("in 1 place "), "en: «1 place»")
	m.set_lang("ru")
	var p = m.popup
	var real: Vector2 = p.size
	p.size = Vector2.ZERO  # как при победе до раскладки экрана
	p.open("win", {"title": "t", "line": "l", "stars": 3, "rows": [["a", 1]], "total": 1}, [["A", "again", "normal"], ["B", "next", "primary"]])
	p.size = real
	p.ensure_layout()  # то же делает _draw в первом кадре
	for b in p._buttons:
		check(Rect2(Vector2.ZERO, real).encloses(b.get_rect()), "кнопка окна на экране: %s" % b.get_rect())
		check(p.panel_rect().encloses(b.get_rect()), "кнопка внутри панели")
	var h_pay: float = p.panel_rect().size.y
	p.open("win", {"title": "t", "line": "l", "stars": 3, "rows": [["a", "b"]], "total": 0}, [["A", "again", "normal"]])
	check(p.panel_rect().size.y < h_pay, "повтор без оплаты — окно ниже, без пустоты")
	m.queue_free()
	return ok()


## T-69: экран заказов — трубопровод: змейка по 3, босс широкой плиткой в конце,
## вода до плитки после последнего выполненного, свайп листает главы и не открывает заказ.
func test_orders_pipeline() -> bool:
	var m := _make()
	var menu = m.menu
	m.settings["seen_howto"] = true
	m.done = {0: 3, 1: 2, 2: 1}
	menu.chapter = 0
	menu.open("orders")
	var r := func(k: int) -> Rect2: return Rect2(menu._tiles[k].position, menu._tiles[k].size)
	# 0,1,2 — первый ряд слева направо; 3 — под 2 (змейка), 4 — левее 3
	check(r.call(1).position.x > r.call(0).position.x and r.call(2).position.x > r.call(1).position.x, "первый ряд слева направо")
	check(is_equal_approx(r.call(3).position.x, r.call(2).position.x) and r.call(3).position.y > r.call(2).position.y, "заказ 3 под заказом 2")
	check(r.call(4).position.x < r.call(3).position.x, "второй ряд справа налево")
	var boss: Rect2 = r.call(menu._tiles.size() - 1)
	check(boss.size.x > boss.size.y * 2.0, "босс — широкая плитка в конце трубы")
	for k in menu._tiles.size():
		check(Rect2(Vector2.ZERO, menu.size).encloses(r.call(k)), "плитка %d на экране" % k)
		check(r.call(k).end.y < menu.size.y - 14.0 - 88.0 - 40.0, "плитка %d выше кнопок и капель" % k)
	check_eq(menu.wet_segments(), 4, "вода: обучение, 1, 2, 3 выполнены — 4 мокрые трубы")
	m.done.erase(1)
	check_eq(menu.wet_segments(), 2, "заказ 2 не выполнен — вода доходит до него и стоит")
	menu.swipe_chapter(1)
	check_eq(menu.chapter, 1, "свайп влево — следующая глава")
	check_eq(menu._tile_idx[0], 10, "во второй главе первая плитка — заказ 11")
	menu.swipe_chapter(-1)
	menu.swipe_chapter(-1)
	check_eq(menu.chapter, 0, "дальше первой главы не листается")
	check(not menu.chapter_complete(0), "глава 1 не закрыта")
	m.queue_free()
	return ok()


## Вырез камеры: меню и карточка заказа опускаются на безопасный отступ, низ на месте.
func test_safe_top() -> bool:
	var m := _make()
	check_eq(m.safe_top(), 0.0, "на компьютере и в тестах отступа нет")
	var bar_y: float = m.btn_menu.position.y
	m.force_safe_top = 56.0
	m._layout()
	check_eq(m.menu.position.y, 56.0, "меню под камерой")
	check_eq(m.card.position.y, 56.0, "карточка заказа под камерой")
	check(m.info.position.y >= 56.0, "строка сведений под камерой")
	check_eq(m.btn_menu.position.y, bar_y, "нижняя полоса на месте")
	check(m.board.position.y >= m.card.position.y + m.card.size.y, "поле не залезает на карточку")
	m.force_safe_top = -1.0
	m.queue_free()
	return ok()
