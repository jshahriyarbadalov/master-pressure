extends "res://tests/test_case.gd"

## Обучение во время игры (T-39).

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")


func _make() -> Control:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(720, 1280)
	scene.save_path = "user://test_progress_tut.json"
	scene.set_lang("ru")
	scene.done = {}
	scene.seen_coach = []
	scene.parts = 0  # иначе подсказка про ящик (T-103) встрянет из старого сохранения
	scene.tools = {"pump": 0, "torch": 0}
	scene.settings["seen_howto"] = false
	scene.settings["scenes"] = false  # сценки проверяет test_scenes.gd
	scene.coach_delay = 0.0
	scene.load_pack(scene.levels, 0)
	return scene


## Уроки корректны: старт не решён, решение выигрывает, у каждого шага есть текст на всех языках.
func test_lessons_valid() -> bool:
	var data: Dictionary = JsonIo.read("res://levels/tutorial/lessons.json")
	var OrderTexts = load("res://game/logic/order_texts.gd")
	for k in data["lessons"].size():
		var ls: Dictionary = data["lessons"][k]
		var lv = PressureLevel.from_dict(ls["level"])
		check(not PressureEval.evaluate(lv, lv.masks())["win"], "урок %d: на старте не решён" % (k + 1))
		check(PressureEval.evaluate(lv, lv.masks_for(lv.solution))["win"], "урок %d: решение выигрывает" % (k + 1))
		for st in ls["steps"]:
			for l in OrderTexts.LANGS:
				check(OrderTexts.new(l).data["ui"].has(st["text"]), "%s: текст %s" % [l, st["text"]])
	return ok()


## Полный проход: окно на баке → кране → «коснись трубы» (другие клетки не крутятся) →
## победа → манометр (T-92) → урок 2 с протечкой → кампания с подсказкой о премии.
func test_tutorial_flow() -> bool:
	var m := _make()
	m.start_tutorial()
	check(m.coach.visible and m.tut_lesson == 0, "урок 1 начался")
	check(m.coach.text.contains("бак"), "сначала бак")
	m.coach.next_pressed.emit()
	check(m.coach.text.contains("кран"), "потом кран")
	m.coach.next_pressed.emit()
	check(m.coach.action and m.coach.text.contains("Коснись"), "теперь действие: коснуться трубы")
	check(not m.tap_cell(0), "клетку вне окна крутить нельзя")
	m.money = 1000
	check(not m.hint() and m.btn_next.disabled, "в уроке подсказки нет")
	check(m.tap_cell(4), "трубу в окне — можно")
	check(m.won, "урок 1 решён")
	check(m.coach.text.contains("манометр") and m.coach.text.contains("в зелёном"), "объяснение манометра: " + m.coach.text)
	check(not _digits(m.coach.text), "без чисел: " + m.coach.text)
	m.coach.next_pressed.emit()
	check_eq(m.tut_lesson, 1, "урок 2")
	check(m.coach.text.contains("протечка"), "про протечку")
	m.coach.next_pressed.emit()
	check(m.tap_cell(6), "закрыть протечку")
	check(m.won, "урок 2 решён")
	check(m.coach.text.contains("слабеет по дороге"), "потери напора: " + m.coach.text)
	check(not _digits(m.coach.text), "без чисел: " + m.coach.text)
	m.coach.next_pressed.emit()
	check(m.tut_lesson == -1 and m.settings["seen_howto"], "обучение пройдено и запомнено")
	check(m.daily_key == "" and m.index == 0, "дальше — первый заказ кампании")
	m._contextual_coach()
	check(m.coach.visible and m.coach.text.contains("премию"), "на первом заказе — подсказка о премии")
	m.coach.next_pressed.emit()
	check(not m.coach.visible, "подсказка закрывается")
	m._contextual_coach()
	check(not m.coach.visible, "второй раз не показывается")
	m.queue_free()
	return ok()


## С включёнными «Числами на кранах» обучение объясняет «есть / нужно», как до T-92.
func test_tutorial_with_numbers() -> bool:
	var m := _make()
	m.settings["numbers"] = true
	m.apply_settings()
	m.start_tutorial()
	m.coach.next_pressed.emit()
	m.coach.next_pressed.emit()
	check(m.tap_cell(4) and m.won, "урок 1 решён")
	check(m.coach.text.contains("дошло 3, нужно 2"), "объяснение «есть / нужно» с числами: " + m.coach.text)
	m.coach.next_pressed.emit()
	m.coach.next_pressed.emit()
	check(m.tap_cell(6) and m.won, "урок 2 решён")
	check(m.coach.text.contains("в баке 5, на кране 3"), "потери напора с числами: " + m.coach.text)
	m.queue_free()
	return ok()


func _digits(t: String) -> bool:
	var re := RegEx.new()
	re.compile("[0-9]")
	return re.search(t) != null


## Первое условие клиента в кампании — подсказка на плашке условия; «Пропустить» в уроке.
func test_condition_coach_and_skip() -> bool:
	var m := _make()
	m.seen_coach = ["bonus"]
	var k := -1
	for i in m.levels.size():
		if m.levels[i]["order"].has("hard"):
			k = i
			break
	m._on_play_requested(k)
	m._contextual_coach()
	check(m.coach.visible and m.coach.text.contains("Условие клиента"), "подсказка про условие")
	m.coach.next_pressed.emit()
	m.start_tutorial()
	m.open_menu()
	check(m.tut_lesson == -1 and not m.coach.visible and m.menu.visible, "меню посреди урока закрывает обучение")
	m.start_tutorial()
	m.coach.skip_pressed.emit()
	check(m.tut_lesson == -1 and not m.coach.visible and m.settings["seen_howto"], "обучение можно пропустить")
	m.queue_free()
	return ok()
