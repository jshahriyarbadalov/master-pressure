extends "res://tests/test_case.gd"

## T-92: манометр на кранах вместо чисел «есть / нужно».

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const Gauge = preload("res://game/ui/gauge.gd")
const SAVE := "user://test_progress_gauge.json"


func _make(index: int) -> Control:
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
	m.done = {}
	m.settings["scenes"] = false
	m.settings["numbers"] = false
	m.set_lang("ru")
	m.apply_settings()
	m.load_pack(m.levels, index)
	m.menu.close()
	m._layout()
	return m


## Номер первого заказа с условием «сильный напор на кране ★».
func _star_order(m: Control) -> int:
	for i in m.levels.size():
		if m.levels[i]["order"].get("hard", {}).get("type", "") == "tap_min":
			return i
	return -1


## Подставить крану напор p, не крутя трубы.
func _put(m: Control, i: int, p: Variant) -> void:
	m.board.result["taps"][m.level.taps.find(i)] = p


## Стрелка в зелёном тогда и только тогда, когда напора хватает; чем больше напор, тем правее.
func test_needle_zones() -> bool:
	var m := _make(0)
	var i: int = m.level.taps[0]
	var need: int = m.board.tap_need(i)
	m.board.result = m.board.result.duplicate(true)
	_put(m, i, null)
	check_eq(m.board.tap_state(i), "dry", "вода не дошла")
	var was: float = m.board.needle_target(i)
	check(was < 0.05, "без воды стрелка на нуле")
	for p in range(0, need + 12):
		_put(m, i, p)
		var f: float = m.board.needle_target(i)
		check_eq(m.board.tap_state(i), "ok" if p >= need else "low", "напор %d из %d" % [p, need])
		check((f > Gauge.GREEN_FROM + 0.02) == (p >= need), "напор %d из %d: стрелка %.2f" % [p, need, f])
		check(f >= was and f < 1.0, "напор %d: стрелка не идёт назад и не уходит за шкалу" % p)
		was = f
	m.queue_free()
	return ok()


## Кран со звездой зелёный, только когда хватает клиенту, а не просто крану.
func test_star_tap_uses_client_need() -> bool:
	var m := _make(0)
	var k := _star_order(m)
	m.load_pack(m.levels, k)
	var i: int = m.board.target_tap
	var n: int = m.level.order["hard"]["n"]
	check(n > int(m.level.req[i]), "клиент просит больше, чем нужно крану")
	check_eq(m.board.tap_need(i), n, "нужно столько, сколько просит клиент")
	m.board.result = m.board.result.duplicate(true)
	_put(m, i, n - 1)
	check_eq(m.board.tap_state(i), "low", "на один меньше — мало")
	_put(m, i, n)
	check_eq(m.board.tap_state(i), "ok", "ровно сколько просил — хватает")
	for t in m.level.taps:
		if t != i:
			check_eq(m.board.tap_need(t), int(m.level.req[t]), "у остальных кранов своя норма")
	m.load_pack(m.levels, 0)
	for t in m.level.taps:
		check_eq(m.board.tap_need(t), int(m.level.req[t]), "в следующем заказе прошлое условие не мешает")
	m.queue_free()
	return ok()


## Стрелка едет к новому месту и доезжает; новый заказ начинается с чистого листа.
func test_needle_moves() -> bool:
	var m := _make(0)
	var i: int = m.level.taps[0]
	m.board._needle[i] = 0.0
	m.board.result = m.board.result.duplicate(true)
	_put(m, i, m.board.tap_need(i))
	m.board._move_needles(0.016)
	var f: float = m.board._needle[i]
	check(f > 0.0 and f < m.board.needle_target(i), "движется плавно, а не прыгает")
	for k in 120:
		m.board._move_needles(0.016)
	check(absf(m.board._needle[i] - m.board.needle_target(i)) < 0.001, "доехала")
	m.load_pack(m.levels, 1)
	check(m.board._needle.is_empty(), "новый заказ — стрелки заново")
	m.queue_free()
	return ok()


## Тексты без чисел: у каждого «_dial» есть пара, цифр и подстановок нет, набор одинаков на всех языках.
func test_dial_texts() -> bool:
	var re := RegEx.new()
	re.compile("[0-9]|\\{(n|v|b|h|l|have|need)\\}")
	var ref := []
	for l in OrderTexts.LANGS:
		var keys := []
		_walk(JsonIo.read("res://data/texts/clients_%s.json" % l), "", l, re, keys)
		keys.sort()
		if ref.is_empty():
			ref = keys
			check(keys.size() >= 14, "тексты без чисел есть: %d" % keys.size())
		check_eq(str(keys), str(ref), "%s: тот же набор" % l)
	return ok()


func _walk(d: Dictionary, path: String, l: String, re: RegEx, keys: Array) -> void:
	for k in d:
		var v: Variant = d[k]
		if String(k).ends_with("_dial"):
			keys.append(path + k)
			check(d.has(String(k).trim_suffix("_dial")), "%s: %s%s без пары с числами" % [l, path, k])
			for t in (v if v is Array else [v]):
				check(re.search(String(t)) == null, "%s: число в «%s»" % [l, t])
		elif v is Dictionary:
			_walk(v, "%s%s/" % [path, k], l, re, keys)


## «Числа на кранах» переключает и краны, и тексты, и запоминается вместе с языком.
func test_numbers_setting() -> bool:
	var m := _make(0)
	m.load_pack(m.levels, _star_order(m))
	var o: Dictionary = m.level.order
	var n := str(int(o["hard"]["n"]))
	check(not m.board.numbers and m.texts.dial, "по умолчанию — манометры")
	check(not m.texts.cond_text(o).contains(n), "условие без числа: " + m.texts.cond_text(o))
	m.settings["numbers"] = true
	m.apply_settings()
	check(m.board.numbers and not m.texts.dial, "числа включены")
	check(m.texts.cond_text(o).contains(n), "условие с числом: " + m.texts.cond_text(o))
	m.set_lang("en")
	check(not m.texts.dial and m.texts.cond_text(o).contains(n), "смена языка числа не прячет")
	m.settings["numbers"] = false
	m.apply_settings()
	check(m.texts.dial and not m.texts.cond_text(o).contains(n), "и обратно")
	m.queue_free()
	return ok()


## Кнопка в настройках работает, и экран настроек помещается целиком на всех языках.
func test_settings_button() -> bool:
	var m := _make(0)
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		m.menu.open("settings")
		m._layout()
		var btn: Button = null
		for b in m.menu._buttons:
			if b.text == m.texts.ui("set_numbers", {"v": m.texts.ui("off")}):
				btn = b
			var r: Rect2 = Rect2(b.position, b.size)
			check(r.position.x >= 0 and r.end.x <= 720 and r.position.y >= 0 and r.end.y <= 1280, "%s: «%s» на экране %s" % [l, b.text, r])
			check(b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x <= r.size.x, "%s: «%s» помещается в кнопку" % [l, b.text])
		check(btn != null, "%s: кнопка «Числа на кранах»" % l)
		if btn != null:
			btn.pressed.emit()
			check(m.settings["numbers"] and m.board.numbers, "%s: включились" % l)
			m.settings["numbers"] = false
			m.apply_settings()
	m.queue_free()
	return ok()
