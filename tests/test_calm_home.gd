extends "res://tests/test_case.gd"

## T-107 (1.1.0): главная открывается постепенно, ходы подписаны, надписи не закрывают трубы.

const OrderTexts = preload("res://game/logic/order_texts.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const SAVE := "user://test_progress_calm.json"


func _make(save: Dictionary = {}) -> Control:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	if not save.is_empty():
		JsonIo.write(SAVE, save)
	var m: Control = load("res://game/ui/main.tscn").instantiate()
	m.save_path = SAVE
	tree.root.add_child(m)
	if m.board == null:
		m._ready()
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	load("res://game/logic/winter.gd").force = -1
	m.size = Vector2(720, 1280)
	m.popup_delay = 0.0
	m.settings["scenes"] = false
	m.settings["seen_howto"] = true
	m.set_lang("ru")
	m.popup.close()
	return m


func _icons(m: Control) -> Array:
	return m.menu.home_icons.map(func(b): return String(b.get_meta("id")))


func test_home_opens_step_by_step() -> bool:
	var m := _make()
	load("res://game/logic/winter.gd").force = 1
	m.home = "baku"
	var want := {0: [["challenge", "orders"], false, 0], 3: [["shop", "challenge", "race", "orders"], true, 0], 5: [["shop", "challenge", "race", "orders"], true, 2], 10: [["shop", "challenge", "race", "orders"], true, 2]}
	for n in want:
		m.done = {}
		for k in n:
			m.done[k] = 1
		m.toast.visible = false
		m.menu.open("home")
		check_eq(_icons(m), want[n][0], "%d заказов: нижний ряд" % n)
		check_eq(m.menu.home_map != null, want[n][1], "%d заказов: карта районов" % n)
		check_eq(int(m.unlocked("daily")) + int(m.unlocked("winter")), want[n][2], "%d заказов: плитки" % n)
		check_eq(m.toast.visible, n > 0, "%d заказов: сказали, что нового" % n)
		var rects := []
		for b in m.menu._buttons:
			var r := Rect2(b.position, b.size)
			check(Rect2(Vector2.ZERO, m.menu.size).encloses(r), "%d: «%s» на экране" % [n, b.text])
			for o in rects:
				check(not r.intersects(o), "%d: не налезает" % n)
			rects.append(r)
	m.toast.visible = false
	m.menu.open("home")
	check(not m.toast.visible, "второй раз не повторяем")
	check(m.is_new("race"), "на новой кнопке точка")
	m.menu.open("race")
	check(not m.is_new("race"), "зашёл — точки нет")
	m.show_toast("Новое")
	m.toast.set_meta("home", true)
	m.menu.open("shop")
	check(not m.toast.visible, "на другом экране надпись не мешает")
	load("res://game/logic/winter.gd").force = -1
	m.queue_free()
	return ok()


## Друга часто зовут как раз те, у кого игры ещё нет: код можно ввести с первого запуска.
func test_newcomer_can_enter_code() -> bool:
	var m := _make()
	m.menu.open("home")
	m.menu.home_icons[0].pressed.emit()
	check_eq(m.menu.screen, "challenge", "«Код друга» открывает ввод")
	m.queue_free()
	return ok()


func test_old_player_keeps_everything() -> bool:
	var m := _make({"done": {"0": 1, "1": 1}, "daily": {"2026-12-20": {"moves": 5, "min": 5}, "winter:1": {"moves": 5, "min": 5}}, "owned": ["copper", "blue", "pvc"], "settings": {"seen_howto": true}})
	check(m.unlocked("daily") and m.unlocked("winter") and m.unlocked("shop"), "чем пользовался — на месте")
	check(not m.is_new("shop") and not m.is_new("daily"), "и не «новое»")
	for k in 10:
		m.done[k] = 1
	m.menu.open("home")
	check(m.toast.text.contains("Гонка") and m.toast.text.contains("Районы") and not m.toast.text.contains("Мастерская"), "новое для него — только то, чего не было: " + m.toast.text)
	m.queue_free()
	return ok()


func test_moves_and_toast() -> bool:
	var m := _make()
	m.menu.close()
	m.load_pack(m.levels, 25)
	m.popup.close()
	m.size = Vector2(720, 1280)
	m._layout()
	var font: Font = m.card.moves_l.get_theme_font("font")
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		var t: String = m.texts.ui("moves_cnt", {"moves": 38, "limit": 38})
		check(font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x <= 150.0, "%s: «%s» в плашке" % [l, t])
		for s in m.texts.ui_list("rival_taunts") + [m.texts.ui("home_new", {"list": "1234567890, 1234567890"}), m.texts.ui("race_friend_done")]:
			m.show_toast(s)
			check(m.toast.position.y >= 0.0 and m.toast.position.y + m.toast.size.y <= m.board.position.y, "%s: надпись выше труб: %s" % [l, s])
	m.queue_free()
	return ok()
