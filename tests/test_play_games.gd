extends "res://tests/test_case.gd"

## 1.0.15 (T-55, T-58): достижения и облако Play Games. Вместо Google — подставной объект.

const PlayGames = preload("res://game/ui/play_games.gd")
const Achievements = preload("res://game/logic/achievements.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const SAVE := "user://test_progress_pgs.json"


class FakeApi extends RefCounted:
	signal userAuthenticated(ok: bool)
	signal gameLoaded(json: String)
	var calls := []
	var unlocked := []
	var saved := []
	func initialize() -> void: calls.append("init")
	func isAuthenticated() -> void: calls.append("check")
	func signIn() -> void: calls.append("sign_in")
	func showAchievements() -> void: calls.append("show")
	func unlockAchievement(id: String) -> void: unlocked.append(id)
	func loadGame(_n: String, _c: bool) -> void: calls.append("load")
	func saveGame(_n: String, _d: String, b: PackedByteArray, _t: int, _p: int) -> void: saved.append(b)


func _cfg() -> Dictionary:
	var ids := {}
	for k in Achievements.KEYS:
		ids[k] = "id_" + k
	return {"game_id": "123", "achievements": ids}


func _make(api: FakeApi) -> Control:
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	var m: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(m)
	if m.board == null:
		m._ready()
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	m.size = Vector2(720, 1280)
	m.save_path = SAVE
	m.set_lang("ru")
	m.done = {}
	m.daily = {}
	m.money = 0
	m.tickets = []
	m.city = "baku"
	m.index = 0
	m.save_uid = "phone_a"
	m.save_rev = 1
	m.pgs.start(api, _cfg())
	return m


## Как отдаёт плагин: байты списком чисел внутри JSON.
func _snapshot(save: Dictionary) -> String:
	return JSON.stringify({"content": Array(JSON.stringify(save).to_utf8_buffer()), "metadata": {}})


func test_config_matches_keys() -> bool:
	var cfg: Dictionary = JsonIo.read("res://data/play_games.json")
	check_eq(cfg["achievements"].keys(), Achievements.KEYS, "в data/play_games.json те же достижения")
	return ok()


func test_no_id_no_play_games() -> bool:
	var p := PlayGames.new()
	p.start(FakeApi.new(), {"game_id": "", "achievements": {}})
	check(not p.available(), "без номера игры Play Games нет")
	p.press()
	p.progress_saved()
	p.free()
	return ok()


func test_achievements_from_save() -> bool:
	check_eq(Achievements.unlocked({}), [], "новый игрок — ничего")
	check_eq(Achievements.unlocked({"done": {"0": 1}, "daily": {"winter:1": {}}, "owned": ["copper", "blue", "gold"]}), ["first_order"],
		"новогодний заказ — не заказ дня, подаренное золото — не покупка")
	var done := {}
	for i in 110:
		done[str(i)] = 3
	var days := {"secret:master": {}}
	for i in 7:
		days["2026-12-%02d" % (i + 1)] = {}
	check_eq(Achievements.unlocked({"done": done, "daily": days, "owned": ["pvc"], "tickets": ["istanbul"], "gold": true,
		"valves": range(10)}), Achievements.KEYS, "всё пройдено — открыты все")
	return ok()


func test_merge() -> bool:
	var a := {"uid": "a", "rev": 5, "done": {"0": 1, "1": 3}, "money": 50, "owned": ["copper", "pvc"], "valves": [0], "city": "baku", "daily": {}, "settings": {"lang": "az"}}
	var b := {"uid": "b", "rev": 9.0, "done": {"0": 2.0, "2": 1.0}, "money": 700.0, "owned": ["copper", "gold"], "valves": [0.0, 1.0], "city": "istanbul", "gold": true, "daily": {"2026-12-20": {"moves": 3.0}}, "settings": {"lang": "ru"}}
	var m := CloudMerge.merge(a, b)
	check_eq(m["done"], {"0": 2, "1": 3, "2": 1}, "по каждому заказу — лучший результат")
	check_eq([m["money"], m["owned"], m["valves"], m["gold"], m["rev"]], [700, ["copper", "pvc", "gold"], [0, 1], true, 9], "монеты, покупки, вентили")
	check(m["daily"].has("2026-12-20"), "заказы дня")
	check_eq([m["city"], m["settings"]["lang"]], ["baku", "az"], "город и язык — от телефона")
	check_eq(a["done"], {"0": 1, "1": 3}, "исходное не изменилось")
	a["done"] = {}
	check_eq(CloudMerge.merge(a, b)["city"], "istanbul", "новый телефон — город из облака")
	check(not CloudMerge.needed({"uid": "a", "rev": 5}, {"uid": "a", "rev": 4}), "своё старое облако не нужно")
	check(CloudMerge.needed({"uid": "a", "rev": 5}, {"uid": "a", "rev": 6}), "телефон восстановлен из старой копии — нужно")
	check(not CloudMerge.valid(null) and not CloudMerge.valid({"done": []}), "мусор не принимаем")
	return ok()


func test_new_phone_restores_and_never_overwrites() -> bool:
	var api := FakeApi.new()
	var m := _make(api)
	m.pgs._on_auth(true)
	m.save_progress()
	m.pgs._process(10.0)
	check_eq(api.saved.size(), 0, "пока облако не прочитано, в него не пишем")
	m.pgs._on_loaded(_snapshot({"uid": "old", "rev": 40, "index": 12, "money": 900, "done": {"0": 2, "9": 1, "100": 1}, "daily": {}, "owned": ["copper", "blue", "mint"],
		"tickets": ["istanbul"], "city": "istanbul", "look": {"pipe": "copper", "water": "mint"}}))
	check_eq([m.done, m.money, m.city, m.look["water"]], [{0: 2, 9: 1, 100: 1}, 900, "istanbul", "mint"], "прогресс вернулся")
	check(api.unlocked.has("id_istanbul") and api.unlocked.has("id_shop_1"), "и достижения открылись")
	m.pgs._process(10.0)
	check_eq(api.saved.size(), 1, "после слияния облако обновлено")
	var up = JSON.parse_string(api.saved[0].get_string_from_utf8())
	check_eq([up["uid"], int(up["money"])], ["phone_a", 900], "в облаке — этот телефон")
	check(int(up["rev"]) > 40, "номер сохранения растёт")
	check_eq(JsonIo.read(SAVE)["done"].size(), 3, "и файл на телефоне тоже")
	m.free()
	return ok()


func test_resume_rereads_cloud_before_writing() -> bool:
	var api := FakeApi.new()
	var m := _make(api)
	m.pgs._on_auth(true)
	m.pgs._on_loaded("null")
	m.pgs._process(0.1)
	m.save_progress()
	m.pgs._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check_eq([api.calls.count("load"), api.saved.size()], [1, 2], "до сворачивания: одно чтение, две записи")
	m.pgs._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check_eq(api.calls.count("load"), 2, "вернулись — облако читаем снова, хотя минуты не прошло")
	m.done = {1: 1}
	m.save_progress()
	m.pgs._process(10.0)
	m.pgs._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check_eq(api.saved.size(), 2, "пока ответа нет, в облако не пишем")
	m.pgs._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	m.pgs._on_loaded(_snapshot({"uid": "phone_b", "rev": 50, "index": 9, "money": 700, "done": {"7": 3}, "daily": {}}))
	m.pgs._process(10.0)
	check_eq(api.saved.size(), 3, "прочитали — записали")
	var up: Dictionary = JSON.parse_string(api.saved[2].get_string_from_utf8())
	check(up["done"].has("7") and up["done"].has("1"), "в облаке прогресс обоих телефонов")
	check_eq(m.done, {1: 1, 7: 3}, "и на этом телефоне тоже")
	m.free()
	return ok()


func test_spent_money_and_reset_stay() -> bool:
	var api := FakeApi.new()
	var m := _make(api)
	m.done = {0: 1}
	m.money = 500
	m.save_progress()
	var old: Dictionary = JSON.parse_string(JSON.stringify(m.save_dict()))
	m.money = 100
	m.save_progress()
	m.pgs._on_auth(true)
	m.pgs._on_loaded(_snapshot(old))
	check_eq(m.money, 100, "потраченное не возвращается")
	m.reset_progress()
	m.apply_cloud(old)
	check_eq(m.done, {}, "сброшенный прогресс не оживает")
	m.free()
	return ok()


func test_cloud_during_order() -> bool:
	var api := FakeApi.new()
	var m := _make(api)
	m.settings["scenes"] = false
	m._on_play_requested(0)
	m.apply_cloud({"uid": "old", "rev": 1, "index": 30, "done": {"5": 1}})
	check_eq(m.index, 0, "заказ на экране не подменяется")
	check(m.done.has(5), "а прогресс добавлен")
	m.free()
	return ok()


func test_first_save_batches_and_button() -> bool:
	var api := FakeApi.new()
	var m := _make(api)
	m.pgs.press()
	check(api.calls.has("sign_in"), "не вошёл — кнопка входит")
	m.pgs._on_auth(false)
	check_eq(m.toast.text, m.texts.ui("pgs_failed"), "не вышло — говорим")
	m.toast.text = ""
	m.pgs._on_auth(false)
	check_eq(m.toast.text, "", "сам Google не впустил при запуске — молчим")
	m.pgs._on_auth(true)
	m.pgs._on_loaded("null")
	m.pgs._process(0.1)
	check_eq(api.saved.size(), 1, "облака не было — создали")
	m.save_progress()
	m.pgs._process(1.0)
	m.save_progress()
	m.pgs._process(1.0)
	check_eq(api.saved.size(), 1, "сохранения подряд — одной отправкой")
	m.save_progress()
	m.pgs._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check_eq(api.saved.size(), 2, "свернули игру — отправили сразу")
	m.pgs.press()
	check(api.calls.has("show"), "вошёл — кнопка показывает достижения")
	m.menu.open("settings")
	var low := 0.0
	var found := false
	for b in m.menu._buttons:
		low = maxf(low, b.position.y + b.size.y)
		found = found or b.text == m.texts.ui("pgs_achievements")
	check(found and low <= 1280.0, "кнопка в настройках есть и помещается")
	m.free()
	return ok()


## Архив для Play Console: правила импорта Google (без запятых, очки кратны 5, до 200, всего до 1000).
func test_store_texts() -> bool:
	var list: Array = JsonIo.read("res://store/play_games/texts.json")
	check_eq(list.map(func(x): return x["key"]), Achievements.KEYS, "тексты есть для всех достижений")
	var sum := 0
	for l in ["ru-RU", "en-US", "az-AZ", "tr-TR"]:
		var seen := {}
		for x in list:
			var t: Array = x[l]
			check(t.size() == 2 and t[0] != "" and t[1] != "" and not (t[0] + t[1]).contains(","), "%s %s" % [l, x["key"]])
			check(not seen.has(t[0]), "%s: название повторяется: %s" % [l, t[0]])
			seen[t[0]] = true
	for x in list:
		sum += int(x["points"])
		check(int(x["points"]) % 5 == 0 and int(x["points"]) in range(5, 201), "очки: " + x["key"])
	check(sum <= 1000, "всего очков %d" % sum)
	return ok()


## T-84 + T-83: бесплатные фоны есть у всех и покупкой не считаются; купленный фон переезжает через облако.
func test_boards_and_cloud() -> bool:
	check(not Achievements.unlocked({"done": {}, "owned": ["copper", "blue", "steel", "night"]}).has("shop_1"), "бесплатные фоны — не покупка")
	check(Achievements.unlocked({"done": {}, "owned": ["sky"]}).has("shop_1"), "купленный фон — покупка")
	var m := _make(FakeApi.new())
	m.apply_cloud({"uid": "old", "rev": 40, "index": 5, "money": 10, "done": {"0": 1}, "daily": {}, "owned": ["copper", "blue", "sky"],
		"look": {"pipe": "copper", "water": "blue", "board": "sky"}})
	check(m.owned.has("sky") and m.owned.has("steel") and m.owned.has("night"), "купленный и бесплатные фоны на месте")
	check_eq(load("res://game/ui/game_theme.gd").board, "sky", "выбранный фон включился сразу")
	m.look["board"] = "steel"
	m.apply_look()
	m.free()
	return ok()
