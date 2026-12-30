## Скриншот экрана игры (нужен дисплей, например xvfb-run):
##   xvfb-run -s "-screen 0 720x1280x24" godot --rendering-driver opengl3 --resolution 720x1280 -s tools/screenshot.gd -- --out shot.png [--level N] [--solve K]
##   [--winter 0|K] [--money N] [--city istanbul] [--toast ключ_строки] [--lang ru|az|en] [--win 1] [--almost 1] [--menu экран]
## --solve K — докрутить первые K поворачиваемых клеток до решения (показать воду).
extends SceneTree

var main: Control
var frames := 0
var out := "shot.png"
var series := 0       ## --frames N: снять N кадров (out_000.png …) для GIF
var every := 3        ## --every K: каждый K-й кадр
var taps := []        ## --taps "i,j,k": касания по ходу съёмки (для анимации поворота)
var menu_screen := ""
var open_helper := false
var no_popup := false


func _initialize() -> void:
	var a := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		a[args[i].trim_prefix("--")] = args[i + 1]
	out = a.get("out", out)
	series = int(a.get("frames", 0))
	every = int(a.get("every", 3))
	if a.has("taps"):
		for t in String(a["taps"]).split(","):
			taps.append(int(t))
	if a.has("style"):  # до создания кнопок: стили назначаются при создании
		load("res://game/ui/ui_style.gd").current = String(a["style"])
	main = load("res://game/ui/main.tscn").instantiate()
	root.add_child(main)
	if main.board == null:
		main._ready()
	main.settings["seen_howto"] = true  # без обучения поверх кадра
	main.settings["scenes"] = false  # и без сценок: их снимает tools/scene_sheet.gd
	no_popup = a.has("nopopup")  # --nopopup 1: окно результата не закрывает поле
	if a.has("done"):  # --done N: выполнены первые N заказов (звёзды вперемешку); и для меню, и для игры
		main.done = {}
		for i in int(a["done"]):
			main.done[i] = 1 + i % 3
	if a.has("safe"):  # --safe N: вырез камеры сверху N (как на телефоне)
		main.force_safe_top = float(a["safe"])
	if a.has("lang"):
		main.set_lang(String(a["lang"]))
	if a.has("store"):
		main.show_debug = false  # как в релизе: без строки с seed
	for k in ["pipe", "water", "board"]:  # --board sky --pipe gold --water mint: вид из Мастерской
		if a.has(k):
			main.owned.append(String(a[k]))
			main.look[k] = String(a[k])
	main.apply_look()
	if a.has("tab"):  # --menu shop --tab board: вкладка Мастерской
		main.menu.shop_tab = String(a["tab"])
	if a.has("menu"):
		if not a.has("done"):
			main.done = {0: 2, 1: 1, 2: 1}  # для картинки: пара выполненных заказов
		main.money = 225
		menu_screen = String(a["menu"])  # откроем на первом кадре, когда у экрана есть размер
		if a.has("chapter"):  # --chapter C: экран заказов на главе C (с нуля)
			main.menu.chapter = int(a["chapter"])
	else:
		main.menu.close()
	if a.has("level"):
		main.index = int(a["level"])
		main._load_current()
	if a.has("winter"):  # T-52: событие идёт; --winter K (1…7) — открыть новогодний заказ K; --winter off — события нет
		load("res://game/logic/winter.gd").force = -1 if String(a["winter"]) == "off" else 1
		if main.menu.visible:
			main.menu.open(main.menu.screen)
		if String(a["winter"]) != "off" and int(a["winter"]) > 0:
			main.play_winter(int(a["winter"]) - 1)
	if a.has("tutorial"):  # обучение с подсказкой-коучем
		main.start_tutorial()
	if a.has("daily"):  # заказ дня
		main.play_daily(load("res://game/logic/daily.gd").today_key())
	if a.has("city"):  # --city istanbul: билет куплен, текущий город (1.0.13)
		main.tickets = [String(a["city"])]
		main.city = String(a["city"])
	if a.has("money"):  # кошелёк для кадра (подсказка активна при ≥ 20)
		main.money = int(a["money"])
		main._update_info()
	if a.has("helper"):  # --helper 1: панель мастера; --helper ad: с кнопкой ролика (T-90), --paid N: уже куплено ходов
		if String(a["helper"]) == "ad":
			var fake := FakeAds.new()
			main.ads.start(fake, load("res://game/logic/ads_config.gd").TEST_IDS)
			main.ads._on_consent(true, true)
			main.ads._on_loaded()
			main.hint_paid = {str(main.index): int(a.get("paid", 0))}
		open_helper = true  # на третьем кадре, как от нажатия игрока
	if a.has("toast"):  # всплывающая строка, например --toast not_enough
		main.show_toast(main.texts.ui(String(a["toast"]), {"n": 55, "k": 2, "name": "Баку"}))
	if a.has("almost"):
		# решить заказ, кроме последнего касания — его сделаем в кадре (видно пружинку и победу)
		var Order2 = load("res://game/logic/order.gd")
		var sols2: Array = Order2.analyze(main.level)
		var plan2: PackedByteArray = sols2[0]["plan"]
		var lv2 = main.level
		var need := []
		for i in lv2.w * lv2.h:
			if lv2.is_rotatable(i):
				for k in (plan2[i] - lv2.rots[i]) & 3:
					need.append(i)
		for k in need.size() - 1:
			main.tap_cell(need[k])
		taps = [need[need.size() - 1]]
	if a.has("win"):
		# докрутить до ближайшего решения заказа (минимум касаний)
		var Order = load("res://game/logic/order.gd")
		var sols: Array = Order.analyze(main.level)
		if not sols.is_empty():
			var plan: PackedByteArray = sols[0]["plan"]
			var lvw = main.level
			for i in lvw.w * lvw.h:
				var guard := 0
				while lvw.is_rotatable(i) and lvw.rots[i] != plan[i] and guard < 4 and not main.won:
					main.tap_cell(i)
					guard += 1
	if a.has("violate"):
		# напор в норме, но условие клиента нарушено (для скриншота счётчика)
		var Order3 = load("res://game/logic/order.gd")
		var PE3 = load("res://game/logic/pressure_eval.gd")
		var lv3 = main.level
		for s3 in Order3.analyze(lv3):
			if not Order3.measure(lv3, lv3.order, PE3.evaluate(lv3, s3["mask"])).get("ok", true):
				for i in lv3.w * lv3.h:
					var guard := 0
					while lv3.is_rotatable(i) and lv3.rots[i] != s3["plan"][i] and guard < 4:
						main.tap_cell(i)
						guard += 1
				break
	if a.has("solve"):
		var k := int(a["solve"])
		var lv = main.level
		for i in lv.w * lv.h:
			if k <= 0:
				break
			if lv.is_rotatable(i) and lv.rots[i] != lv.solution[i]:
				var guard := 0
				while lv.rots[i] != lv.solution[i] and guard < 4:
					main.tap_cell(i)
					guard += 1
				k -= 1


