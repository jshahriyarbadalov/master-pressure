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
