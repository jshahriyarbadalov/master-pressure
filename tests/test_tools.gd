extends "res://tests/test_case.gd"

## T-98 (1.1.0): детали за победу над Рауфом, переносной насос и горелка.

const Tools = preload("res://game/logic/tools.gd")
const Order = preload("res://game/logic/order.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const SAVE := "user://test_progress_tools.json"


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
	m.parts = 0
	m.tools = Tools.empty()
	m.seen_coach = []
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


func test_parts_for_beating_rival() -> bool:
	var m := _make(1)
	_solve(m)
	check(m.won and m.parts == 1, "обошёл Рауфа — деталь")
	check(m.popup.rows.any(func(r): return r[0] == m.texts.ui("row_part")), "она видна в окне победы")
	m.reset()
	_solve(m)
	check_eq(m.parts, 1, "за повтор — нет")
	m.load_pack(m.levels, 9)
	_solve(m)
	check_eq(m.parts, 3, "за босса — две")
	m.done[2] = 1
	m.load_pack(m.levels, 2)
	_solve(m)
	check_eq(m.parts, 4, "переиграл проигранный заказ и обошёл — деталь тоже твоя")
	m.queue_free()
	return ok()


func test_craft_and_buy() -> bool:
	var m := _make(1)
	check(not m.btn_tool.visible, "про инструменты ещё не знает — кнопки нет")
	check(not m.get_tool("pump", false) and not m.get_tool("pump", true), "не из чего и не на что")
	m.parts = 5
	check(m.can_craft() and m.get_tool("pump", false) and m.parts == 0 and m.tools["pump"] == 1, "собрал насос")
	m.money = 130
	check(m.get_tool("torch", true) and m.money == 10 and m.tools["torch"] == 1, "купил горелку")
	check(m.btn_tool.visible, "появился ящик")
	for b in [m.btn_menu, m.btn_undo, m.btn_reset, m.btn_tool, m.btn_next]:
		check(b.position.x >= 0 and b.position.x + b.size.x <= 720.5, "кнопка «%s» на экране" % b.text)
	var d: Dictionary = m.save_dict()
	m.parts = 7
	m.tools = Tools.empty()
	m._apply_save(JSON.parse_string(JSON.stringify(d)))
	check_eq([m.parts, m.tools], [0, {"pump": 1, "torch": 1}], "сохраняется")
	m.queue_free()
	return ok()


func test_pump_on_board() -> bool:
	var m := _make(35)
	m.tools = {"pump": 2, "torch": 0}
	m._refresh()
	m.open_tools()
	check_eq(m.placing, "pump", "один вид — сразу выбираем место")
	var spots: Array = m.board.targets.duplicate()
	check(not spots.is_empty(), "места подсвечены")
	var miss := range(m.level.w * m.level.h).filter(func(i): return m.level.is_rotatable(i) and not spots.has(i))
	var rot0: int = m.level.rots[miss[0]]
	m.tap_cell(miss[0])
	check(m.placing == "" and m.tool_used.is_empty() and m.level.rots[miss[0]] == rot0 and m.moves == 0, "мимо — отмена, труба не крутится")
	m.open_tools()
	m.tap_cell(spots[0])
	check(m.level.is_pump(spots[0]) and m.moves == 0, "насос стоит, ход не потрачен")
	check(m.usable_tools().is_empty() and m.btn_tool.disabled, "второй в этот заказ нельзя")
	check_eq(m.tools["pump"], 2, "пока заказ не решён, инструмент не потрачен")
	m.reset()
	check(m.level.is_pump(spots[0]), "«Заново» насос не убирает")
	m.load_pack(m.levels, 35)
	check(not m.level.is_pump(spots[0]) and m.tools["pump"] == 2, "ушёл, не решив, — насос вернулся")
	m.open_tools()
	m.tap_cell(spots[0])
	_solve(m)
	check(m.won and m.tools["pump"] == 1, "решил — потрачен один")
	check(m.last_stars <= 2, "третья звезда — только без инструментов")
	m._on_popup("again")
	check(not m.level.is_pump(spots[0]) and m.tool_used.is_empty(), "«Ещё раз» — поле как в начале")
	m.queue_free()
	return ok()


## T-103: инструменты кончились — ящик не пропадает, купить можно прямо на заказе.
func test_buy_on_order() -> bool:
	var m := _make(60)
	m.seen_coach = ["rival", "bonus", "max_pipes", "max_tees", "no_leaks", "tap_min", "pump"]
	m._refresh()
	check(not m.btn_tool.visible, "про инструменты ещё не знает — кнопки нет")
	m.parts = 3
	m._refresh()
	check(m.btn_tool.visible and not m.btn_tool.disabled and m.btn_tool.get_meta("badge") == "+", "деталей хватило на первый — появился ящик")
	m._contextual_coach()
	check(m.seen_coach.has("tool"), "и подсказка про него")
	m.coach.hide_coach()
	m.parts = 0
	m.money = 150
	m._refresh()
	check(m.btn_tool.visible, "кончились — кнопка остаётся")
	m.open_tools()
	check_eq([m.popup.kind, m.popup.items.size(), m.popup._buttons.size()], ["tools", 2, 5], "два инструмента, у каждого «купить» и «собрать», и «Закрыть»")
	m._on_popup("buy_pump")
	check(m.popup.visible and m.popup.bad and m.popup.line.contains("50") and m.money == 150, "не хватает 50 — окно говорит, где взять")
	m._on_popup("craft_pump")
	check(m.popup.bad and m.popup.line.contains("5"), "и про детали")
	m._on_popup("buy_torch")
	check(not m.popup.visible and m.placing == "torch" and m.money == 30 and m.tools["torch"] == 1, "купил горелку — сразу выбирает место")
	m.tap_cell(m.board.targets[0])
	check(m.btn_tool.disabled, "второй в этот заказ нельзя")
	m.load_pack(m.levels, 60)
	m.open_tools()
	check_eq(m.popup._buttons.map(func(b): return b.text), [OrderTexts.money(200), m.texts.ui("tool_make", {"n": 5}), m.texts.ui("tool_take"), m.texts.ui("btn_close")], "что есть — «Взять», чего нет — купить")
	m._on_popup("close")
	check(not m.popup.visible and m.placing == "", "закрыл — ничего не случилось")
	m.load_pack(m.levels, 1)  # льда нет — горелке нечего делать
	m.open_tools()
	check_eq(m.popup.items.size(), 1, "предлагаем только то, что здесь поможет")
	m.queue_free()
	return ok()


func test_box_window_fits() -> bool:
	var m := _make(60)
	var UiStyle = load("res://game/ui/ui_style.gd")
	var font: Font = m.get_theme_default_font()
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		m.money = 0
		m.parts = 0
		m.tools = Tools.empty()
		m._tools_popup(Tools.KINDS, m.texts.ui("tool_short", {"n": 200}), true)
		var pr: Rect2 = m.popup.panel_rect()
		var seen := []
		for b in m.popup._buttons:
			var r := Rect2(b.position, b.size)
			check(pr.encloses(r), "%s: «%s» в окне" % [l, b.text])
			for o in seen:
				check(not r.intersects(o), "%s: «%s» не налезает" % [l, b.text])
			seen.append(r)
			check(font.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x <= b.size.x - 2 * UiStyle.PAD_X, "%s: «%s» читается" % [l, b.text])
		for t in ["tools_pick", "tool_short", "tool_short_parts"]:
			check(font.get_multiline_string_size(m.texts.ui(t, {"n": 200}), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 60, 23).y <= 2 * 33.0, "%s: %s — две строки" % [l, t])
	m.queue_free()
	return ok()


## Насос только помогает: ни одно готовое решение от него не ломается.
func test_pump_never_hurts() -> bool:
	var levels: Array = JsonIo.read("res://levels/packs/proto.json")["levels"]
	for i in [5, 20, 47, 63, 88, 104]:
		var lv = PressureLevel.from_dict(levels[i])
		var sols: Array = Order.from_rots(lv, Order.decode_rots(levels[i]["winners"]))
		for c in Tools.targets(lv, "pump"):
			var up = lv.clone()
			Tools.use(up, "pump", c)
			for s in sols:
				check(PressureEval.evaluate(up, s["mask"])["win"], "заказ %d, клетка %d: решение осталось решением" % [i + 1, c])
	return ok()


func test_torch() -> bool:
	var i := 60
	var m := _make(i)
	m.tools = {"pump": 1, "torch": 1}
	m._refresh()
	m.open_tools()
	check(m.popup.visible and m.popup.kind == "tools", "есть выбор — окно")
	m._on_popup("tool_torch")
	check_eq(m.placing, "torch", "взял горелку")
	var ice: Array = m.level.ice().duplicate()
	check_eq(m.board.targets, ice, "светятся трубы во льду")
	m.tap_cell(ice[0])
	check(not m.level.is_iced(ice[0]) and m.moves == 0, "лёд растаял, ход не потрачен")
	m.reset()
	check(not m.level.is_iced(ice[0]) and m.level.ice().size() == ice.size() - 1, "«Заново» его не возвращает")
	m.queue_free()
	return ok()


func test_not_in_daily() -> bool:
	var m := _make(1)
	m.tools = {"pump": 1, "torch": 1}
	m.play_daily("2026-12-03")
	check(not m.btn_tool.visible and m.usable_tools().is_empty(), "заказ дня у всех одинаковый — без инструментов")
	m.queue_free()
	return ok()


## Кто играл до 1.1.0, получает детали за прежние победы; облако складывается по большему.
func test_old_save_and_cloud() -> bool:
	var m := _make(1)
	m._apply_save({"done": {"0": 2, "1": 3, "2": 1, "3": 2}, "money": 10})
	check_eq(m.parts, 3, "деталь за каждую прежнюю премию")
	var many := {}
	for k in 60:
		many[str(k)] = 2
	m._apply_save({"done": many})
	check_eq(m.parts, Tools.BACKFILL, "но не больше %d" % Tools.BACKFILL)
	var out := CloudMerge.merge({"done": {}, "parts": 1, "tools": {"pump": 0, "torch": 2}}, {"done": {}, "parts": 4, "tools": {"pump": 1}})
	check_eq([out["parts"], out["tools"]], [4, {"pump": 1, "torch": 2}], "облако")
	check(not CloudMerge.merge({"done": {}}, {"done": {}}).has("parts"), "старые сохранения не портит")
	m.queue_free()
	return ok()


func test_workshop_tab() -> bool:
	var m := _make(1)
	m.parts = 4
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		m.menu._open_shop()
		check_eq(m.menu.shop_tab, "tool", "деталей хватает — сразу инструменты")
		var back: Button = m.menu._buttons.back()
		var font: Font = m.menu.get_theme_default_font()
		for b in m.menu._buttons:
			check(Rect2(Vector2.ZERO, m.menu.size).encloses(Rect2(b.position, b.size)), "%s: «%s» на экране" % [l, b.text])
			if b != back:
				check(b.position.y + b.size.y < back.position.y, "%s: «%s» выше «Назад»" % [l, b.text])
		for k in Tools.KINDS:
			var r: Rect2 = m.menu.tool_rects[k]
			var room := r.size.y - 112.0 - 60.0
			var need := font.get_multiline_string_size(m.texts.ui("tool_%s_text" % k), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 206.0, 22).y
			check(need <= room + 24.0, "%s: описание %s помещается: %.0f из %.0f" % [l, k, need, room])
	m.menu._tool_get("torch", false)
	check_eq([m.parts, m.tools["torch"]], [1, 1], "собрал горелку в Мастерской")
	m.queue_free()
	return ok()
