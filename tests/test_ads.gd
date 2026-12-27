extends "res://tests/test_case.gd"

## T-90: ролик за подсказку и растущая цена хода мастера. Без плагина — всё как раньше.

const Ads = preload("res://game/ui/ads.gd")
const Config = preload("res://game/logic/ads_config.gd")
const HintPrice = preload("res://game/logic/hint_price.gd")
const Daily = preload("res://game/logic/daily.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const SAVE := "user://test_progress_ads.json"


class FakeApi extends RefCounted:
	signal consent_checked(can, privacy)
	signal ad_loaded
	signal ad_load_failed(code, msg)
	signal ad_rewarded
	signal ad_closed
	signal ad_show_failed(msg)
	var log := []
	func start(unit: String) -> void: log.append("start " + unit)
	func load() -> void: log.append("load")
	func show() -> void: log.append("show")
	func show_privacy_options() -> void: log.append("privacy")


func _make(done_n: int, api: FakeApi = null) -> Control:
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
	for k in done_n:
		m.done[k] = 1
	m.money = 5000
	m.hint_paid = {}
	m.ads_day = {}
	m.settings["scenes"] = false
	m.set_lang("ru")
	if api != null:
		m.ads.start(api, Config.TEST_IDS)
	m.load_pack(m.levels, done_n)
	m.menu.close()
	m._layout()
	return m


## Реклама загружена и готова.
func _ready_ad(m: Control) -> void:
	m.ads._on_consent(true, false)
	m.ads._on_loaded()


func _drop(m: Control) -> void:
	m.queue_free()
	DirAccess.remove_absolute(SAVE)


func test_price_ladder() -> bool:
	var want := {"baku": [20, 40, 80, 100, 100], "istanbul": [30, 60, 120, 150, 150], "moscow": [40, 80, 160, 200, 200], "dubai": [50, 100, 200, 250, 250]}
	for c in want:
		for n in 5:
			check_eq(HintPrice.price(c, n), want[c][n], "%s, подсказка %d" % [c, n + 1])
	check_eq(HintPrice.price("baku", 1000), 100, "лимита на число подсказок нет, цена не выше максимума")
	return ok()


## В репозитории реклама выключена: включает владелец вместе с Data safety и политикой.
func test_off_by_default() -> bool:
	var cfg := Config.read()
	check(cfg.has("enabled") and not bool(cfg["enabled"]), "data/ads.json: enabled = false")
	check(Config.ids(cfg, false).is_empty(), "номеров нет — рекламы нет")
	check(Config.ids({"enabled": true, "app_id": "a"}, false).is_empty(), "без номера блока не включается")
	check_eq(Config.ids({"enabled": true, "app_id": "a", "rewarded": "b"}, false), {"app_id": "a", "rewarded": "b"}, "оба номера есть")
	check_eq(Config.ids(cfg, true)["app_id"], "ca-app-pub-3940256099942544~3347511713", "проверочная сборка — тестовый номер Google")
	return ok()


func test_without_ads_nothing_changes() -> bool:
	var m := _make(30)
	check(not m.ads.enabled() and not m.ads_on(), "плагина нет — рекламы нет")
	for k in 3:
		m.ask_master()
		check(not m.helper.btn_ad.visible, "кнопки ролика нет")
		check(m.helper.btn_move.text.contains("20"), "цена прежняя: " + m.helper.btn_move.text)
		var was: int = m.money
		check(m.hint(), "ход сделан")
		check_eq(was - m.money, 20, "взяли 20")
	check(m.hint_paid.is_empty(), "счётчик не ведём")
	_drop(m)
	return ok()


## Новичок: 10 заказов без рекламы, SDK Google не запускается вовсе.
func test_first_orders_have_no_ads() -> bool:
	var api := FakeApi.new()
	var m := _make(9, api)
	check(api.log.is_empty(), "SDK не разбужен: %s" % [api.log])
	check_eq(m.hint_cost(), 20, "цена постоянная")
	m.hint()
	check_eq(m.hint_cost(), 20, "и после подсказки")
	m.done[9] = 1
	m.load_pack(m.levels, 10)
	check_eq(api.log, ["start " + String(Config.TEST_IDS["rewarded"])], "после 10 заказов — запуск")
	_drop(m)
	return ok()


func test_price_grows_and_restart_does_not_reset() -> bool:
	var m := _make(30, FakeApi.new())
	_ready_ad(m)
	var paid := []
	for k in 5:
		var was: int = m.money
		m.ask_master()
		var shown: String = m.helper.btn_move.text
		m.helper.btn_move.pressed.emit()
		paid.append(was - m.money)
		check(shown.contains(str(was - m.money)), "взяли столько, сколько написано: " + shown)
		if k == 1:
			m.reset()
	check_eq(paid, [20, 40, 80, 100, 100], "цена растёт, «Заново» её не сбрасывает")
	m.save_progress()
	m._load_progress(m.levels.size())
	check_eq(m.hint_cost(), 100, "выход из игры — тоже")
	m.load_pack(m.levels, 29)
	check_eq(m.hint_cost(), 20, "в другом заказе — снова 20")
	m.load_pack(m.levels, 104)
	check_eq(m.hint_cost(), 30, "в Стамбуле — 30")
	m.daily_key = "2026-12-27"
	check_eq(m.hint_cost(), 20, "заказ дня — цены Баку")
	m.daily_key = ""
	_drop(m)
	return ok()


## Нет сети или Google не показывает рекламу — цена не растёт.
func test_price_stays_when_ads_do_not_reach_player() -> bool:
	var m := _make(30, FakeApi.new())
	m.ads._on_consent(true, false)
	m.ads._on_load_failed(2, "no network")
	for k in 3:
		var was: int = m.money
		m.ask_master()
		check(not m.helper.btn_ad.visible, "ролика нет — кнопки нет")
		m.hint()
		check_eq(was - m.money, 20, "подсказка %d — по начальной цене" % (k + 1))
	_drop(m)
	return ok()


## Цена на кнопке и списание не расходятся, даже если ролик загрузился при открытой панели.
func test_quote_is_kept() -> bool:
	var m := _make(30, FakeApi.new())
	m.ads._on_consent(true, false)
	m.ads._on_load_failed(2, "no network")
	m.hint()
	m.ask_master()
	check(m.helper.btn_move.text.contains("20"), "без рекламы — 20")
	m.ads._on_loaded()
	check_eq(m.hint_cost(), 40, "теперь цена была бы 40")
	var was: int = m.money
	m.helper.btn_move.pressed.emit()
	check_eq(was - m.money, 20, "но берём обещанные 20")
	_drop(m)
	return ok()


func test_ad_gives_free_move() -> bool:
	var api := FakeApi.new()
	var m := _make(30, api)
	_ready_ad(m)
	m.money = 0
	m.ask_master()
	check(m.helper.btn_ad.visible and m.helper.btn_move.disabled, "монет нет, но ролик есть")
	m.helper.btn_ad.pressed.emit()
	check(api.log.has("show"), "ролик показан")
	check_eq(m.moves, 0, "пока ролик идёт, хода нет")
	m.ads._on_rewarded()
	check_eq(m.moves, 0, "досмотрел, но ещё не закрыл")
	m.ads._on_closed()
	check(m.moves > 0 and m.hint_used, "закрыл — мастер сделал ход")
	check_eq(m.money, 0, "монеты не тронуты")
	check_eq(m.ads_today(), 1, "ролик посчитан")
	check(m.hint_paid.is_empty(), "ролик цену не поднимает")
	check(api.log.has("load"), "следующий ролик загружается")
	_drop(m)
	return ok()


func test_no_reward_without_watching() -> bool:
	var m := _make(30, FakeApi.new())
	_ready_ad(m)
	m.ask_master()
	m.hint_by_ad()
	check(not m.hint_by_ad(), "второй раз тот же ролик не показать")
	m.ads._on_closed()
	check_eq(m.moves, 0, "закрыл раньше — награды нет")
	check_eq(m.ads_today(), 0, "и ролик не посчитан")
	_ready_ad(m)
	m.hint_by_ad()
	m.ads._on_show_failed("x")
	check_eq(m.moves, 0, "не показался — награды нет")
	check_eq(m.toast.text, m.texts.ui("ads_failed"), "сказали игроку")
	# у сторонних сетей награда бывает после закрытия
	_ready_ad(m)
	m.hint_by_ad()
	m.ads._on_closed()
	m.ads._on_rewarded()
	check(m.moves > 0, "поздняя награда не потеряна")
	_drop(m)
	return ok()


func test_daily_limit() -> bool:
	var m := _make(30, FakeApi.new())
	_ready_ad(m)
	m.ads_day = {"day": Daily.today_key(), "n": 5}
	check(not m.can_watch_ad(), "пять роликов в день")
	m.ask_master()
	check(not m.helper.btn_ad.visible, "кнопки нет")
	m.hint()
	m.ads._on_load_failed(2, "no network")
	check_eq(m.hint_cost(), 40, "лимит выбран — цена растёт и дальше")
	m.ads_day = {"day": "2020-01-01", "n": 5}
	_ready_ad(m)
	check(m.can_watch_ad(), "новый день — снова можно")
	_drop(m)
	return ok()


func test_ad_expires_and_retries() -> bool:
	var api := FakeApi.new()
	var a := Ads.new()
	var now := [1000000]
	a.clock = func(): return now[0]
	a.start(api, Config.TEST_IDS)
	a.wake()
	a.wake()
	check_eq(api.log.size(), 1, "запуск один")
	a._on_consent(true, true)
	check(a.privacy_required, "нужна кнопка настроек рекламы")
	a._on_loaded()
	check(a.ready_to_show(), "готов")
	now[0] += 56 * 60 * 1000
	check(not a.ready_to_show(), "через час ролик устарел")
	a.wake()
	check_eq(api.log[-1], "load", "грузим новый")
	a._on_load_failed(2, "")
	var n := api.log.size()
	a.wake()
	check_eq(api.log.size(), n, "сразу не долбим")
	now[0] += 61 * 1000
	a.wake()
	check_eq(api.log.size(), n + 1, "через минуту — снова")
	a.free()
	return ok()


func test_privacy_button_in_settings() -> bool:
	var api := FakeApi.new()
	var m := _make(30, api)
	var has := func() -> bool:
		for b in m.menu._buttons:
			if b.text == m.texts.ui("ads_privacy"):
				return true
		return false
	m.menu.open("settings")
	check(not has.call(), "не требуется — кнопки нет")
	m.ads._on_consent(true, true)
	check(has.call(), "требуется — появилась сразу")
	m.ads.open_privacy()
	check(api.log.has("privacy"), "открывает окно Google")
	_drop(m)
	return ok()


## Три кнопки мастера помещаются и не налезают друг на друга на всех языках.
func test_three_buttons_fit() -> bool:
	var m := _make(30, FakeApi.new())
	_ready_ad(m)
	for l in OrderTexts.LANGS:
		m.set_lang(l)
		m.hint_paid = {"30": 9}
		m.ask_master()
		var h = m.helper
		check(h.btn_ad.visible, l + ": кнопка ролика есть")
		check(h.btn_ok.position.x + h.btn_ok.size.x < h.btn_move.position.x, l + ": «Понятно» и ход не налезают")
		check(h.btn_move.position.x + h.btn_move.size.x < h.btn_ad.position.x, l + ": ход и ролик не налезают")
		check(h.btn_ad.position.x + h.btn_ad.size.x <= h.size.x - 20, l + ": не вылезает за панель")
		for b in [h.btn_ok, h.btn_move, h.btn_ad]:
			check(b.get_combined_minimum_size().x <= b.size.x, "%s: «%s» не распирает кнопку" % [l, b.text])
			check(b.get_theme_font_size("font_size") >= 18, "%s: «%s» читается (%d)" % [l, b.text, b.get_theme_font_size("font_size")])
		check(h.text_l.get_combined_minimum_size().y <= h.text_l.size.y, l + ": совет не растягивает надпись")
		check(h.text_l.position.y + h.text_l.size.y <= h.note_l.position.y, l + ": совет не заходит на приписку и кнопки")
		m.close_helper()
	_drop(m)
	return ok()
