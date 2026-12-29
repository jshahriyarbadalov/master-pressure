extends "res://tests/test_case.gd"

## Общая проверка города тура: каждый заказ проходится в самой игре ходами мастера,
## первая встреча с деталью показывает нужную подсказку.

const Tour = preload("res://game/logic/tour.gd")
const SAVE := "user://test_progress_city.json"


func play_city(id: String, coach_key: String) -> void:
	_current = id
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
	m.menu.close()
	var sp := Tour.span(id, m.levels.size())
	if coach_key != "":
		m.index = sp.x
		m._load_current()
		m.seen_coach = []
		m._contextual_coach()
		check(m.coach.visible and m.coach.text == m.texts.ui(coach_key), "подсказка %s, а видна: %s" % [coach_key, m.coach.text])
		m.coach.next_pressed.emit()
	for i in range(sp.x, sp.y):
		m.index = i
		m.money = 100000
		m.hint_paid = {}
		m._load_current()
		m.popup.close()
		m.coach.hide_coach()
		var guard := 0
		while not m.won and guard < 80 and m.hint():
			guard += 1
		check(m.won, "заказ %d проходится ходами мастера (%d)" % [i + 1, guard])
	m.queue_free()
