extends "res://tests/test_case.gd"

## T-102 (1.1.0): подарки боссов и полка в Мастерской.

const Gifts = preload("res://game/logic/gifts.gd")
const Order = preload("res://game/logic/order.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const Achievements = preload("res://game/logic/achievements.gd")
const SAVE := "user://test_progress_gifts.json"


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
	m.owned = ["copper", "blue", "steel", "night"]
	m.daily = {}
	m.menu.close()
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


func test_every_boss_has_gift() -> bool:
	var m := _make()
	var bosses: int = m.boss_count()
	check_eq(m.gift_orders().size(), bosses, "у каждого босса есть подарок")
	check_eq(m.shelf_count(), Vector2i(0, 10), "в Баку десять, полка пустая")
	for l in OrderTexts.LANGS:
		var t := OrderTexts.new(l)
		check_eq([t.ui_list("gifts").size(), t.ui_list("gift_lines").size()], [Gifts.KINDS.size(), Gifts.KINDS.size()], "%s: названия и слова" % l)
	m.queue_free()
	return ok()


func test_boss_gives_gift() -> bool:
	var m := _make()
	m.load_pack(m.levels, 9)
	m._show_boss()
	check(m.popup.line.contains(m.texts.ui("boss_pay_gift")), "до победы видно, что будет подарок")
	m.popup.close()
	_solve(m)
	check(m.won and m.popup.kind == "win", "босс выполнен")
	m._on_popup("next")
	check_eq([m.popup.kind, m.popup.gift, m.popup.gift_name], ["gift", "armudu", "Стакан армуду"], "после победы — подарок")
	check_eq(m.shelf_count().x, 1, "он на полке")
	m._on_popup("shelf")
	check_eq([m.menu.screen, m.menu.shop_tab, m.menu.shelf_sel], ["shop", "gift", 0], "с окна — на полку, он выбран")
	m.menu.close()
	m.load_pack(m.levels, 9)
	_solve(m)
	m._on_popup("next")
	check(m.popup.kind != "gift" or not m.popup.visible, "за повтор второго подарка нет")
	m.load_pack(m.levels, 1)
	_solve(m)
	m._on_popup("next")
	check(m.popup.kind != "gift" or not m.popup.visible, "обычный клиент подарков не дарит")
	m.queue_free()
	return ok()


## Босс и район в один заказ: оба окна по очереди.
func test_gift_then_district() -> bool:
	var m := _make()
	for k in 5:
		m.done[k] = 2
	m.load_pack(m.levels, 9)
	_solve(m)
	check(m._captured == 0 and m._gift == 0, "и район, и подарок")
	m._on_popup("next")
	check_eq([m.popup.kind, m.popup._buttons.size()], ["gift", 1], "сначала подарок, только «Дальше»")
	m._on_popup("next")
	check_eq(m.popup.kind, "district", "потом район")
	m.queue_free()
	return ok()


func test_full_shelf_prize() -> bool:
	var m := _make()
	for b in 9:
		m.done[m.gift_orders()[b]] = 1
	m.done[m.gift_orders()[10]] = 1
	check(not m._shelf_prize(), "стамбульский подарок полку Баку не закрывает")
	check_eq(m.shop_tap("caspian"), "short", "купить «Каспий» нельзя")
	m.load_pack(m.levels, 99)
	_solve(m)
	m._on_popup("next")
	check(m.owned.has("caspian") and m.popup.line.contains(m.texts.ui("shelf_full")), "десятый подарок открывает фон")
	check_eq(m.shop_tap("caspian"), "selected", "его можно выбрать")
	check(not Achievements.unlocked({"done": {}, "owned": ["caspian"]}).has("shop_1"), "награда — не покупка")
	m.queue_free()
	return ok()


## Старый игрок: подарки за пройденных боссов уже стоят, фон открыт, окон нет.
func test_old_save_and_cloud() -> bool:
	var m := _make()
	for k in 100:
		m.done[k] = 1
	m.save_progress()
	m.queue_free()
	var n: Control = load("res://game/ui/main.tscn").instantiate()
	n.save_path = SAVE
	tree.root.add_child(n)
	if n.board == null:
		n._ready()
	check(n.owned.has("caspian") and n._gift == -1 and not n.popup.visible, "всё на месте без окон")
	n.reset_progress()
	n.owned = ["copper", "blue", "steel", "night"]
	var dd := {}
	for k in 100:
		dd[str(k)] = 1
	n.apply_cloud({"uid": "x", "rev": 1, "done": dd})
	check_eq([n.shelf_count().x, n.owned.has("caspian")], [10, true], "и после облака")
	n.reset_progress()
	n.queue_free()
	return ok()


func test_shelf_screen() -> bool:
	var m := _make()
	var font: Font = m.menu.get_theme_default_font()
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		m.menu.open_shelf()
		check_eq(m.menu._tiles.size(), Gifts.KINDS.size() + 1, "%s: места на полке: боссы и кубок, события нет — шара тоже" % l)
		check_eq(m.menu.shelf_sel, 0, "%s: выбран первый будущий" % l)
		var back: Button = m.menu._buttons.back()
		for tb in m.menu._buttons.slice(0, 5):  # пять вкладок: слово должно остаться крупным
			var tw: float = font.get_string_size(tb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			check(tw <= 129.0 - 2 * load("res://game/ui/ui_style.gd").PAD_X, "%s: вкладка «%s» читается: %.0f" % [l, tb.text, tw])
		for t in m.menu._tiles:
			check(t.position.y + t.size.y <= back.position.y and t.size.y >= 96.0, "%s: место не налезает и ≥ 48 dp" % l)
		var pr: Rect2 = m.menu._shop_preview_rect()
		var w := pr.size.x - 244.0
		for b in Gifts.KINDS.size():
			var note: String = "«%s»" % m.texts.ui_list("gift_lines")[b]
			var boss: Dictionary = m.texts.data["bosses"][b]
			var who: String = "%s\n%s" % [boss["name"], boss["place"]]
			var h := 88.0 + font.get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, w, 23).y + 8.0 + font.get_multiline_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, w, 20).y - 16.0
			check(h <= pr.size.y - 6.0, "%s: подарок %d — текст в рамке: %.0f из %.0f" % [l, b, h, pr.size.y])
			check(font.get_string_size(m.texts.ui_list("gifts")[b], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x <= w, "%s: название %d" % [l, b])
			var line := note + ("\n" + String(m.texts.ui("shelf_full")) if b == 9 else "")
			var intro: String = "%s\n«%s»\n%s" % [boss["name"], boss["complaint"], m.texts.ui("boss_pay_gift")]
			check(font.get_multiline_string_size(intro, HORIZONTAL_ALIGNMENT_CENTER, 604.0, 28).y <= 5 * 40.0, "%s: окно босса %d — не больше пяти строк" % [l, b])
			check(font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_CENTER, 604.0, 26).y <= 4 * 38.0, "%s: окно подарка %d" % [l, b])
	m.menu._tiles[3].pressed.emit()
	check_eq(m.menu.shelf_sel, 3, "касание выбирает")
	m.menu.shop_tab = "pipe"
	m.queue_free()
	return ok()


