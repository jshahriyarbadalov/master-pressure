extends "res://tests/test_case.gd"

## Вызов другу (T-40).

const Challenge = preload("res://game/logic/challenge.gd")


func test_code_roundtrip() -> bool:
	for p in Challenge.PRESETS.size():
		for seed in [0, 1, 12345, (1 << 27) - 1]:
			var code := Challenge.encode(p, seed)
			check(code.begins_with("PP-") and code.length() == 10, "формат кода: " + code)
			check_eq(Challenge.decode(code), {"preset": p, "seed": seed}, "код читается обратно: " + code)
	var code := Challenge.encode(1, 777)
	check_eq(Challenge.decode(code.to_lower().replace("-", " ")), {"preset": 1, "seed": 777}, "строчные и пробелы — не страшно")
	var typo := code.substr(0, 5) + ("Z" if code[5] != "Z" else "Y") + code.substr(6)
	check(Challenge.decode(typo).is_empty(), "опечатка ловится контрольным знаком")
	check(Challenge.decode("PP-123").is_empty() and Challenge.decode("hello").is_empty(), "мусор не принимается")
	return ok()


## Один код — один уровень: у друга будет тот же заказ.
func test_same_level_for_friend() -> bool:
	var code := Challenge.encode(0, 4242)
	var a := Challenge.generate(code)
	var b := Challenge.generate(code)
	check(not a.is_empty(), "уровень построен")
	check_eq(a["rows"], b["rows"], "клетки совпадают")
	check_eq(a["rots"], b["rots"], "старт совпадает")
	check_eq(a["order"], b["order"], "заказ совпадает")
	check(not a["winners"].is_empty(), "решения для подсказки есть")
	check_eq(int(a["w"]), 5, "размер по коду")
	return ok()


func test_challenge_in_game() -> bool:
	var scene: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(scene)
	if scene.board == null:
		scene._ready()
	scene.set_anchors_preset(Control.PRESET_TOP_LEFT)
	scene.size = Vector2(720, 1280)
	scene.save_path = "user://test_progress_chal.json"
	scene.set_lang("ru")
	scene.settings["seen_howto"] = true
	scene.daily = {}
	scene.money = 1000
	check(not scene.play_challenge("PP-XXXXXXX", true), "неверный код — нет игры")
	var code := Challenge.encode(0, 4242)
	check(scene.play_challenge(code.to_lower(), true), "код друга принят")
	check(scene.is_challenge() and not scene.is_daily(), "играется вызов")
	var g := 0
	while not scene.won and g < 40:
		scene.hint()
		g += 1
	check(scene.won, "вызов выполнен")
	check_eq(scene.btn_next.text, "Поделиться", "после победы — «Поделиться»")
	var txt: String = scene.share_challenge()
	check(txt.contains(code) and txt.contains("поворотов"), "в тексте код и результат: " + txt)
	scene.menu.open("challenge")
	check(scene.menu.code_edit != null and scene.menu._buttons.size() == 3, "экран вызова: новый, код, назад")
	scene.queue_free()
	return ok()