func _process(_delta: float) -> bool:
	frames += 1
	if no_popup and main.popup != null:
		main.popup.visible = false
	if frames == 3 and open_helper:
		main.ask_master()
	if frames == 1 and menu_screen != "":
		main.menu.open(menu_screen)
	if frames == 2 and not main.show_debug:
		main._update_info()
	if series > 0:
		var k := frames - 5
		if k >= 0 and k % every == 0:
			var n := k / every
			if n < taps.size() * 0 + 1000 and taps.size() > 0 and n % 6 == 0 and n / 6 < taps.size():
				main.tap_cell(taps[n / 6])
			root.get_texture().get_image().save_png(out.get_basename() + "_%03d.png" % n)
			if n + 1 >= series:
				print("saved %d frames" % series)
				return true
		return false
	if frames == (60 if no_popup else 5):  # вода успевает дотечь до кранов
		var img := root.get_texture().get_image()
		img.save_png(out)
		print("saved ", out, " ", img.get_size())
		return true
	return false


## Заглушка плагина рекламы для кадров.
class FakeAds extends RefCounted:
	signal consent_checked(can, privacy)
	signal ad_loaded
	signal ad_load_failed(code, msg)
	signal ad_rewarded
	signal ad_closed
	signal ad_show_failed(msg)
	func start(_unit: String) -> void: pass
	func load() -> void: pass
	func show() -> void: pass
	func show_privacy_options() -> void: pass
