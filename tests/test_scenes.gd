extends "res://tests/test_case.gd"

## 1.0.14 (T-61, часть 3): сценки «мастер приехал» перед главой и боссом.

const SceneIntro = preload("res://game/ui/scene_intro.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const SAVE := "user://test_progress_scenes.json"


func _make() -> Control:
	var m: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(m)
	if m.board == null:
		m._ready()
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	m.size = Vector2(720, 1280)
	m.save_path = SAVE
	m.set_lang("ru")
	m.done = {}
	m.scenes_seen = []
	m._boss_seen = {}
	m.seen_coach = []
	m.settings["seen_howto"] = true
	m.settings["seen_ice"] = true
	m.settings["scenes"] = true
	m.popup_delay = 0.0
	return m


## Прокрутить сценку до конца обычными кадрами; вернуть, сколько секунд она шла.
func _play(s: Control) -> float:
	var t := 0.0
	while not s._done and t < 10.0:
		s.advance(1.0 / 60.0)
		t += 1.0 / 60.0
	return t


func test_duration_and_skip() -> bool:
	var s: Control = SceneIntro.new()
	s.setup(0, -1, "Глава 1", "Ясамал")
	var t := _play(s)
	check(t >= 1.5 and t <= 2.5, "сценка 1,5–2,5 с, сейчас %.2f" % t)
	var k: Control = SceneIntro.new()
	k.advance(5.0)
	check(not k._done and k.shown_time() < 0.05, "долгий кадр загрузки не проматывает сценку")
	var ev := InputEventMouseButton.new()
	ev.pressed = true
	k._gui_input(ev)
	check(_play(k) < 0.2, "касание пропускает")
	return ok()


func test_chapter_once() -> bool:
	var m := _make()
	m._on_play_requested(0)
	check(m.scene != null and m.scene.boss == -1, "первый вход в главу — сценка")
	check_eq(m.scene.small + "|" + m.scene.big, "Глава 1|Ясамал", "подпись главы")
	m._contextual_coach()
	check(not m.coach.visible, "подсказка ждёт конца сценки")
	_play(m.scene)
	check(m.scene == null, "сценка закончилась")
	check(m.coach.visible, "после сценки — подсказка о премии")
	m._on_play_requested(0)
	check(m.scene == null, "второй раз в ту же главу — без сценки")
	m._on_play_requested(1)
	check(m.scene == null, "обычный заказ внутри главы — без сценки")
	check(Array(JsonIo.read(SAVE)["scenes_seen"]).size() == 1, "показанная сценка сохранена")
	m._on_play_requested(100)
	check_eq(m.scene.small + "|" + m.scene.big, "Глава 1|Балат", "в Стамбуле главы считаются с первой")
	m.free()
	return ok()


func test_not_for_players_inside_chapter() -> bool:
	var m := _make()
	m.done = {0: 1, 1: 1, 10: 1}
	m._on_play_requested(2)
	check(m.scene == null, "обновился посреди главы — сценки нет")
	m._on_play_requested(12)
	check(m.scene == null, "и во второй главе нет")
	m._on_play_requested(20)
	check(m.scene != null, "в новой главе — есть")
	m.free()
	return ok()


func test_boss_scene_then_popup() -> bool:
	var m := _make()
	m.scenes_seen = [0]
	m._on_play_requested(9)
	check(m.scene != null and m.scene.boss == 0, "перед боссом — сценка")
	check(not m.popup.visible, "окно босса ждёт")
	m.scene.skip()
	_play(m.scene)
	check(m.popup.visible and m.popup.kind == "boss", "после сценки — окно «БОСС-ЗАКАЗ»")
	m._contextual_coach()
	check(not m.coach.visible, "подсказка не ложится поверх окна босса")
	m._on_popup("fix")
	check(not m.popup.visible and m.coach.visible, "принял вызов — подсказка про условие")
	m._drop_coach()
	m._on_play_requested(9)
	check(m.scene == null and not m.popup.visible, "второй раз за запуск не показываем")
	m._boss_seen = {}
	m.settings["scenes"] = false
	m._on_play_requested(9)
	m.popup.close()
	m.open_menu()
	m._show_boss()  # таймер окна сработал, когда игрок уже в меню
	check(not m.popup.visible and not m._boss_seen.has(9), "окно босса не выскакивает поверх меню")
	m.settings["scenes"] = true
	m.menu.close()
	m.done[19] = 1
	m._on_play_requested(19)
	check(m.scene == null, "пройденный босс — без сценки")
	m.free()
	return ok()


func test_off_menu_and_other_modes() -> bool:
	var m := _make()
	m._on_play_requested(0)
	m.open_menu()
	check(m.scene == null and m.menu.visible and not m.coach.visible, "ушёл в меню — сценка убрана")
	m._on_play_requested(10)
	m._on_play_requested(20)
	var n := 0
	for ch in m.get_children():
		if ch.get_script() == SceneIntro and ch.visible:
			n += 1
	check_eq(n, 1, "две сценки друг на друга не ложатся")
	m.play_daily()
	check(m.scene == null, "заказ дня — без сценки")
	m.start_tutorial()
	check(m.scene == null, "обучение — без сценки")
	m.settings["scenes"] = false
	m.menu.open("home")
	m._on_play_requested(30)
	check(m.scene == null, "выключено в настройках — сценки нет")
	m._on_play_requested(29)
	check(m.scene == null and m.popup.visible, "выключено — окно босса сразу")
	m.free()
	return ok()


func test_ice_tip_after_scene() -> bool:
	var m := _make()
	m.settings.erase("seen_ice")
	var i := 60
	while Array(m.levels[i].get("meta", {}).get("ice", [])).is_empty():
		i += 1
	m._on_play_requested(i)
	check(m.scene != null and not m.settings.get("seen_ice", false), "пока идёт сценка, подсказка про лёд не потрачена")
	_play(m.scene)
	check(m.settings.get("seen_ice", false), "после сценки — показана")
	m.free()
	return ok()


## Новая глава без рисунка упала бы в ветку «по умолчанию» — тест заставит нарисовать.
func test_art_for_every_chapter() -> bool:
	var m := _make()
	check_eq(m.levels.size() / 10, 11, "глав в паке стало больше — нарисуйте district() и building() и поправьте число")
	for l in ["ru", "az", "tr", "en"]:
		m.set_lang(l)
		check(m.texts.ui("set_scenes", {"v": "x"}) != "set_scenes", "подпись настройки: " + l)
	m.free()
	return ok()