## T-105: снежный шар — только за все 7 новогодних заказов.
func test_new_year_gift() -> bool:
	var Winter = load("res://game/logic/winter.gd")
	var m := _make()
	check(not m.shelf_ids().has(Gifts.GLOBE), "события нет — места под шар нет")
	Winter.force = 1
	check(m.shelf_ids().has(Gifts.GLOBE) and not m.has_gift(Gifts.GLOBE), "зимой — силуэт")
	for k in 7:
		m.play_winter(k)
		for guard in 200:
			var h: Dictionary = Order.hint(m.level, m.level.order, Order.from_rots(m.level, Order.decode_rots(m._cur_dict()["winners"])), m.result["wet"])
			if m.won or h.is_empty():
				break
			m.tap_cell(h["cell"])
		check(m.won, "заказ %d" % (k + 1))
		if k < 6:
			check(m._special < 0, "рано")
	check_eq(m.popup.kind, "win", "сначала окно заказа")
	m._on_popup("special")
	check_eq([m.popup.kind, m.popup.gift], ["gift", "globe"], "потом подарок")
	check(m.has_gift(Gifts.GLOBE) and m.owned.has("frost"), "шар и вода")
	m._on_popup("shelf")
	check_eq([m.menu.screen, m.menu.shelf_sel, m.daily_key], ["shop", Gifts.GLOBE, ""], "он на полке")
	Winter.force = -1
	check(m.shelf_ids().has(Gifts.GLOBE), "после события остаётся")
	check_eq(m.shelf_count(), Vector2i(0, 10), "в десять бакинских не входит")
	Winter.force = 1
	m.play_winter(6)
	m.popup.close()
	check(m._special < 0, "второго шара нет")
	var font: Font = m.menu.get_theme_default_font()
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		var g: Dictionary = m.gift_info(Gifts.GLOBE)
		check(font.get_string_size(g["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x <= 448.0, "%s: название" % l)
		check(font.get_multiline_string_size(g["goal"], HORIZONTAL_ALIGNMENT_LEFT, 448.0, 23).y <= 2 * 33.0, "%s: цель" % l)
		check(font.get_multiline_string_size("«%s»\n%s" % [g["line"], m.texts.ui("gift_globe_more")], HORIZONTAL_ALIGNMENT_CENTER, 604.0, 26).y <= 4 * 38.0, "%s: окно" % l)
		check(font.get_multiline_string_size(m.texts.ui("winter_sub"), HORIZONTAL_ALIGNMENT_LEFT, 656.0, 28).y <= 2 * 40.0, "%s: подпись события" % l)
	Winter.force = -1
	m.queue_free()
	return ok()
