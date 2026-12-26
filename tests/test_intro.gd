extends "res://tests/test_case.gd"

## 1.0.11: заставка «Active Dream Studio» при запуске.

const StudioIntro = preload("res://game/ui/studio_intro.gd")


func _make() -> Control:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	return scene


func _intros(scene: Node) -> Array:
	var res := []
	for ch in scene.get_children():
		if ch.get_script() == StudioIntro:
			res.append(ch)
	return res


func test_duration_in_range() -> bool:
	var t := StudioIntro.total_time()
	check(t >= 1.5 and t <= 2.5, "заставка 1,5–2,5 с, сейчас %.1f" % t)
	return ok()


func test_not_shown_in_tests_and_screenshots() -> bool:
	var scene := _make()
	check(_intros(scene).is_empty(), "без настоящего запуска заставки нет — тесты и скриншоты её не ждут")
	scene.free()
	return ok()


func test_on_top_and_blocks_taps() -> bool:
	var scene := _make()
	var intro: Control = scene.show_intro()
	check_eq(scene.get_child(scene.get_child_count() - 1), intro, "заставка поверх меню и обучения")
	check_eq(intro.mouse_filter, Control.MOUSE_FILTER_STOP, "касание не проходит к меню")
	scene.free()
	return ok()


func test_tap_skips() -> bool:
	var scene := _make()
	var intro: Control = scene.show_intro()
	var got := [false]
	intro.finished.connect(func() -> void: got[0] = true)
	intro.skip(0.0)
	check(got[0], "после пропуска сигнал finished")
	check(intro.is_queued_for_deletion(), "заставка убирается")
	intro.skip(0.0)  # второй пропуск ничего не ломает
	scene.free()
	return ok()


func test_slow_first_frames_do_not_skip_intro() -> bool:
	# 1.0.12: на телефоне первые кадры после загрузки идут рывком — заставка не должна
	# пролететь за один такой кадр (в 1.0.11 Tween проматывал её и её не было видно).
	var scene := _make()
	var intro: Control = scene.show_intro()
	intro.advance(2.0)  # рывок в 2 секунды
	check(not intro.is_queued_for_deletion(), "после рывка заставка ещё на экране")
	check(intro.shown_time() <= 0.05, "рывок продвинул заставку не больше чем на кадр")
	var t := 0.0
	while not intro.is_queued_for_deletion() and t < 5.0:
		intro.advance(1.0 / 60.0)
		t += 1.0 / 60.0
	check(intro.is_queued_for_deletion(), "заставка закончилась сама")
	check(t >= StudioIntro.total_time() - 0.1, "на 60 кадрах в секунду видна ~%.1f с" % StudioIntro.total_time())
	scene.free()
	return ok()


func test_skip_fades_quickly() -> bool:
	var scene := _make()
	var intro: Control = scene.show_intro()
	for k in 30:
		intro.advance(1.0 / 60.0)
	intro.skip()
	var t := 0.0
	while not intro.is_queued_for_deletion() and t < 2.0:
		intro.advance(1.0 / 60.0)
		t += 1.0 / 60.0
	check(intro.is_queued_for_deletion() and t <= 0.3, "касание убирает заставку за ~0,15 с")
	scene.free()
	return ok()


func test_intro_covers_whole_screen() -> bool:
	# 1.0.11: размер заставки был 0×0 — «Dream» и «D I O» в левом верхнем углу поверх меню.
	var scene := _make()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(720, 1280)
	var intro: Control = scene.show_intro()
	# в тестовом прогоне узлы ещё не в дереве, поэтому проверяем якоря и смещения:
	# якоря 0..1 и нулевые смещения = во весь родитель (в 1.0.11 смещения были −ширина/−высота)
	check(intro.anchor_left == 0.0 and intro.anchor_top == 0.0 and intro.anchor_right == 1.0 and intro.anchor_bottom == 1.0, "якоря на весь экран")
	check(intro.offset_left == 0.0 and intro.offset_top == 0.0 and intro.offset_right == 0.0 and intro.offset_bottom == 0.0, "смещения нулевые — размер не 0×0")
	scene.free()
	return ok()


func test_ice_tip_not_on_home() -> bool:
	# 1.0.11: подсказка «Труба замёрзла!» всплывала на главной при запуске,
	# если текущий заказ — со льдом, и в самом заказе её уже не было.
	var scene := _make()
	check(not scene.order_on_screen(), "меню открыто — заказ не на экране")
	var m2 = scene.menu
	scene.menu = null  # так при запуске: заказ грузится раньше, чем создано меню (1.0.12 это пропускала)
	check(not scene.order_on_screen(), "меню ещё нет — заказ тоже не на экране")
	scene.menu = m2
	scene.settings.erase("seen_ice")
	scene.settings["scenes"] = false  # сценки проверяет test_scenes.gd
	var ice_i := -1
	for i in scene.levels.size():
		if Array(scene.levels[i].get("meta", {}).get("ice", [])).size() > 0:
			ice_i = i
			break
	check(ice_i >= 0, "в паке есть заказ со льдом")
	scene.menu.open("home")
	scene.index = ice_i
	scene._load_current()
	check(not scene.settings.get("seen_ice", false), "под меню подсказка про лёд не показана и не потрачена")
	scene._on_play_requested(ice_i)
	check(scene.settings.get("seen_ice", false), "в самом заказе подсказка показана")
	scene.free()
	return ok()


## 1.0.15: подсказка про лёд показывалась после каждого запуска — флаг не сохранялся сразу
## и не читался: при загрузке берутся только ключи, которые есть в settings по умолчанию.
func test_ice_tip_once_after_restart() -> bool:
	var a := _make()
	a.save_path = "user://test_progress_ice.json"
	a.settings["scenes"] = false
	a.settings["seen_ice"] = false
	var ice_i := 0
	while Array(a.levels[ice_i].get("meta", {}).get("ice", [])).is_empty():
		ice_i += 1
	a._on_play_requested(ice_i)
	check(a.settings["seen_ice"], "первый заказ со льдом — подсказка показана")
	a.free()
	var b := _make()  # новый запуск игры
	b.settings["seen_ice"] = false
	b.save_path = "user://test_progress_ice.json"
	b._load_progress(b.levels.size())
	check(b.settings.get("seen_ice", false), "после перезапуска подсказка про лёд не повторяется")
	b.free()
	return ok()
