## Экран игры (прототип). Раскладка под одну руку: сверху треть — только
## информация, поле — в нижних двух третях, кнопки — внизу.
extends Control

const PressureLevel = preload("res://game/logic/pressure_level.gd")
const GameTheme = preload("res://game/ui/game_theme.gd")
const PressureEval = preload("res://game/logic/pressure_eval.gd")
const BoardView = preload("res://game/ui/board_view.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Order = preload("res://game/logic/order.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")
const Daily = preload("res://game/logic/daily.gd")
const Winter = preload("res://game/logic/winter.gd")
const Shop = preload("res://game/logic/shop.gd")
const Coach = preload("res://game/ui/coach.gd")
const Challenge = preload("res://game/logic/challenge.gd")
const UiStyle = preload("res://game/ui/ui_style.gd")
const ResultPopup = preload("res://game/ui/result_popup.gd")
const Pieces = preload("res://game/logic/pieces.gd")
const TUTORIAL := "res://levels/tutorial/lessons.json"
const PixelArt = preload("res://game/ui/pixel_art.gd")
const Themes = preload("res://game/ui/themes.gd")
const OrderCard = preload("res://game/ui/order_card.gd")
const Face = preload("res://game/ui/face.gd")
const HelperPanel = preload("res://game/ui/helper_panel.gd")
const SceneIntro = preload("res://game/ui/scene_intro.gd")
const Advice = preload("res://game/logic/advice.gd")
const Sfx = preload("res://game/ui/sfx.gd")
const Menu = preload("res://game/ui/menu.gd")
const StudioIntro = preload("res://game/ui/studio_intro.gd")
const Tour = preload("res://game/logic/tour.gd")
const PlayGames = preload("res://game/ui/play_games.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const Ads = preload("res://game/ui/ads.gd")
const HintPrice = preload("res://game/logic/hint_price.gd")
const Rival = preload("res://game/logic/rival.gd")
const Tools = preload("res://game/logic/tools.gd")
const Districts = preload("res://game/logic/districts.gd")
const Week = preload("res://game/logic/week.gd")
const Gifts = preload("res://game/logic/gifts.gd")
const Race = preload("res://game/logic/race.gd")
const FRIEND_PARTS := 3   ## деталей за победы над друзьями в день
const CITY_PRIZE := 500  ## все районы города твои

## Высота нижней панели. Экран — 720 px по ширине, на телефоне это ≈ 411 dp,
## так что 1 px ≈ 0,57 dp и кнопка 84 px ≈ 48 dp (минимум для пальца).
const BAR_H := 108.0
const PACK_PATH := "res://levels/packs/proto.json"
const SAVE_PATH := "user://progress.json"
const PAD := 12.0
const BAR_FONT := 21  ## подписи нижних кнопок

var save_path := SAVE_PATH  ## тесты подменяют, чтобы не трогать настоящий прогресс
var levels: Array = []      ## словари уровней (JSON)
var index := 0
var level = null
var start_rots := PackedByteArray()
var week := {}            ## T-100: очки недели {"id", "pts"}
var friend_moves := 0     ## результат друга в этом вызове; 0 — его нет
var friend_day := {}      ## детали за победы над друзьями сегодня: {"day", "n"}
var districts := []       ## T-99: районы, отобранные у Рауфа (номера глав; награда выдана)
var won_cities := []      ## города, где твои все районы
var race := Race.empty()   ## рейтинг и счёт гонок (T-104)
var race_live := {}        ## идёт гонка: {"r": рейтинг соперника}. Есть в сохранении — вышел посреди гонки
var race_opp := {}         ## соперник: {"kind": "bot"|"friend"|"solo", "face", "name", "r", "time"}
var race_end := {}         ## итог для окна: {"won", "delta", "before", "ranks", "t"}
var relay := {}            ## пять заказов подряд (T-106): {"levels", "k", "splits"}; пусто — обычная гонка
var _prize := {}           ## подарок за них, ещё не показан: {"kind", "name", "line"}
var _race_next := {}       ## соперник гонки, которую сейчас готовим
var _race_on := false      ## часы идут
var _race_t0 := 0          ## когда нажали «Старт», мс
var _race_recent := []     ## последние поля гонок
var _race_shown := -1      ## десятая секунды, которая уже на часах
var _gift := -1           ## подарок босса, который только что получен: окно после победы (T-102)
var _special := -1        ## особый подарок (Gifts.SPECIAL), который только что получен (T-105)
var _captured := -1       ## район, который только что стал твоим: окно после победы
var parts := 0            ## T-98: детали, из которых собирают инструменты
var tools := Tools.empty()  ## собранные и купленные инструменты
var placing := ""         ## выбирает место для инструмента: "pump" / "torch"
var tool_used := {}       ## что поставлено в этом заказе: {"kind", "cell"}
var _tool_spent := false  ## заказ выполнен — инструмент потрачен
var _parts_won := 0       ## деталей за этот заказ (для окна победы)
var rival := 0            ## T-97: за сколько поворотов этот заказ сделает Рауф; 0 — его тут нет
var _rival_done := false  ## он уже закончил и похвастался
var start_ice := []  ## T-52: замёрзшие трубы в начале заказа (для «Заново»)
var undo_stack := PackedInt32Array()
var result := {}
var won := false
var moves := 0        ## поворотов: касание +1, «Отменить» −1, «Заново» — 0
var money := 0        ## кошелёк мастера, сохраняется
var paid := false     ## оплата за текущий заказ уже начислена
const HINT_COST := 20 ## цена хода мастера, пока рекламы в игре нет (T-90: с рекламой — hint_cost())
const ADS_AFTER := 10  ## столько заказов игрок проходит без рекламы и с постоянной ценой подсказки
const ADS_PER_DAY := 5 ## роликов в день
var hint_paid := {}    ## заказ -> сколько ходов мастера в нём куплено; «Заново» не сбрасывает
var ads_day := {}      ## {day, n} — роликов за сегодня
var _quote := -1       ## цена на кнопке открытой панели мастера: сколько показали, столько и возьмём
var hint_used := false ## в этом заказе брали подсказку — премии не будет
var _sols := []        ## решения текущего уровня (Order.analyze) — считаются при первой подсказке
var daily_key := ""    ## "" — кампания; иначе дата заказа дня, который сейчас играется
var daily_level := {}  ## словарь уровня дня
var daily := {}        ## дата -> {moves, min, bonus, hint}: сыгранные заказы дня
var toast: Label
var _toast_tw: Tween = null
## Пасхалки (T-38, docs/EASTER_EGGS.md)
var clock_hour := -1   ## для тестов: подменить час; -1 — часы телефона
var perfect := 0       ## заказы, решённые ровно за минимум касаний без подсказки (с первого раза)
var gold := false      ## пасхалка «золотые трубы» получена (10 идеальных заказов)
var coach                ## обучение во время игры (T-39)
var tut_lessons := []    ## уроки обучения: уровень + шаги
var tut_lesson := -1     ## текущий урок; -1 — обучения нет
var tut_steps := []      ## шаги на экране сейчас (урок или подсказка к новому условию)
var tut_step := -1
var seen_coach := []
var coach_delay := 0.9
var _challenge_thread: Thread
var popup                ## окна «Заказ выполнен!» / «Почти!» (T-45)
var popup_delay := 0.9   ## пауза перед окном, чтобы увидеть воду и праздник (тесты ставят 0)
var last_stars := 0
var valves := []           ## найденные золотые вентили (номера боссов 0–5)
var chapters_done := []    ## главы, за которые выдана награда
var tickets := []          ## Мировой тур (1.0.13): купленные билеты в города (Баку открыт всегда)
var city := "baku"         ## текущий город тура: «Продолжить» и экран заказов
var home := ""             ## с какого города начал игрок (T-96); "" — ещё не выбрал
var _boss_seen := {}       ## заставка босса показана в этой сессии
var _boss_wait := false    ## окно босса вот-вот откроется или открыто: подсказки ждут
var scenes_seen := []      ## главы, перед которыми сценка «мастер приехал» уже была (1.0.14)
var scene: SceneIntro = null  ## идущая сценка
const VALVE_PRIZE := 50
const CHAPTER_PRIZE := 100
var challenges_made := 0  ## счётчик для новых кодов   ## пауза после победы в уроке (тесты ставят 0)     ## уже показанные подсказки: "bonus", "no_leaks", "max_pipes", …
var owned := ["copper", "blue", "steel", "night"]  ## купленное в Мастерской
var look := {"pipe": "copper", "water": "blue", "board": "steel"}  ## выбранные материал труб, цвет воды и фон поля
const GOLD_AFTER := 10
var order_state := {} ## Order.check для текущего положения
var texts = null
var sound_on := true
var vibration_on := true
## Тесты и скриншоты могут скрыть строку отладки и в отладочной сборке.
var show_debug := true
var settings := {"sound": true, "vibration": true, "left_hand": false, "seen_howto": false, "lang": "", "scenes": true, "seen_ice": false, "numbers": false}
var done := {}             ## индекс уровня -> 1 выполнен, 2 выполнен с премией
var pgs: PlayGames = null  ## вход, достижения, облако (T-55, T-58)
var ads: Ads = null        ## ролик за подсказку (T-90); без плагина выключен
var save_uid := ""         ## метка этой установки игры
var save_rev := 0          ## номер сохранения, растёт
var menu: Menu
var btn_menu: Button
var _players: Array[AudioStreamPlayer] = []
var _prev_ok := 0          ## кранов в норме на прошлом шаге (для «плинк»)
var _prev_hard_fail := false

var board: BoardView
var info: Label
var debug: Label
var card: OrderCard
var helper: HelperPanel  ## мастер-помощник (T-61): совет бесплатно, ход — за монеты
var bg: ColorRect
var btn_undo: Button
var btn_tool: Button      ## «Ящик» (T-98): виден, когда есть что поставить
var btn_reset: Button
var btn_next: Button


func _ready() -> void:
	if board != null:
		return  # уже инициализирован (тесты вызывают _ready вручную)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texts = OrderTexts.new(OrderTexts.detect(OS.get_locale()))
	bg = ColorRect.new()
	bg.color = PixelArt.C["bg"]
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 26)
	info.add_theme_color_override("font_color", PixelArt.C["text"])
	info.autowrap_mode = TextServer.AUTOWRAP_WORD
	info.clip_text = true
	add_child(info)
	for k in 3:
		var pl := AudioStreamPlayer.new()
		add_child(pl)
		_players.append(pl)
	card = OrderCard.new()
	card.texts = texts
	add_child(card)
	toast = Label.new()
	toast.visible = false
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 28)
	toast.add_theme_color_override("font_color", GameTheme.c("light"))
	toast.add_theme_color_override("font_outline_color", GameTheme.c("shade", 0.8))
	toast.add_theme_constant_override("outline_size", 8)
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tb := StyleBoxFlat.new()  # T-107: своя плашка — текст читается на любом фоне
	tb.bg_color = GameTheme.g("glass_dark")
	tb.border_color = GameTheme.g("copper")
	tb.set_border_width_all(3)
	tb.set_corner_radius_all(16)
	tb.anti_aliasing = true
	tb.content_margin_left = 18
	tb.content_margin_right = 18
	tb.content_margin_top = 8
	tb.content_margin_bottom = 8
	toast.add_theme_stylebox_override("normal", tb)
	debug = Label.new()
	debug.add_theme_font_size_override("font_size", 18)
	debug.add_theme_color_override("font_color", PixelArt.C["text_dim"])
	add_child(debug)
	board = BoardView.new()
	add_child(board)
	board.cell_tapped.connect(_on_cell_tapped)
	btn_menu = _icon_button("menu", open_menu)
	btn_undo = _icon_button("undo", undo)
	btn_reset = _icon_button("restart", reset)
	btn_tool = _icon_button("wrench", open_tools)
	btn_tool.visible = false
	btn_next = _icon_button("hint", _next_or_hint)
	helper = HelperPanel.new()
	add_child(helper)
	helper.setup(_button("", func(): board.marks = []), _button("", func(): pass), _button("", func(): pass))
	helper.move_pressed.connect(hint)
	helper.ad_pressed.connect(hint_by_ad)
	ads = Ads.new()
	add_child(ads)
	ads.rewarded.connect(_on_ad_rewarded)
	ads.failed.connect(func(): show_toast(texts.ui("ads_failed")))
	ads.start()
	_apply_lang_texts()
	resized.connect(_layout)
	_layout()
	var pack := _load_pack_levels()
	var start := _load_progress(pack.size())
	if String(settings["lang"]) != "":
		set_lang(String(settings["lang"]))
	load_pack(pack, start)
	_shelf_prize()  # при чтении сохранения заказы ещё не загружены
	if not race_live.is_empty():  # игру закрыли посреди гонки
		_race_abandon()
	apply_settings()
	menu = Menu.new()
	menu.game = self
	add_child(menu)
	popup = ResultPopup.new()
	popup._main = self
	add_child(popup)
	popup.action.connect(_on_popup)
	coach = Coach.new()
	add_child(coach)
	coach.next_pressed.connect(_coach_advance)
	coach.skip_pressed.connect(finish_tutorial)
	add_child(toast)  # поверх всего, и меню тоже
	_layout()
	menu.play_requested.connect(_on_play_requested)
	menu.open("home")
	_maybe_tutorial.call_deferred()
	pgs = PlayGames.new()
	add_child(pgs)
	pgs.state = save_dict
	pgs.cloud_loaded.connect(apply_cloud)
	pgs.sign_in_failed.connect(func(): show_toast(texts.ui("pgs_failed")))
	pgs.changed.connect(func():
		if menu.visible and menu.screen == "settings":
			menu._rebuild())
	ads.changed.connect(func():
		if menu.visible and menu.screen == "settings":
			menu._rebuild())
	pgs.start()
	# Заставка студии — только при настоящем запуске игры. Тесты и tools/screenshot.gd
	# кладут сцену в дерево сами (current_scene у них пустой) и заставку не ждут.
	if is_inside_tree() and get_tree().current_scene == self:
		show_intro()


## Заставка «Active Dream Studio» поверх всего (1.0.11). Касание пропускает.
func show_intro() -> Control:
	var intro: Control = StudioIntro.new()
	add_child(intro)
	# Во весь экран: в 1.0.11 якоря ставились без смещений, размер оставался 0×0 —
	# надпись рисовалась от левого верхнего угла без фона («Dream» и «D I O» поверх меню).
	intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return intro


## Кнопка нижней панели: пиксельная иконка сверху, короткая подпись снизу.
func _icon_button(icon_name: String, cb: Callable) -> Button:
	var b := _button("", cb)
	dress_icon_button(b, icon_name, "normal", BAR_FONT)
	return b


## Кнопка «иконка с контуром над подписью» — один вид у нижней полосы и у кнопок окон.
## Если у кнопки meta "badge" (цена), в углу рисуется ценник.
func dress_icon_button(b: Button, icon_name: String, kind: String, font: int) -> void:
	b.add_theme_font_size_override("font_size", font)
	b.add_theme_constant_override("h_separation", 2)
	# иконка рисуется вручную сверху; встроенная «верхняя» иконка (даже пустая) удваивает
	# минимальную высоту, и кнопка вылезала за низ экрана
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.set_meta("bar", true)
	b.set_meta("bar_font", font)
	b.set_meta("icon_name", icon_name)
	_set_icon(b, icon_name)
	_style(b, kind)
	if not b.has_meta("badge_hooked"):
		b.set_meta("badge_hooked", true)
		b.draw.connect(func(): _draw_bar_extras(b))


func _set_icon(b: Button, icon_name: String) -> void:
	var tex := PixelArt.ui_icon_outlined(icon_name, UiStyle.text_color(), GameTheme.g("outline"), 3, 2)
	if b.get_meta("bar", false):
		# иконку рисуем сами (_draw_bar_extras): встроенная иконка Button раздувает
		# минимальную высоту, и кнопка вылезала за низ экрана
		b.icon = null
		b.set_meta("top_icon", tex)
	else:
		b.icon = tex
	b.add_theme_color_override("icon_disabled_color", GameTheme.c("light", 0.3))


func _style(b: Button, kind: String) -> void:
	var bar: bool = b.get_meta("bar", false)
	UiStyle.apply(b, kind, String(b.get_meta("icon_name", "")), int(b.get_meta("bar_font", BAR_FONT)) if bar else 0)
	if bar:  # T-60: иконка ниже блика стекла, подпись у нижнего края
		for k in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sb = b.get_theme_stylebox(k)
			if sb is StyleBoxFlat:
				# место под иконку (7..45); снизу 11 — толстый контур стекла: до 1.0.13 было 4,
				# и он срезал низ подписи («Заново», хвостики у «р», «щ»)
				sb.content_margin_top = 43
				sb.content_margin_bottom = 11


## Ценник подсказки «20 🪙» — значок в углу кнопки, чтобы слово «Подсказка» было крупным.
func _draw_bar_extras(b: Button) -> void:
	var tex: Texture2D = b.get_meta("top_icon", null)
	if tex != null:
		var a := 0.3 if b.disabled else 1.0
		b.draw_texture(tex, Vector2(roundf((b.size.x - tex.get_width()) / 2.0), 7), GameTheme.c("light", a))
	var price := String(b.get_meta("badge", ""))
	if price == "":
		return
	var font := b.get_theme_font("font")
	var fs := 20
	var tw := font.get_string_size(price, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(b.size.x - tw - 30, -14, tw + 22, 32)
	var sb := StyleBoxFlat.new()
	sb.bg_color = GameTheme.g("outline")
	sb.border_color = GameTheme.c("gold")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(16)
	sb.anti_aliasing = true
	b.draw_style_box(sb, r)
	var col := GameTheme.c("text") if b == btn_tool or money >= hint_cost() else GameTheme.c("danger")
	b.draw_string(font, Vector2(r.position.x + 11, r.position.y + 23), price, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 34)
	var st := PixelArt.button_styles()
	for k in st:
		b.add_theme_stylebox_override(k, st[k])
	b.add_theme_color_override("font_color", UiStyle.text_color())
	b.add_theme_color_override("font_pressed_color", UiStyle.text_color())
	b.add_theme_color_override("font_hover_color", UiStyle.text_color())
	b.add_theme_color_override("font_disabled_color", Color(UiStyle.text_color(), 0.45))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	press_anim(b)
	add_child(b)
	return b


## «Живая» кнопка: при нажатии чуть сжимается и пружинит обратно.
static func press_anim(b: Button) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.button_down.connect(func():
		if b.is_inside_tree():
			b.create_tween().tween_property(b, "scale", Vector2(0.94, 0.94), 0.06))
	b.button_up.connect(func():
		if b.is_inside_tree():
			b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE, 0.22))


## Пак прототипа (levels/packs/proto.json); если его нет — три примера из GAME_DESIGN.
func _load_pack_levels() -> Array:
	if FileAccess.file_exists(PACK_PATH):
		var p = JsonIo.read(PACK_PATH)
		if p is Dictionary and p.has("levels") and not p["levels"].is_empty():
			return p["levels"]
	var out := []
	for e in JsonIo.read("res://tests/fixtures/examples.json"):
		out.append(e["level"])
	return out


func load_progress(n: int) -> int:
	return _load_progress(n)


func _load_progress(n: int) -> int:
	if not FileAccess.file_exists(save_path):
		return 0
	var d = JsonIo.read(save_path)
	if d is Dictionary:
		_apply_save(d)
		return clampi(int(d.get("index", 0)), 0, maxi(0, n - 1))
	return 0


## Разложить сохранение (файл или облако) по полям. index — отдельно, у вызывающего.
func _apply_save(d: Dictionary) -> void:
	save_uid = String(d.get("uid", save_uid))
	save_rev = int(d.get("rev", save_rev))
	money = int(d.get("money", 0))
	done = {}
	for k in d.get("done", {}):
		done[int(k)] = int(d["done"][k])
	daily = d.get("daily", {})
	perfect = int(d.get("perfect", 0))
	gold = bool(d.get("gold", false))
	owned = Array(d.get("owned", owned))
	for id in Shop.free_ids():  # новое бесплатное (фоны, 1.0.14) — и в старых сохранениях
		if not owned.has(id):
			owned.append(id)
	seen_coach = Array(d.get("seen_coach", []))
	if not d.has("race") and not Dictionary(d.get("done", {})).is_empty():  # играл до 1.1.0: новое для него — только районы и гонка
		for id in ["shop", "daily", "winter", "challenge"]:
			for k in ["new_" + id, "home_" + id]:
				if not seen_coach.has(k):
					seen_coach.append(k)
	valves = Array(d.get("valves", [])).map(func(v): return int(v))
	chapters_done = Array(d.get("chapters_done", [])).map(func(v): return int(v))
	scenes_seen = Array(d.get("scenes_seen", [])).map(func(v): return int(v))
	# до 1.1.0 деталей не было: отдаём за прежние победы (премия — это и есть «обошёл Рауфа»)
	var beaten := done.values().filter(func(v): return int(v) >= 2).size()
	parts = int(d.get("parts", mini(beaten, Tools.BACKFILL)))
	tools = Tools.empty()
	var td: Dictionary = d["tools"] if d.get("tools") is Dictionary else {}
	for k in Tools.KINDS:
		tools[k] = int(td.get(k, 0))
	var n_ch := levels.size() / 10 if not levels.is_empty() else 11
	# до 1.1.0 районов не было: прежние победы засчитываются без окон и наград
	districts = Array(d.get("districts", Districts.owned(done, 0, n_ch))).map(func(v): return int(v))
	week = {"id": int(d["week"].get("id", -1)), "pts": int(d["week"].get("pts", 0))} if d.get("week") is Dictionary else {}
	friend_day = {"day": String(d["friend_day"].get("day", "")), "n": int(d["friend_day"].get("n", 0))} if d.get("friend_day") is Dictionary else {}
	won_cities = Array(d.get("won_cities", ["baku"] if _all_mine("baku") else [])).map(func(v): return String(v))
	tickets = Array(d.get("tickets", [])).map(func(v): return String(v))
	race = Race.load_from(d.get("race"))
	race_live = d["race_live"] if d.get("race_live") is Dictionary else {}
	_shelf_prize()  # полка могла собраться до 1.1.0 или на другом телефоне
	hint_paid = {}
	for k in d.get("hint_paid", {}):
		hint_paid[String(k)] = int(d["hint_paid"][k])
	ads_day = {"day": String(d["ads_day"].get("day", "")), "n": int(d["ads_day"].get("n", 0))} if d.get("ads_day") is Dictionary else {}
	city = String(d.get("city", "baku"))
	if not has_ticket(city):
		city = "baku"
	home = String(d.get("home", ""))
	if not Tour.known(home):  # играл до T-96 — начинал в Баку
		home = "baku" if not done.is_empty() or bool(Dictionary(d.get("settings", {})).get("seen_howto", false)) else ""
	_apply_home()
	var lk: Dictionary = d.get("look", {})
	for k in look:
		if lk.has(k) and owned.has(lk[k]):
			look[k] = String(lk[k])
	var st: Dictionary = d.get("settings", {})
	for k in settings:
		if st.has(k):
			settings[k] = String(st[k]) if k == "lang" else bool(st[k])


## Язык: из настроек, а если не выбран — язык телефона.
func set_lang(l: String) -> void:
	settings["lang"] = l
	texts = OrderTexts.new(l if l != "" else OrderTexts.detect(OS.get_locale()))
	texts.dial = not settings["numbers"]
	card.texts = texts
	_apply_lang_texts()
	if level != null:
		_refresh()
		_layout()  # высота карточки зависит от длины текстов


func _apply_lang_texts() -> void:
	btn_undo.text = texts.ui("btn_undo")
	btn_reset.text = texts.ui("btn_restart")
	btn_menu.text = texts.ui("btn_menu")
	btn_tool.text = texts.ui("btn_tool")
	for b in [btn_undo, btn_reset, btn_menu, btn_tool]:
		UiStyle.fit(b)  # подписи крупные — подогнать сразу, не ждать перерисовки
	_update_next_button()


## Правая кнопка: пока заказ не выполнен — «Подсказка» (позвать мастера, бесплатно), потом — «Дальше».
func _update_next_button() -> void:
	if btn_tool != null:
		var show_tool: bool = tools_known() and daily_key == "" and tut_lesson < 0 and level != null and not level.order.is_empty()
		btn_tool.set_meta("badge", "×%d" % tools_total() if tools_total() > 0 else "+")
		btn_tool.disabled = fit_tools().is_empty()
		if btn_tool.visible != show_tool:
			btn_tool.visible = show_tool
			_layout_bar()
		btn_tool.queue_redraw()
	if btn_next == null:
		return
	var hint_mode: bool = level != null and not won and not level.order.is_empty()
	var icon := "next"
	var kind := "normal"
	if tut_lesson >= 0:  # в уроке подсказка не нужна, «Дальше» ведёт наставник
		btn_next.text = texts.ui("btn_next")
		btn_next.disabled = true
	elif hint_mode:
		btn_next.text = texts.ui("btn_hint")  # совет мастера бесплатный — без ценника (T-61)
		btn_next.disabled = is_race()  # в гонке — сам
		icon = "hint"
		kind = "hint"
	elif is_shareable() and won:
		btn_next.text = texts.ui("btn_share")
		btn_next.disabled = false
		icon = "share"
		kind = "primary"
	else:
		btn_next.text = texts.ui("btn_next")
		btn_next.disabled = not won
		kind = "primary" if won else "normal"
	btn_next.set_meta("badge", "")
	btn_next.add_theme_font_size_override("font_size", BAR_FONT)
	if btn_next.get_meta("icon_name", "") != icon:
		btn_next.set_meta("icon_name", icon)
		_set_icon(btn_next, icon)
	_style(btn_next, kind)


func _next_or_hint() -> void:
	if is_race():
		share_race()
	elif won and is_challenge():
		share_challenge()
	elif won and is_daily():
		share_daily()
	elif won:
		next_level()
	elif helper.visible:
		close_helper()
	else:
		ask_master()


## Первый уровень подсказки (T-61): мастер говорит, что не так, и показывает место.
## Трубы не крутит, денег не берёт, премию не отнимает.
func ask_master() -> bool:
	if level == null or won or level.order.is_empty() or tut_lesson >= 0 or is_race() or (coach != null and coach.visible):
		return false
	var a := Advice.advise(level, level.order, result)
	if a.is_empty():
		return false
	board.marks = a["cells"]
	if ads_on():
		ads.wake()  # ролик мог устареть, пока игрок думал
	_quote = hint_cost()
	var ad := can_watch_ad()
	helper.open(texts.ui("helper_name"), texts.advice(a), texts.ui("btn_ok"),
		texts.ui("helper_move_short" if ad else "helper_move", {"cost": _quote}), texts.ui("helper_note"), money >= _quote,
		texts.ui("helper_ad") if ad else "")
	play("plink")
	return true


func close_helper() -> void:
	_quote = -1
	helper.close()
	board.marks = []


## ---------- Цена хода мастера и ролик вместо монет (T-90) ----------

## Заказ, в котором считаем купленные ходы: номер в кампании или ключ заказа дня / вызова.
func _hint_key() -> String:
	return daily_key if daily_key != "" else str(index)


## Реклама есть в сборке, и игрок уже не новичок (в проверочной сборке — сразу).
func ads_on() -> bool:
	return ads != null and ads.enabled() and (done.size() >= ADS_AFTER or OS.has_feature(Ads.Config.TEST_FEATURE))


func ads_today() -> int:
	return int(ads_day.get("n", 0)) if String(ads_day.get("day", "")) == Daily.today_key() else 0


func can_watch_ad() -> bool:
	return ads_on() and ads_today() < ADS_PER_DAY and ads.ready_to_show()


## Цена следующего хода. Растёт, только если вместо монет можно посмотреть ролик (или дневные
## ролики уже кончились): без сети и там, где рекламы нет, остаётся начальной для города.
func hint_cost() -> int:
	if not ads_on():
		return HINT_COST
	var c := "baku" if daily_key != "" else Tour.city_of(index)
	var grows: bool = ads.reachable() or ads_today() >= ADS_PER_DAY
	return HintPrice.price(c, int(hint_paid.get(_hint_key(), 0)) if grows else 0)


func hint_by_ad() -> bool:
	if level == null or won or level.order.is_empty() or tut_lesson >= 0 or not can_watch_ad():
		return false
	return ads.show_rewarded()


## Ролик досмотрен: ход мастера бесплатно. Ходить некуда — отдаём монетами, награда не пропадает.
func _on_ad_rewarded() -> void:
	ads_day = {"day": Daily.today_key(), "n": ads_today() + 1}
	if not _master_move(0):
		money += hint_cost()
		save_progress()
		if level != null:
			_update_info()


## Второй уровень — ход мастера: за монеты (hint_cost) одна труба встаёт как в ближайшем решении,
## выполняющем условие клиента. Премия за этот заказ после подсказки не даётся.
func hint() -> bool:
	return _master_move(_quote if _quote >= 0 else hint_cost())


## ---------- Инструменты (T-98) ----------

func tools_total() -> int:
	return tools.values().reduce(func(a, b): return a + b, 0)


## Инструменты, которые есть и которые можно поставить в этом заказе. Заказ дня и вызов — для всех
## одинаковы, поэтому там без инструментов.
func usable_tools() -> Array:
	return fit_tools().filter(func(k): return int(tools[k]) > 0)


## Инструменты, которым в этом заказе есть место, — даже если в ящике их сейчас нет (T-103).
func fit_tools() -> Array:
	if level == null or won or daily_key != "" or tut_lesson >= 0 or level.order.is_empty() or not tool_used.is_empty():
		return []
	return Tools.KINDS.filter(func(k): return not Tools.targets(level, k).is_empty())


## T-107: главная открывается постепенно — сколько заказов надо сделать, чтобы появилась кнопка.
## Кто этим уже пользовался, видит её и раньше.
const UNLOCK := {"map": 3, "shop": 3, "daily": 5, "winter": 5, "race": 3, "challenge": 10}  # гонка рано: в неё приходят из роликов


func unlocked(id: String) -> bool:
	if done.size() >= int(UNLOCK.get(id, 0)):
		return true
	match id:
		"shop":
			return owned.any(func(x): return not Shop.item(x).is_empty() and Shop.price(x) != 0)
		"daily":
			return daily.keys().any(func(k): return not String(k).contains(":"))
		"winter":
			return Winter.done_count(daily) > 0
		"race":
			return int(race["n"]) > 0
		"challenge":
			return daily.keys().any(func(k): return String(k).begins_with("challenge:"))
	return false


## Кнопка открылась, но игрок в неё ещё не заходил — точка на ней.
func is_new(id: String) -> bool:
	return unlocked(id) and not seen_coach.has("new_" + id)


func mark_seen(id: String) -> void:
	if is_new(id):
		seen_coach.append("new_" + id)
		save_progress()


## Один раз сказать, что появилось на главной.
func announce_new() -> void:
	var names := PackedStringArray()
	for id in UNLOCK:
		if id == "winter" and not Winter.active(Daily.today_key()):
			continue
		if unlocked(id) and not seen_coach.has("home_" + id):
			seen_coach.append("home_" + id)
			names.append(texts.ui({"map": "map_title", "shop": "btn_shop", "daily": "home_daily", "winter": "tile_winter", "race": "icon_race", "challenge": "icon_challenge"}[id]))
	if names.is_empty():
		return
	save_progress()
	show_toast(texts.ui("home_new", {"list": ", ".join(names)}))
	toast.set_meta("home", true)


## Игрок уже знает про инструменты: был хоть один или деталей хватило на первый (T-103).
## С этого момента «Ящик» не пропадает: кончились — там же и купит.
func tools_known() -> bool:
	return tools_total() > 0 or can_craft() or seen_coach.has("tool") or seen_coach.has("box")


func open_tools() -> void:
	if placing != "":
		stop_placing()
		return
	var fit := fit_tools()
	if fit.is_empty():
		return
	close_helper()
	if fit.size() == 1 and int(tools[fit[0]]) > 0:
		start_placing(fit[0])
		return
	_tools_popup(fit, texts.ui("tools_pick"))


## Окно ящика (T-103): что есть — взять, чего нет — купить за монеты или собрать из деталей.
func _tools_popup(fit: Array, line: String, bad := false) -> void:
	var items := []
	var buttons := []  # [подпись, действие, вид, строка, место в строке, мест в строке]
	for r in fit.size():
		var k: String = fit[r]
		items.append({"kind": k, "name": texts.ui("tool_" + k), "have": int(tools[k]), "note": texts.ui("tool_have", {"n": int(tools[k])})})
		if int(tools[k]) > 0:
			buttons.append([texts.ui("tool_take"), "tool_" + k, "primary", r, 0, 1])
		else:
			buttons.append([OrderTexts.money(int(Tools.PRICE[k])), "buy_" + k, "hint" if money >= int(Tools.PRICE[k]) else "normal", r, 0, 2])
			buttons.append([texts.ui("tool_make", {"n": Tools.PARTS[k]}), "craft_" + k, "primary" if parts >= int(Tools.PARTS[k]) else "normal", r, 1, 2])
	buttons.append([texts.ui("btn_close"), "close", "normal"])
	popup.open("tools", {"title": texts.ui("tools_title"), "line": line, "bad": bad, "tools": items,
		"purse": "%s   %s" % [OrderTexts.money(money), texts.ui("parts_have", {"n": parts})]}, buttons)


## Купить прямо на заказе — и сразу выбирать место. Не хватает — окно остаётся и говорит, где взять.
func _tool_deal(kind: String, coins: bool) -> void:
	var lack := int(Tools.PRICE[kind]) - money if coins else int(Tools.PARTS[kind]) - parts
	if lack > 0:
		vibrate(20)
		_tools_popup(fit_tools(), texts.ui("tool_short" if coins else "tool_short_parts", {"n": lack}), true)
		return
	if get_tool(kind, coins):
		popup.close()
		start_placing(kind)


func start_placing(kind: String) -> void:
	close_helper()
	placing = kind
	board.targets = Tools.targets(level, kind)
	board.queue_redraw()
	show_toast(texts.ui("tool_place_" + kind))


func stop_placing() -> void:
	placing = ""
	board.targets = []
	board.queue_redraw()


## Касание поля, пока выбираем место. Мимо — просто отмена, инструмент остаётся.
func _place_tool(i: int) -> bool:
	var kind := placing
	var fits: bool = board.targets.has(i)
	stop_placing()
	if not fits:
		return false
	Tools.use(level, kind, i)
	tool_used = {"kind": kind, "cell": i}
	if kind == "torch":
		start_ice.erase(i)  # «Заново» не замораживает обратно
		board.animate_thaw(i)
	else:
		board.highlight(i)
	play("coin")
	vibrate(25)
	_refresh()
	return true


## Собрать из деталей (coins = false) или купить за монеты.
func get_tool(kind: String, coins: bool) -> bool:
	if coins:
		if money < int(Tools.PRICE[kind]):
			show_toast(texts.ui("not_enough", {"n": int(Tools.PRICE[kind]) - money}))
			return false
		money -= int(Tools.PRICE[kind])
	else:
		if parts < int(Tools.PARTS[kind]):
			show_toast(texts.ui("parts_short", {"n": int(Tools.PARTS[kind]) - parts}))
			return false
		parts -= int(Tools.PARTS[kind])
	tools[kind] = int(tools[kind]) + 1
	if not seen_coach.has("box"):
		seen_coach.append("box")
	play("coin")
	show_toast(texts.ui("tool_got", {"name": texts.ui("tool_" + kind)}))
	save_progress()
	if level != null:
		_update_next_button()
	return true


## Деталей хватает хотя бы на один инструмент — точка на кнопке «Мастерская».
func can_craft() -> bool:
	return Tools.KINDS.any(func(k): return parts >= int(Tools.PARTS[k]))


func _master_move(cost: int) -> bool:
	if level == null or won or level.order.is_empty() or money < cost or tut_lesson >= 0 or is_race():
		return false
	if _sols.is_empty():
		var stored: Array = _cur_dict().get("winners", [])
		_sols = Order.from_rots(level, Order.decode_rots(stored)) if not stored.is_empty() else Order.analyze(level)
	var h: Dictionary = Order.hint(level, level.order, _sols, result.get("wet", PackedByteArray()))
	if h.is_empty():
		return false
	var i: int = h["cell"]
	if level.is_iced(i):  # подсказка сама скалывает лёд
		level.thaw(i)
		undo_stack.append(-(i + 1))
		moves += 1
	var guard := 0
	while level.rots[i] != int(h["rot"]) and guard < 4:
		level.rotate_cell(i)
		undo_stack.append(i)
		moves += 1
		guard += 1
	money -= cost
	if cost > 0 and ads_on():
		hint_paid[_hint_key()] = int(hint_paid.get(_hint_key(), 0)) + 1
	hint_used = true
	board.animate_rotate(i)
	board.highlight(i)
	play("coin")
	vibrate(20)
	save_progress()
	_refresh()
	return true


func save_progress() -> void:
	save_rev += 1
	JsonIo.write(save_path, save_dict())
	if pgs != null:
		pgs.progress_saved()


## Всё сохранение одним словарём: в файл, в облако и для достижений.
func save_dict() -> Dictionary:
	if save_uid == "":
		save_uid = "%08x%08x" % [randi(), randi()]
	var dd := {}
	for k in done:
		dd[str(k)] = done[k]
	return {"index": index, "total": levels.size(), "money": money, "done": dd, "settings": settings, "daily": daily, "perfect": perfect, "gold": gold, "owned": owned, "look": look, "seen_coach": seen_coach, "valves": valves, "chapters_done": chapters_done, "scenes_seen": scenes_seen, "tickets": tickets, "city": city, "home": home, "parts": parts, "tools": tools, "districts": districts, "won_cities": won_cities, "week": week, "friend_day": friend_day, "race": race, "race_live": race_live, "hint_paid": hint_paid, "ads_day": ads_day, "uid": save_uid, "rev": save_rev}


## Пришло облачное сохранение (другой телефон или переустановка): взять лучшее из двух.
func apply_cloud(cloud: Dictionary) -> void:
	var local := save_dict()
	if not CloudMerge.needed(local, cloud):
		return
	var had := done.size()
	var all := CloudMerge.merge(local, cloud)
	_apply_save(all)
	save_uid = String(local["uid"])
	# заказ на экране не подменяем: иначе оплата ушла бы другому заказу
	if menu.visible:
		index = clampi(int(all.get("index", index)), 0, maxi(0, levels.size() - 1))
	apply_settings()
	save_progress()
	if level != null:
		_update_info()
	if menu.visible and menu.screen == "start" and home != "":  # выбирать город уже не нужно
		menu.open("home")
	elif menu.visible and menu.screen != "challenge":  # там игрок может вводить код
		menu._rebuild()
	if done.size() > had:
		show_toast(texts.ui("pgs_restored"))


## --- для меню ---
func level_status(i: int) -> int:
	return int(done.get(i, 0))


func solved_count() -> int:
	return done.size()


## Открыты все выполненные и следующий за последним выполненным.
func unlocked_count() -> int:
	var hi := -1
	for k in done:
		hi = maxi(hi, int(k))
	return mini(levels.size(), hi + 2)


## Заказ открыт (1.0.13): город доступен и внутри города открыт по очереди —
## выполненные и следующий за последним выполненным в этом городе.
func is_open(i: int) -> bool:
	if i < 0 or i >= levels.size():
		return false
	var c := Tour.city_of(i)
	if not has_ticket(c):
		return false
	var sp := Tour.span(c, levels.size())
	var hi := sp.x - 1
	for k in done:
		if int(k) >= sp.x and int(k) < sp.y:
			hi = maxi(hi, int(k))
	return i <= hi + 1


## Первый невыполненный открытый заказ текущего города.
func next_unsolved() -> int:
	var sp := Tour.span(city, levels.size())
	for i in range(sp.x, sp.y):
		if not done.has(i) and is_open(i):
			return i
	if Tour.city_of(index) == city:
		return clampi(index, sp.x, maxi(sp.x, sp.y - 1))
	return clampi(sp.x, 0, levels.size() - 1)


## ---------- город, с которого начал игрок (T-96) ----------

## Первые заказы идут не в Баку, а в выбранном городе.
func skinned() -> bool:
	return home != "" and home != "baku"


## Игрок ещё не прошёл первые заказы своего города.
func start_left() -> bool:
	if not skinned():
		return false
	for k in Tour.START:
		if not done.has(k):
			return true
	return false


## Город, который видит игрок: на главной, в карточке тура, в сценке.
func shown_city() -> String:
	return home if city == "baku" and start_left() else city


## Заказы показанного города: [первый, после последнего).
func shown_span() -> Vector2i:
	return Vector2i(0, Tour.START) if city == "baku" and start_left() else Tour.span(city, levels.size())


func chapter_name(ch: int) -> String:
	if ch == 0 and skinned():
		return texts.ui("city_" + home)
	var names: Array = texts.ui_list("chapters")
	return String(names[ch]) if ch < names.size() else str(ch + 1)


## Выбор на первом экране. Прогресс не трогает: заказы те же, меняются клиенты.
func choose_home(id: String) -> void:
	if not Tour.known(id):
		return
	home = id
	city = "baku"
	_apply_home()
	save_progress()
	_load_current()


func _apply_home() -> void:
	for k in mini(Tour.START, levels.size()):
		var o: Dictionary = levels[k].get("order", {})
		if o.is_empty():
			continue
		if skinned():
			o["start"] = {"city": home, "k": k}
		else:
			o.erase("start")


## В свой город билет бесплатный: заказы его главы игрок уже ждёт.
func ticket_price(id: String) -> int:
	return 0 if id == home else Tour.price(id)


func has_ticket(id: String) -> bool:
	return id == "baku" or tickets.has(id)


## Выполнено заказов в Баку — от этого зависит продажа билета.
func baku_done() -> int:
	var c := 0
	for k in done:
		if int(k) < Tour.get_city("baku")["end"]:
			c += 1
	return c


## Купить билет и переехать. "bought" / "need" (мало заказов в Баку) / "short" (мало монет).
func buy_ticket(id: String) -> String:
	if has_ticket(id):
		set_city(id)
		return "bought"
	if baku_done() < Tour.need(id):
		return "need"
	var price := ticket_price(id)
	if money < price:
		show_toast(texts.ui("not_enough", {"n": price - money}))
		return "short"
	money -= price
	tickets.append(id)
	play("coin")
	set_city(id)
	var hello := "tour_welcome_" + id  # у новых городов своё приветствие и своя деталь
	show_toast(texts.ui(hello if texts.data["ui"].has(hello) else "tour_welcome", {"city": texts.ui("city_" + id), "b": 3}))
	return "bought"


func set_city(id: String) -> void:
	if not has_ticket(id):
		return
	city = id
	save_progress()


func room_of(i: int) -> String:
	var o: Dictionary = levels[i].get("order", {})
	if o.is_empty():
		return Themes.by_index(i)
	return String(texts.client(o).get("theme", Themes.by_index(i)))


func apply_settings() -> void:
	apply_look()
	sound_on = settings["sound"]
	vibration_on = settings["vibration"]
	board.numbers = settings["numbers"]
	if texts.dial == board.numbers:  # тексты с числами или без — вместе с кранами
		texts.dial = not board.numbers
		if level != null:
			_refresh()
	_layout()


func reset_progress() -> void:
	done = {}
	money = 0
	index = 0
	tickets = []
	parts = 0
	tools = Tools.empty()
	districts = []
	won_cities = []
	_captured = -1
	_gift = -1
	_special = -1
	race = Race.empty()
	race_live = {}
	city = "baku"
	scenes_seen = []
	hint_paid = {}
	save_progress()
	_load_current()


func open_menu() -> void:
	if race_running():
		_race_abandon()
	if is_race():
		daily_key = ""
	if popup != null:
		popup.close()
	_drop_scene()
	close_helper()
	if tut_lesson >= 0 or coach.visible:
		# выход в меню посреди обучения = «пропустить»
		coach.hide_coach()
		tut_steps = []
		if tut_lesson >= 0:
			tut_lesson = -1
			settings["seen_howto"] = true
			daily_key = ""
			save_progress()
	menu.open("home")


func _on_play_requested(i: int) -> void:
	_drop_coach()
	menu.close()
	daily_key = ""
	index = clampi(i, 0, levels.size() - 1)
	if has_ticket(Tour.city_of(index)):
		city = Tour.city_of(index)
	_load_current()
	_contextual_coach.call_deferred()


## Заказ дня (T-23): тот же уровень у всех в этот день.
func play_daily(key: String = "") -> void:
	if key == "":
		key = Daily.today_key()
	var d := Daily.level_for(key)
	if d.is_empty():
		return
	_drop_coach()
	daily_key = key
	daily_level = d
	menu.close()
	_load_current()


## Новогодний заказ k (T-52): играется вне кампании, как заказ дня.
func play_winter(k: int) -> void:
	var d := Winter.level(k)
	if d.is_empty():
		return
	_drop_coach()
	daily_key = Winter.key(k)
	daily_level = d
	menu.close()
	_load_current()


## Все новогодние заказы выполнены — «Морозная» вода (один раз).
func _check_winter() -> void:
	if Winter.done_count(daily) >= Winter.COUNT and not owned.has(Winter.PRIZE):
		owned.append(Winter.PRIZE)
		look["water"] = Winter.PRIZE
		apply_look()
		_special = Gifts.GLOBE  # окно подарка — после окна победы


## ---------- Обучение (T-39) ----------

## Два коротких урока на настоящем поле: повернуть трубу, «есть / нужно»,
## протечка и потери напора. Запускается при первом входе и из «Настроек».
func _maybe_tutorial() -> void:
	if home == "" and done.is_empty() and tut_lesson < 0:  # T-96: сначала — откуда начнёшь
		menu.open("start")
	elif not settings.get("seen_howto", false) and tut_lesson < 0:
		start_tutorial()


## Уйти из обучения в другую игру (заказ дня, вызов, кампания) = пропустить его.
func _drop_coach() -> void:
	if coach == null:
		return
	coach.hide_coach()
	tut_steps = []
	if tut_lesson >= 0:
		tut_lesson = -1
		settings["seen_howto"] = true


func start_tutorial() -> void:
	tut_lessons = JsonIo.read(TUTORIAL).get("lessons", [])
	if tut_lessons.is_empty():
		return
	_tut_lesson(0)


func _tut_lesson(k: int) -> void:
	tut_lesson = k
	daily_key = "tutorial:%d" % (k + 1)
	daily_level = JsonIo.ints(tut_lessons[k]["level"])
	menu.close()
	_load_current()
	tut_steps = tut_lessons[k]["steps"]
	tut_step = -1
	_coach_advance()


func finish_tutorial() -> void:
	coach.hide_coach()
	var was := tut_lesson >= 0
	tut_lesson = -1
	tut_steps = []
	if was:
		settings["seen_howto"] = true
		daily_key = ""
		save_progress()
		_on_play_requested(next_unsolved())


## Следующий шаг: окно на цели и реплика; в конце урока — следующий урок.
func _coach_advance() -> void:
	tut_step += 1
	if tut_step >= tut_steps.size():
		coach.hide_coach()
		tut_steps = []
		if tut_lesson >= 0:
			if tut_lesson + 1 < tut_lessons.size():
				_tut_lesson(tut_lesson + 1)
			else:
				finish_tutorial()
		return
	var st: Dictionary = tut_steps[tut_step]
	var args := {"have": _tap_have(), "need": _tap_need(), "h": level.H, "b": level.boost,
		"n": int(level.order.get("bonus", {}).get("n", 0)), "r": rival}
	coach.show_step(_target_rect(String(st["target"])), texts.ui(String(st["text"]), args),
		String(st.get("wait", "")) == "win", texts.ui("coach_next"), texts.ui("coach_skip") if tut_lesson >= 0 else "")
	coach.skip.visible = tut_lesson >= 0


func _tap_have() -> int:
	if result.is_empty() or result["taps"].is_empty() or result["taps"][0] == null:
		return 0
	return int(result["taps"][0])


func _tap_need() -> int:
	return int(level.req[level.taps[0]]) if not level.taps.is_empty() else 0


func _coach_cell() -> int:
	if tut_step < 0 or tut_step >= tut_steps.size():
		return -1
	var tg := String(tut_steps[tut_step]["target"])
	return int(tg.substr(5)) if tg.begins_with("cell:") else -1


func _target_rect(tg: String) -> Rect2:
	if tg.begins_with("cell:"):
		return _board_rect(int(tg.substr(5)))
	match tg:
		"tank":
			for i in level.w * level.h:
				if level.kinds[i] == Pieces.SOURCE:
					return _board_rect(i)
		"tap":
			return _board_rect(level.taps[0])
		"plate":
			var pr: Rect2 = card.row_rect(card.hard_l)
			return Rect2(card.position + pr.position, pr.size)
		"tool":
			return Rect2(btn_tool.position, btn_tool.size)
		"bonus":
			var br: Rect2 = card.row_rect(card.bonus_l)
			return Rect2(card.position + br.position, br.size)
	return Rect2(size / 2.0, Vector2.ONE)


func _board_rect(i: int) -> Rect2:
	var r: Rect2 = board.cell_rect(i)
	return Rect2(board.position + r.position, r.size)


## Какую заглушку показать в подсказке: ту, что нужна в решении, а не лишнюю.
func _coach_cap() -> int:
	var wet: PackedByteArray = PressureEval.evaluate(level, level.masks_for(level.solution), true)["wet"]
	for i in level.w * level.h:
		if level.kinds[i] == Pieces.CAP and wet[i] == 1:
			return i
	return level.kinds.find(Pieces.CAP)


## Подсказка в кампании при первой встрече: премия на 1-м заказе, каждое новое условие.
func _contextual_coach() -> void:
	if tut_lesson >= 0 or daily_key != "" or level == null or level.order.is_empty() or menu.visible:
		return
	if scene != null or _boss_wait:
		return  # идёт сценка или окно босса — подсказка появится после них
	var id := ""
	var target := ""
	var key := ""
	var hard: Dictionary = level.order.get("hard", {})
	var frozen := Array(level.pumps).filter(func(p): return level.is_frozen_pump(p))
	if not frozen.is_empty() and not seen_coach.has("frozen_pump"):  # T-93: Москва
		id = "frozen_pump"
		target = "cell:%d" % int(frozen[0])
		key = "coach_frozen_pump"
	elif not level.pumps.is_empty() and frozen.is_empty() and not seen_coach.has("pump"):
		id = "pump"
		target = "cell:%d" % level.pumps[0]
		key = "coach_pump"
	elif level.kinds.has(Pieces.CAP) and not seen_coach.has("cap"):  # T-94: Лондон
		id = "cap"
		target = "cell:%d" % _coach_cap()
		key = "coach_cap"
	elif not hard.is_empty() and not seen_coach.has(String(hard["type"])):
		id = String(hard["type"])
		target = "plate"
		key = "coach_hard"
	elif rival > 0 and not seen_coach.has("rival"):  # T-97: знакомство с соперником
		seen_coach.append("rival")
		save_progress()
		popup.open("rival", {"title": texts.ui("rival_title"), "line": texts.ui("rival_intro_start" if start_left() else "rival_intro"), "face": Rival.FACE},
			[[texts.ui("btn_accept"), "rival", "primary"]])
		return
	elif not seen_coach.has("bonus") and level.order.has("bonus"):
		id = "bonus"
		target = "bonus"
		key = "coach_bonus"
	elif btn_tool.visible and not btn_tool.disabled and not seen_coach.has("tool"):  # T-98: первый инструмент
		id = "tool"
		target = "tool"
		key = "coach_tool" if tools_total() > 0 else "coach_tool_new"
	if id == "":
		return
	seen_coach.append(id)
	save_progress()
	_coach_one(target, key)


## Одна подсказка на заказе: окно на цели и реплика.
func _coach_one(target: String, key: String) -> void:
	tut_steps = [{"target": target, "text": key}]
	tut_step = -1
	_coach_advance()


## Мастерская: материал труб, цвет воды и фон поля применяются ко всей игре.
func apply_look() -> void:
	PixelArt.pipe_mat = look["pipe"]
	PixelArt.water = look["water"]
	GameTheme.board = String(look.get("board", "steel"))
	bg.color = GameTheme.b(0).darkened(0.35)  # вокруг карточки и кнопок — тот же тон, темнее
	if board != null:
		board.queue_redraw()
	if menu != null:
		menu.queue_redraw()


## Касание по товару: купить (если хватает денег) или выбрать купленное.
## Возвращает "bought" / "selected" / "short".
func shop_tap(id: String) -> String:
	var res := "selected"
	if not owned.has(id):
		if Shop.secret(id):
			return "short"  # открывается только пасхалкой
		var price := Shop.price(id)
		if money < price:
			show_toast(texts.ui("not_enough", {"n": price - money}))
			return "short"
		money -= price
		owned.append(id)
		res = "bought"
		play("coin")
		show_toast(texts.ui("bought"))
	look[Shop.kind(id)] = id
	apply_look()
	save_progress()
	return res


## Заказ дня (а не секретный заказ, который тоже играется «вне кампании»).
func is_daily() -> bool:
	return daily_key != "" and not daily_key.contains(":")  # "secret:…", "tutorial:…" — не заказ дня


## Пасхалка «Мастер»: секретный заказ, вода рисует букву «M».
func play_secret() -> void:
	var d: Dictionary = JsonIo.read("res://levels/secret/master.json")
	if d.is_empty():
		return
	daily_key = "secret:master"
	daily_level = JsonIo.ints(d)
	menu.close()
	_load_current()


## ---------- Окна итога (T-45) ----------

## ★ — выполнено; ★★ — уложился в повороты (премия); ★★★ — ровно за минимум и без подсказки.
func _stars() -> int:
	var st := 1
	if order_state.get("bonus_ok", false):
		st = 2
		if not hint_used and tool_used.is_empty() and moves <= int(level.order.get("min_moves", -1)):
			st = 3
	return st


func _after(sec: float, cb: Callable) -> void:
	if sec > 0.0 and is_inside_tree():
		get_tree().create_timer(sec).timeout.connect(cb)
	else:
		cb.call()


func _show_win(first: bool) -> void:
	if is_race():
		_show_race_end()
		return
	if not won or level == null:
		return
	var c: Dictionary = texts.client(level.order)
	var rows := []
	var total := 0
	if first:
		var base := int(level.order.get("pay", 0))
		rows.append([texts.ui("row_pay"), base])
		total = int(order_state["pay"])
		if order_state.get("bonus_ok", false):
			rows.append([texts.ui("row_bonus"), int(round(base * 0.5))])
		if night_shift():
			rows.append([texts.ui("row_night"), "×2"])
	else:
		rows.append([texts.ui("row_repeat"), ""])
	if rival > 0 and not hint_used:  # счёт с Рауфом: твои повороты и его
		var beat: bool = order_state.get("bonus_ok", false)
		var who := "friend" if is_challenge() else "rival"
		rows.append([texts.ui(who + ("_beat_row" if beat else "_lost_row")), "%d : %d" % [moves, rival], "friend" if is_challenge() else Rival.FACE, "upset" if beat and who == "rival" else "happy"])
	if _parts_won > 0:
		rows.append([texts.ui("row_part"), "+%d (%d)" % [_parts_won, parts]])
	if rival > 0 and daily_key == "" and (_captured >= 0 or not districts.has(index / 10)):  # T-99: сколько осталось до района
		rows.append([texts.ui("row_district", {"name": chapter_name(index / 10)}), "%d / %d" % [mini(Districts.beaten(done, index / 10), Districts.NEED), Districts.NEED]])
	var wl: Label = card.wallet_l
	var target: Vector2 = card.position + wl.position + Vector2(wl.size.x - 20, 10)
	var buttons := []
	var wk := Winter.index_of(daily_key)
	if wk >= 0 and wk + 1 < Winter.COUNT:
		buttons = [[texts.ui("btn_to_menu"), "menu", "normal", "menu"], [texts.ui("btn_next"), "winter_next", "primary"]]
	elif is_shareable():
		buttons = [[texts.ui("btn_to_menu"), "menu", "normal", "menu"], [texts.ui("btn_share"), "share", "primary"]]
	elif daily_key != "":
		buttons = [[texts.ui("btn_to_menu"), "menu", "primary"]]
	else:
		buttons = [[texts.ui("btn_again"), "again", "normal", "restart"], [texts.ui("btn_next"), "next", "primary"]]
	if _special >= 0:
		buttons = [[texts.ui("btn_next"), "special", "primary"]]
	popup.open("win", {"title": texts.ui("win_title"), "line": "«%s»" % c["thanks"], "stars": last_stars, "face": face_key(),
		"rows": rows, "total": total, "coin_target": target}, buttons)


func _show_almost() -> void:
	if won or level == null or not result.get("win", false) or level.order.is_empty():
		return
	if is_race():  # окно съело бы время
		if race_running():
			show_toast(texts.fail_text(Order.measure(level, level.order, result)))
		return
	var meas: Dictionary = Order.measure(level, level.order, result)
	var buttons := [[texts.ui("btn_fix"), "fix", "primary"], [texts.ui("btn_restart"), "restart", "normal", "restart"]]
	buttons.append([texts.ui("btn_hint"), "hint", "hint"])  # совет бесплатный — кнопка есть всегда
	popup.open("almost", {"title": texts.ui("almost_title"), "line": texts.fail_text(meas), "face": face_key()}, buttons)


## Чьё лицо у текущего заказа (T-61).
func face_key() -> String:
	return Face.key_of(level.order, texts.client(level.order))


## Заставка босса: важный клиент, оплата ×2, «Принять вызов».
func _show_boss() -> void:
	if level == null or not level.order.has("boss"):
		return
	if not order_on_screen() or daily_key != "":
		_boss_wait = false
		_boss_seen.erase(index)  # успел уйти в меню за время паузы — покажем в следующий раз
		return
	var c: Dictionary = texts.client(level.order)
	popup.open("boss", {"title": texts.ui("boss_title"), "line": "%s\n«%s»\n%s" % [c["name"], c["complaint"], texts.ui("boss_pay") if done.has(index) or not gift_orders().has(int(level.order["boss"])) else texts.ui("boss_pay_gift")], "face": face_key()},
		[[texts.ui("btn_accept"), "fix", "primary"]])


## Пасхалка босса: «золотой вентиль» на пустой клетке. +50 монет; все вентили — золотая вода.
## Вентилей столько, сколько боссов в паке (6 → 7 с главой «Баилово»). Кто получил воду за 6 — она остаётся.
func _found_valve() -> bool:
	var b := int(level.order["boss"])
	if valves.has(b):
		return false
	valves.append(b)
	money += VALVE_PRIZE
	board.valve = -1
	play("coin")
	vibrate(30)
	var n := boss_count()
	var msg: String = texts.ui("valve_found", {"k": valves.size(), "n": n}) + "\n" + texts.ui("valve_line")
	if valves.size() >= n and not owned.has("goldwater"):
		owned.append("goldwater")
		msg = texts.ui("valves_all", {"n": n})
	show_toast(msg)
	save_progress()
	_update_info()
	return true


## Сколько боссов (и золотых вентилей) в паке.
func boss_count() -> int:
	var n := 0
	for d in levels:
		if d.get("order", {}).has("boss"):
			n += 1
	return maxi(n, 1)


## Все районы города твои (T-99).
func _all_mine(id: String) -> bool:
	var c := Tour.get_city(id)
	if not c.has("first"):
		return false
	for ch in range(int(c["first"]) / 10, int(c["end"]) / 10):
		if not Districts.mine(done, ch):
			return false
	return true


## Обошёл Рауфа в шестом заказе района — район твой: насос в подарок, окно после победы.
func _check_district() -> void:
	var ch := index / 10
	if districts.has(ch) or not Districts.mine(done, ch):
		return
	districts.append(ch)
	tools["pump"] = int(tools["pump"]) + 1
	_captured = ch


## Сюжет (T-101): кусочек истории за каждый взятый район Баку — по порядку побед, а не районов.
## Районы других городов историю не двигают: концовка — только когда весь Баку твой.
func story_open() -> int:
	return districts.filter(func(ch): return Tour.city_of(ch * 10) == "baku").size()


func story_line(k: int) -> String:
	var l: Array = texts.ui_list("story")
	return String(l[clampi(k, 0, l.size() - 1)])


func _show_captured() -> void:
	var ch := _captured
	_captured = -1
	var id := Tour.city_of(ch * 10)
	var title: String = texts.ui("district_title")
	var baku := id == "baku"
	var line: String = texts.ui(("district_won_start" if ch == 0 and skinned() else "district_won") if baku else "district_won_plain", {"name": chapter_name(ch), "story": story_line(story_open() - 1)})
	if not won_cities.has(id) and _all_mine(id):
		won_cities.append(id)
		money += CITY_PRIZE
		title = texts.ui("city_title", {"city": texts.ui("city_" + id)})
		line = texts.ui("city_won_baku" if baku else "city_won", {"n": CITY_PRIZE})
		play("win")
	save_progress()
	_update_info()
	popup.open("district", {"title": title, "line": line, "face": Rival.FACE},
		[[texts.ui("btn_map"), "map", "normal"], [texts.ui("btn_next"), "next", "primary"]])


## Глава закрыта (все 10 заказов) — награда один раз.
func _check_chapter() -> void:
	if daily_key != "" or levels.size() < 10:
		return
	var ch := index / 10
	if chapters_done.has(ch):
		return
	for i in range(ch * 10, mini(ch * 10 + 10, levels.size())):
		if not done.has(i):
			return
	chapters_done.append(ch)
	money += CHAPTER_PRIZE
	if ch == 0 and skinned():  # свой город пройден — начинается мировой тур
		show_toast(texts.ui("start_done", {"city": texts.ui("city_" + home)}))
	else:
		show_toast(texts.ui("chapter_done", {"name": chapter_name(ch)}))
	save_progress()


## Подарки (T-102): номер подарка -> его заказ в паке.
func gift_orders() -> Dictionary:
	return Gifts.boss_orders(levels)


## Полка Баку: сколько подарков уже есть и сколько всего.
func shelf_count() -> Vector2i:
	var all := gift_orders()
	var sp := Tour.span("baku", levels.size())
	var baku := Gifts.of_span(all, sp.x, sp.y)
	var got := Gifts.have(all, done)
	return Vector2i(baku.filter(func(b): return got.has(b)).size(), baku.size())


## Полка Баку полная — фон «Каспий». true — открыт только что.
func _shelf_prize() -> bool:
	var n := shelf_count()
	if n.y == 0 or n.x < n.y or owned.has(Gifts.PRIZE):
		return false
	owned.append(Gifts.PRIZE)
	return true


## Всё, что стоит на полке: подарки боссов по порядку заказов и особые. Чужого события не показываем:
## зимой виден силуэт шара, после неё — только сам шар, если он есть.
func shelf_ids() -> Array:
	var ids := gift_orders().keys()
	if has_gift(Gifts.GLOBE) or Winter.active(Daily.today_key()):
		ids.append(Gifts.GLOBE)
	ids.append(Gifts.CUP)
	return ids


func has_gift(id: int) -> bool:
	if id == Gifts.GLOBE:
		return owned.has(Winter.PRIZE)
	if id == Gifts.CUP:
		return int(race["five"]) > 0
	return gift_orders().has(id) and done.has(gift_orders()[id])


## Подпись подарка: {"name", "line", "from", "goal"}.
func gift_info(id: int) -> Dictionary:
	if Gifts.SPECIAL.has(id):
		var k := "gift_" + Gifts.kind(id)
		return {"name": texts.ui(k), "line": texts.ui(k + "_line"), "from": texts.ui(k + "_from"), "goal": texts.ui(k + "_goal")}
	if id == 0 and skinned():  # T-96: первого босса игрок встретил в своём городе
		var first: Dictionary = texts.data["start_boss"]
		return {"name": texts.ui_list("gifts")[0], "line": texts.ui("gift_line_start"), "from": "%s\n%s" % [first["name"], texts.ui("city_" + home)], "goal": texts.ui("gift_goal", {"n": 10})}
	var boss: Dictionary = texts.data["bosses"][id]
	return {"name": texts.ui_list("gifts")[id], "line": texts.ui_list("gift_lines")[id], "from": "%s\n%s" % [boss["name"], boss["place"]],
		"goal": texts.ui("gift_goal", {"n": int(gift_orders()[id]) + 1})}


func _show_special() -> void:
	var id := _special
	_special = -1
	var g := gift_info(id)
	popup.open("gift", {"title": texts.ui("gift_title"), "line": "«%s»\n%s" % [g["line"], texts.ui("gift_%s_more" % Gifts.kind(id))], "face": face_key(), "gift": Gifts.kind(id), "gift_name": g["name"]},
		[[texts.ui("btn_to_menu"), "menu", "normal", "menu"], [texts.ui("shop_gifts"), "shelf", "primary"]])


func _show_gift() -> void:
	var b := _gift
	_gift = -1
	var line: String = "«%s»" % gift_info(b)["line"]
	if _shelf_prize():
		line += "\n" + texts.ui("shelf_full")
		play("win")
		save_progress()
	var btns := [[texts.ui("btn_next"), "next", "primary"]]
	if _captured < 0:  # впереди ещё окно района — на полку не уводим
		btns.push_front([texts.ui("shop_gifts"), "shelf", "normal"])
	popup.open("gift", {"title": texts.ui("gift_title"), "line": line, "face": face_key(), "gift": Gifts.KINDS[b], "gift_name": texts.ui_list("gifts")[b]}, btns)


func _on_popup(act: String) -> void:
	match act:
		"again":
			popup.close()
			reset()
		"next":
			popup.close()
			if _gift >= 0:
				_show_gift()
			elif _captured >= 0:
				_show_captured()
			else:
				next_level()
		"map":
			popup.close()
			open_menu()
			menu.open("map")
		"special":
			popup.close()
			_show_special()
		"shelf":
			popup.close()
			if daily_key != "":
				daily_key = ""
			open_menu()
			menu.open_shelf()
		"share":
			_next_or_hint()
		"menu":
			popup.close()
			var to_winter := Winter.index_of(daily_key) >= 0
			if daily_key != "":
				daily_key = ""
			open_menu()
			if to_winter:
				menu.open("winter_orders")
		"winter_next":
			popup.close()
			play_winter(Winter.index_of(daily_key) + 1)
		"fix":
			popup.close()
			if _boss_wait:  # окно босса закрыто — теперь подсказка про новое условие
				_boss_wait = false
				_contextual_coach()
		"tool_pump", "tool_torch":
			popup.close()
			start_placing(act.trim_prefix("tool_"))
		"buy_pump", "buy_torch":
			_tool_deal(act.trim_prefix("buy_"), true)
		"craft_pump", "craft_torch":
			_tool_deal(act.trim_prefix("craft_"), false)
		"close":
			popup.close()
		"race_go":
			_race_go()
		"race_again":
			popup.close()
			if is_five():
				new_five()
			else:
				new_race(true)
		"race_prize":
			popup.close()
			_prize = {}
			_show_race_end()
		"race_share":
			share_race()
		"race_menu":
			popup.close()
			daily_key = ""
			open_menu()
			menu.open("race")
		"rival":
			popup.close()
			_coach_one("bonus", "coach_rival")
		"restart":
			popup.close()
			reset()
		"hint":
			popup.close()
			ask_master()


## ---------- Вызов другу (T-40) ----------

func is_challenge() -> bool:
	return daily_key.begins_with("challenge:")


## Можно поделиться результатом: заказ дня или вызов.
func is_shareable() -> bool:
	return is_daily() or is_challenge()


func new_challenge(sync := false) -> String:
	challenges_made += 1
	var code := Challenge.new_code(challenges_made + money)
	play_challenge(code, sync)
	return code


## Сыграть вызов по коду. Уровень строится генератором (у друга такой же);
## на телефоне — в отдельном потоке, чтобы экран не замирал.
func play_challenge(code: String, sync := false) -> bool:
	var c := Challenge.parse(code)  # можно вставить всё сообщение друга
	if c.is_empty():
		show_toast(texts.ui("challenge_bad"))
		return false
	var norm: String = c["code"]
	friend_moves = int(c["moves"])
	_race_next = {"kind": "friend", "face": "friend", "name": texts.ui("race_friend"), "r": int(race["r"]), "time": float(c.get("time", c.get("total", 0.0)))} if c.has("time") or c.has("total") else {}
	return _start_code(norm, sync, c.has("total"))


## Построить заказ по коду — на телефоне в отдельном потоке — и открыть.
func _start_code(norm: String, sync: bool, five := false) -> bool:
	if _challenge_thread != null and _challenge_thread.is_alive():
		return false  # ещё строим прошлый — второе нажатие ничего не даёт
	if sync or five or Race.pack().has(norm) or not is_inside_tree():  # готовое поле открывается сразу
		_challenge_ready(norm, _build_code(norm, five))
		return true
	if _challenge_thread != null and _challenge_thread.is_started():
		_challenge_thread.wait_to_finish()
	_challenge_thread = Thread.new()
	_challenge_thread.start(func():
		var d := _build_code(norm, five)
		_challenge_ready.call_deferred(norm, d))
	_wait_toast()
	return true


## Один заказ или пять сразу: {"five": [...]}.
static func _build_code(norm: String, five: bool) -> Dictionary:
	return {"five": Race.legs(norm)} if five else Race.level(norm)


## Поле по коду вызова телефон строит несколько секунд — надпись держится, пока не готово.
func _wait_toast() -> void:
	if _challenge_thread != null and _challenge_thread.is_alive():
		show_toast(texts.ui("challenge_wait"))
		get_tree().create_timer(1.4).timeout.connect(_wait_toast)


func _challenge_ready(code: String, d: Dictionary) -> void:
	if _challenge_thread != null and _challenge_thread.is_started() and not _challenge_thread.is_alive():
		_challenge_thread.wait_to_finish()
	if d.is_empty():
		show_toast(texts.ui("challenge_bad"))
		return
	_drop_coach()
	race_opp = _race_next
	_race_next = {}
	daily_key = ("challenge:" if race_opp.is_empty() else "race:") + code
	relay = {"levels": d["five"], "k": 0, "splits": []} if d.has("five") else {}
	_prize = {}
	daily_level = d["five"][0] if d.has("five") else d
	menu.close()
	_load_current()
	if is_race():
		_race_intro()


## ---------- Гонка на время (T-104) ----------

func is_race() -> bool:
	return daily_key.begins_with("race:")


## Гонка из пяти заказов подряд (T-106).
func is_five() -> bool:
	return is_race() and not relay.is_empty()


func race_running() -> bool:
	return is_race() and _race_on


## Гонка с ботом рядом по рейтингу; bot = false — без соперника, чтобы отправить своё время другу.
func new_race(bot: bool, sync := false) -> String:
	challenges_made += 1
	var seed := absi(int(Time.get_unix_time_from_system() * 1000.0) ^ (challenges_made * 2654435761))
	var code := Race.pick(Race.preset_for(int(race["r"])), seed)
	for k in 12:  # недавние поля не повторять
		if not _race_recent.has(code):
			break
		code = Race.pick(Race.preset_for(int(race["r"])), seed + k * 7 + 1)
	_race_recent.append(code)
	_race_recent = _race_recent.slice(-10)
	friend_moves = 0
	if bot:
		var b := Race.bot_for(int(race["r"]), seed / 7)
		_race_next = {"kind": "bot", "bot": b, "salt": seed, "face": Race.BOTS[b][0], "name": texts.ui_list("race_bots")[b], "r": int(Race.BOTS[b][1]), "time": 0.0}
	else:
		_race_next = {"kind": "solo", "face": "mentor", "name": "", "r": 0, "time": 0.0}
	_start_code(code, sync)
	return code


## Пять заказов подряд против бота: оба идут одновременно, видно, кто впереди.
func new_five(sync := false) -> String:
	challenges_made += 1
	var seed := absi(int(Time.get_unix_time_from_system() * 1000.0) ^ (challenges_made * 2654435761))
	var code := Challenge.encode(0, seed)
	var b := Race.bot_for(int(race["r"]), seed / 7)
	friend_moves = 0
	_race_next = {"kind": "bot", "bot": b, "salt": seed, "face": Race.BOTS[b][0], "name": texts.ui_list("race_bots")[b], "r": int(Race.BOTS[b][1]), "time": 0.0}
	_start_code(code, sync, true)
	return code


## Заказ готов — сразу следующий, часы не останавливаются.
func _relay_next() -> void:
	if not is_five() or not race_running() or int(relay["k"]) + 1 >= relay["levels"].size():
		return
	relay["k"] = int(relay["k"]) + 1
	daily_level = relay["levels"][relay["k"]]
	_load_current()
	level.order["pay"] = Race.PAY_FIVE
	order_state["pay"] = Race.PAY_FIVE
	_race_on = true  # _load_current остановил часы; начало отсчёта прежнее
	set_process(true)
	_update_info()


## Твоё место на дорожке: сделанные заказы и доля открытых кранов в текущем.
func relay_place() -> float:
	var part := 1.0 if won else 0.9 * _count_ok() / maxf(1.0, level.taps.size())
	return (int(relay["k"]) + part) / relay["levels"].size()


## Подарок за победу: первый раз — кубок на полку, потом детали и инструменты по кругу.
func _five_prize() -> void:
	race["five"] = int(race["five"]) + 1
	var n := int(race["five"])
	if n == 1:
		var g := gift_info(Gifts.CUP)
		_prize = {"kind": "cup", "name": g["name"], "line": texts.ui("gift_cup_line")}
		return
	var k: String = Race.GIFTS[(n - 2) % Race.GIFTS.size()]
	if k == "part":
		parts += Race.GIFT_PARTS
		_prize = {"kind": k, "name": texts.ui("race_gift_parts", {"n": Race.GIFT_PARTS}), "line": texts.ui("race_gift_parts_line")}
		return
	tools[k] = int(tools[k]) + 1
	if not seen_coach.has("box"):
		seen_coach.append("box")
	_prize = {"kind": k, "name": texts.ui("tool_" + k), "line": texts.ui("race_gift_tool_line")}


## Перед стартом поле закрыто: иначе заказ решили бы в уме до часов.
func _race_intro() -> void:
	_race_on = false
	race_end = {}
	if race_opp["kind"] == "bot":
		race_opp["time"] = Race.bot_time(int(race_opp["bot"]), int(level.order.get("min_moves", 8)), int(race_opp["salt"]))
	if is_five():
		relay["splits"] = Race.splits(relay["levels"], int(race_opp.get("bot", 0)), int(race_opp.get("salt", 0)), float(race_opp["time"]) if race_opp["kind"] == "friend" else 0.0)
		race_opp["time"] = float(relay["splits"].back())
	level.order["pay"] = Race.PAY_FIVE if is_five() else Race.PAY
	order_state["pay"] = level.order["pay"]
	board.visible = false
	_update_info()
	var t := Race.clock(float(race_opp["time"]), true)
	var line: String = texts.ui("race_solo") if race_opp["kind"] == "solo" else (texts.ui("race_vs_bot", {"name": race_opp["name"], "r": race_opp["r"], "t": t}) if race_opp["kind"] == "bot" else texts.ui("race_vs_friend", {"t": t}))
	if is_five():
		line = texts.ui("five_vs_bot", {"name": race_opp["name"], "r": race_opp["r"], "t": t}) if race_opp["kind"] == "bot" else texts.ui("five_vs_friend", {"t": t})
	popup.open("race", {"title": texts.ui("five_title" if is_five() else "race_title"), "line": line, "face": race_opp["face"]},
		[[texts.ui("btn_to_menu"), "race_menu", "normal", "menu"], [texts.ui("race_go"), "race_go", "primary"]])


func _race_go() -> void:
	popup.close()
	board.visible = true
	_race_on = true
	_race_t0 = Time.get_ticks_msec()
	_race_shown = -1
	if race_opp["kind"] == "bot" or (race_opp["kind"] == "friend" and Race.friend_counts(race, daily_key.substr(5), Daily.today_key())):
		race_live = {"r": int(race_opp["r"])}
		if race_opp["kind"] == "friend":
			race = Race.note_friend(race, daily_key.substr(5), Daily.today_key())
		save_progress()
	set_process(true)


func race_time() -> float:
	return float(race_end["t"]) if race_end.has("t") else (0.0 if not _race_on else (Time.get_ticks_msec() - _race_t0) / 1000.0)


func _process(_d: float) -> void:
	if not race_running():
		set_process(false)
		return
	race_tick()


func race_tick() -> void:
	var t := race_time()
	var lim := float(race_opp["time"])
	if lim > 0.0 and t >= lim and not race_end.has("won"):  # соперник закончил первым
		_race_result(false)
		play("fail")
		vibrate(40)
		if race_opp["kind"] == "bot":
			race_end["t"] = t
			_race_on = false
			_update_info()
			_after(popup_delay * 0.4, _show_race_end)
			return
		show_toast(texts.ui("race_friend_done"))
		_update_info()
	if int(t * 10.0) != _race_shown:
		_race_shown = int(t * 10.0)
		card.tick(t)


## Итог гонки: рейтинг, новый разряд — детали. Без соперника рейтинг не меняется.
func _race_result(win: bool) -> void:
	race_end["won"] = win
	race_end["before"] = int(race["r"])
	race_end["delta"] = 0
	race_end["ranks"] = 0
	if race_live.is_empty():
		return
	var res := Race.finish(race, int(race_live["r"]), win)
	race = res["race"]
	race_live = {}
	race_end["delta"] = res["delta"]
	race_end["ranks"] = res["ranks"]
	parts += int(res["ranks"]) * Race.RANK_PARTS
	if win and is_five():
		_five_prize()
	save_progress()


## Вышел посреди гонки — поражение, иначе от сильных просто убегали бы.
func _race_abandon() -> void:
	_race_on = false
	if board != null:
		board.visible = true
	if race_live.is_empty():
		return
	var res := Race.finish(race, int(race_live.get("r", Race.START)), false)
	race = res["race"]
	race_live = {}
	save_progress()
	show_toast(texts.ui("race_left", {"d": res["delta"]}))


func _show_race_end() -> void:
	if not is_race() or not race_end.has("t"):
		return
	if not _prize.is_empty():
		play("win")
		popup.open("gift", {"title": texts.ui("gift_title"), "line": _prize["line"], "face": "mentor", "gift": _prize["kind"], "gift_name": _prize["name"]},
			[[texts.ui("btn_next"), "race_prize", "primary"]])
		return
	var win: bool = race_end.get("won", false)
	var solo: bool = race_opp["kind"] == "solo"
	var rows := [[texts.ui("race_row_time"), Race.clock(race_end["t"], true) if won else (texts.ui("five_done", {"k": relay["k"]}) if is_five() else "—")]]
	if not solo:
		rows.append([race_opp["name"], Race.clock(float(race_opp["time"]), true), race_opp["face"], "upset" if win else "happy"])
	if won and win:
		rows.append([texts.ui("row_pay"), int(order_state["pay"])])
	if int(race_end["delta"]) != 0:
		rows.append([texts.ui("race_row_rating"), "%+d (%d)" % [race_end["delta"], race["r"]]])
	if int(race_end["ranks"]) > 0:
		rows.append([texts.ui("race_row_rank", {"rank": texts.ui_list("race_ranks")[Race.rank(int(race["best"]))]}), texts.ui("race_rank_parts", {"n": int(race_end["ranks"]) * Race.RANK_PARTS})])
	var buttons := [[texts.ui("btn_to_menu"), "race_menu", "normal", "menu"]]
	if won:
		buttons.append([texts.ui("btn_share"), "race_share", "primary" if solo else "normal"])
	if not solo:
		buttons.append([texts.ui("race_again"), "race_again", "primary"])
	popup.open("race_end", {"title": texts.ui("race_done") if solo else texts.ui("race_won" if win else "race_lost"), "face": "mentor" if solo else race_opp["face"],
		"line": texts.ui("race_solo_done") if solo else texts.ui("race_won_line" if win else "race_lost_line"), "rows": rows, "good": win or solo}, buttons)


## Код со своим временем: друг получит тот же заказ и будет гнаться за ним.
func share_race() -> String:
	if not is_race() or not won or not race_end.has("t"):
		return ""
	var c := daily_key.substr(5)
	var txt: String = texts.ui("five_share" if is_five() else "race_share", {"code": Challenge.with_total(c, race_end["t"]) if is_five() else Challenge.with_time(c, race_end["t"]), "t": Race.clock(race_end["t"], true)})
	txt += "\n" + Daily.STORE_URL
	DisplayServer.clipboard_set(txt)
	show_toast(texts.ui("copied"))
	return txt


func _exit_tree() -> void:
	if _challenge_thread != null and _challenge_thread.is_started():
		_challenge_thread.wait_to_finish()


## Пасхалка «Ночная смена»: с 3:00 до 3:59 по часам телефона оплата вдвое.
func night_shift() -> bool:
	var h := clock_hour if clock_hour >= 0 else int(Time.get_time_dict_from_system()["hour"])
	return h == 3


func daily_streak() -> int:
	return Daily.streak(daily, Daily.today_key())


## «Поделиться»: текст без ответа — в буфер обмена (на Android — через системный буфер).
func share_daily(key: String = "") -> String:
	if key == "":
		key = daily_key if is_daily() else Daily.today_key()
	if not daily.has(key):
		return ""
	var txt := Daily.share_text(texts, key, daily[key], Daily.streak(daily, key))
	DisplayServer.clipboard_set(txt)
	show_toast(texts.ui("copied"))
	return txt


func share_challenge() -> String:
	if not is_challenge() or not daily.has(daily_key):
		return ""
	var rec: Dictionary = daily[daily_key]
	var txt: String = texts.ui("challenge_share", {"code": Challenge.with_result(daily_key.substr(10), int(rec.get("moves", 0))), "m": int(rec.get("moves", 0)), "min": int(rec.get("min", 0))})
	txt += "\n" + Daily.STORE_URL
	DisplayServer.clipboard_set(txt)
	show_toast(texts.ui("copied"))
	return txt


func show_toast(msg: String) -> void:
	if toast == null:
		return
	toast.text = msg
	toast.set_meta("home", false)
	toast.visible = true
	toast.modulate.a = 1.0
	_place_toast()
	if _toast_tw != null:
		_toast_tw.kill()  # иначе прежняя надпись погасит новую раньше времени
	if is_inside_tree():
		_toast_tw = create_tween()
		_toast_tw.tween_interval(1.6 + minf(msg.length() * 0.015, 1.6))  # длинное читают дольше
		_toast_tw.tween_property(toast, "modulate:a", 0.0, 0.4)
		_toast_tw.tween_callback(func(): toast.visible = false)


## T-107: на заказе надпись встаёт на реплику клиента, а не поверх труб; в меню — посередине.
func _place_toast() -> void:
	if toast == null:
		return
	var w := size.x - 60.0
	var font := toast.get_theme_font("font")
	var h := maxf(62.0, font.get_multiline_string_size(toast.text, HORIZONTAL_ALIGNMENT_CENTER, w - 36.0, 28).y + 24.0)
	var on_order: bool = card != null and card.visible and (menu == null or not menu.visible)
	var y := size.y * 0.5 - h / 2.0
	if on_order:
		y = card.base_y + OrderCard.HEAD_H + 12.0
		h = maxf(h, OrderCard.BUBBLE_LINES * OrderCard.LINE_H + 20.0)
	toast.position = Vector2(30, y)
	toast.size = Vector2(w, h)


## Отступ сверху под камеру/вырез экрана (в единицах окна игры). На телефоне — из безопасной
## области Android; в тестах и скриншотах — force_safe_top. Не больше 8% высоты.
var force_safe_top := -1.0


func safe_top() -> float:
	if force_safe_top >= 0.0:
		return force_safe_top
	if not OS.has_feature("mobile"):
		return 0.0
	var win := DisplayServer.window_get_size()
	var sa := DisplayServer.get_display_safe_area()
	if win.y <= 0 or sa.position.y <= 0:
		return 0.0
	return clampf(ceilf(sa.position.y * size.y / win.y), 0.0, size.y * 0.08)


func _layout() -> void:
	var st := safe_top()
	var top := floorf(size.y / 3.0)
	if card != null and card.visible and level != null:
		# поле — не выше нижних двух третей (одна рука); карточке — сколько ей нужно, но не меньше трети
		top = maxf(top, floorf(card.needed_height(level.order.has("hard")) + 4 + st))
	info.position = Vector2(24, 20 + st)
	info.size = Vector2(size.x - 48, top - 52 - st)
	card.base_y = st  # «въезд» карточки кончается здесь, а не под вырезом камеры
	card.position = Vector2(0, st)  # карточка заказа — под камерой, не за ней
	card.size = Vector2(size.x, top - 4 - st)
	card.relayout()
	if helper != null:  # мастер встаёт на место карточки, поле остаётся видно
		helper.position = card.position
		helper.size = card.size
	debug.position = Vector2(24, top + 2)
	debug.size = Vector2(size.x - 48, 24)
	board.position = Vector2(0, top)
	board.size = Vector2(size.x, size.y - top - BAR_H)
	if coach != null:
		coach.position = Vector2.ZERO
		coach.size = size
	if popup != null:
		popup.position = Vector2.ZERO
		popup.size = size
	_place_toast()
	board.refit()
	if menu != null:
		menu.position = Vector2(0, st)  # заголовки меню — под камерой
		menu.size = Vector2(size.x, size.y - st)
	_layout_bar()


## Нижняя полоса: ≡ узкая, остальные поровну; для левши — зеркально.
func _layout_bar() -> void:
	var y := size.y - BAR_H + PAD
	var bh := BAR_H - PAD * 2
	var menu_w := 112.0
	var bw := (size.x - PAD * 5 - menu_w) / 3.4  # «Отменить», «Заново» — уже; главная кнопка шире
	var order := [btn_menu, btn_undo, btn_reset, btn_next]
	if btn_tool != null and btn_tool.visible:  # T-98: пятая кнопка — ящик с инструментами
		menu_w = 100.0
		bw = (size.x - PAD * 6 - menu_w * 2) / 3.3
		order = [btn_menu, btn_undo, btn_reset, btn_tool, btn_next]
	if settings.get("left_hand", false):
		order.reverse()
	var x := PAD
	for b in order:
		if b == null:
			continue
		var bwid := menu_w if b == btn_menu or b == btn_tool else (size.x - PAD * (order.size() + 1) - menu_w * (order.size() - 3) - bw * 2 if b == btn_next else bw)
		b.position = Vector2(x, y)
		b.size = Vector2(bwid, bh)
		x += bwid + PAD


func load_pack(dicts: Array, start_index: int = 0) -> void:
	levels = dicts
	_apply_home()
	index = clampi(start_index, 0, maxi(0, levels.size() - 1))
	_load_current()


## Словарь текущего уровня: заказ дня или уровень кампании.
func _cur_dict() -> Dictionary:
	if daily_key != "":
		return daily_level
	return levels[index] if index < levels.size() else {}


func _load_current() -> void:
	if popup != null:
		popup.close()
	_drop_scene()
	_boss_wait = false
	_race_on = false
	board.visible = true
	level = PressureLevel.from_dict(_cur_dict())
	start_rots = level.rots.duplicate()
	start_ice = level.ice().duplicate()
	placing = ""
	tool_used = {}
	_tool_spent = false
	_parts_won = 0
	rival = Rival.moves(index, level.order) if daily_key == "" else 0
	_rival_done = false
	if is_challenge() and friend_moves > 0:  # T-100: в вызове соперник — друг
		rival = friend_moves
		var least := int(level.order.get("min_moves", 0))
		# друг прошёл идеально — обогнать нельзя, поэтому повторить его результат тоже победа
		level.order["bonus"]["n"] = friend_moves - 1 if friend_moves > least else friend_moves
	elif rival > 0:
		level.order["bonus"]["n"] = rival - 1  # премия — за то, что обошёл Рауфа
	undo_stack.clear()
	moves = 0
	won = false
	paid = false
	hint_used = false
	if ads_on():
		ads.wake()
	_sols = []
	_prev_ok = 0
	_prev_hard_fail = false
	var th := Themes.by_index(index)
	if not level.order.is_empty():
		th = String(texts.client(level.order).get("theme", th))
	board.room = th
	board.target_tap = -1
	if level.order.get("hard", {}).get("type", "") == "tap_min":
		board.target_tap = int(level.order["hard"]["tap"])
		board.target_need = int(level.order["hard"]["n"])
	board.set_level(level)
	board.valve = int(level.order.get("valve", -1)) if level.order.has("boss") and not valves.has(int(level.order["boss"])) else -1
	_refresh()
	_layout()  # высота карточки зависит от того, есть ли условие клиента
	if scene_due() == "":
		_order_entered()
	else:
		_play_scene(scene_due())


## Какая сценка положена перед этим заказом (T-61, 1.0.14): "chapter" — первый вход в главу,
## "boss" — важный клиент, "" — никакой. Кто уже играл в этой главе до 1.0.14, сценку
## посреди главы не увидит; пройденный босс — тоже без сценки.
func scene_due() -> String:
	if daily_key != "" or not settings.get("scenes", true) or not order_on_screen() or level.order.is_empty():
		return ""
	if level.order.has("boss"):
		return "" if _boss_seen.has(index) or done.has(index) else "boss"
	var ch := index / 10
	if scenes_seen.has(ch):
		return ""
	for k in range(ch * 10, ch * 10 + 10):
		if done.has(k):
			return ""
	return "chapter"


func _play_scene(kind: String) -> void:
	var ch := index / 10
	scene = SceneIntro.new()
	if kind == "boss":
		scene.setup(ch, int(level.order["boss"]), texts.ui("boss_title"), String(texts.client(level.order)["name"]))
	else:
		scenes_seen.append(ch)
		save_progress()
		var name := chapter_name(ch)
		var n: int = ch - Tour.chapters(Tour.city_of(index), levels.size()).x + 1  # в каждом городе — с первой
		var art := Tour.chapters(home, levels.size()).x if ch == 0 and skinned() else ch  # рисунок улицы — своего города
		scene.setup(art, -1, texts.ui("chapter_title", {"n": n, "name": name}).get_slice(" · ", 0), name)
	scene.finished.connect(func():
		scene = null
		_order_entered()
		_contextual_coach())
	add_child(scene)


func _drop_scene() -> void:
	if scene != null and is_instance_valid(scene):
		scene.abort()
	scene = null


## Заказ открылся перед игроком: лёд объяснить, босса представить. После сценки, если она была.
func _order_entered() -> void:
	# Подсказку про лёд — только когда заказ на экране. При запуске игры текущий заказ
	# грузится под меню, и подсказка всплывала на главной (1.0.11), а в заказе её уже не было.
	if not start_ice.is_empty() and not settings.get("seen_ice", false) and order_on_screen():
		settings["seen_ice"] = true  # T-52: один раз объяснить лёд
		save_progress()  # сразу: игру могут закрыть, не сделав ни хода
		show_toast(texts.ui("ice_tip"))
	# Окно босса — тоже только когда заказ на экране: до 1.0.13 оно открывалось поверх главной,
	# если игра запускалась на заказе босса.
	if level.order.has("boss") and daily_key == "" and not _boss_seen.has(index) and order_on_screen():
		_boss_seen[index] = true
		_boss_wait = true
		_after(0.3 if popup_delay > 0.0 else 0.0, _show_boss)


## Игрок видит заказ, а не меню. При запуске заказ грузится ещё до создания меню
## (menu == null) — это тоже «не видит»: из-за этого подсказка про лёд всплывала на главной.
func order_on_screen() -> bool:
	return menu != null and not menu.visible


## Касание клетки: повернуть, если это поворачиваемый участок и уровень не решён.
func tap_cell(i: int) -> bool:
	if is_race() and not race_running():
		return false  # до старта и после финиша поле закрыто
	if level != null and int(level.order.get("valve", -1)) == i and level.order.has("boss"):
		return _found_valve()
	if placing != "" and level != null and not won:
		return _place_tool(i)
	if level == null or won or not level.is_rotatable(i):
		return false
	if coach != null and coach.visible and not (coach.action and i == _coach_cell()):
		return false  # во время подсказки — только клетка в «окне»
	if level.is_iced(i):
		# T-52: первое касание скалывает лёд, труба остаётся как была
		level.thaw(i)
		undo_stack.append(-(i + 1))  # отрицательное — «сколол лёд», отмена замораживает обратно
		moves += 1
		board.animate_thaw(i)
		play("undo")
		vibrate(25)
		_refresh()
		return true
	level.rotate_cell(i)
	undo_stack.append(i)
	moves += 1
	board.animate_rotate(i)
	play("rotate")
	vibrate(12)
	_refresh()
	return true


func undo() -> void:
	if won or undo_stack.is_empty():
		return
	var i: int = undo_stack[undo_stack.size() - 1]
	undo_stack.remove_at(undo_stack.size() - 1)
	if i < 0:  # T-52: отмена «сколол лёд» — труба снова замёрзла
		var ice: Array = level.ice()
		ice.append(-i - 1)
		level.set_ice(ice)
		moves -= 1
		play("undo")
		_refresh()
		return
	level.rots[i] = (level.rots[i] + 3) & 3
	moves -= 1  # отмена возвращает поворот
	play("undo")
	_refresh()


func reset() -> void:
	stop_placing()
	if _tool_spent:  # «Ещё раз» после победы: инструмент потрачен, поле как в начале
		var fresh = PressureLevel.from_dict(_cur_dict())
		level.pumps = fresh.pumps
		start_ice = fresh.ice().duplicate()
		tool_used = {}
		_tool_spent = false
	_parts_won = 0
	level.rots = start_rots.duplicate()
	level.set_ice(start_ice)
	undo_stack.clear()
	moves = 0
	won = false
	_rival_done = false
	paid = false  # повторная оплата всё равно не начислится: заказ уже в done
	_refresh()


func next_level() -> void:
	if not won:
		return
	if daily_key != "":
		daily_key = ""
		save_progress()
		open_menu()
		return
	if index + 1 >= levels.size() or Tour.city_of(index + 1) != Tour.city_of(index) or (index == Tour.START - 1 and skinned()):
		save_progress()  # конец города: дальше — карта тура
		open_menu()
		menu.open("tour")
		return
	index += 1
	save_progress()
	_load_current()
	_contextual_coach.call_deferred()


func _on_cell_tapped(i: int) -> void:
	tap_cell(i)


func _refresh() -> void:
	close_helper()  # поле изменилось — прежний совет устарел
	result = PressureEval.evaluate(level, level.masks())
	if level.order.is_empty():
		order_state = {}
		var was := won
		won = result["win"]
		if won and not was:
			done[index] = maxi(int(done.get(index, 0)), 1)
			_celebrate(false)
	else:
		order_state = Order.check(level, level.order, result, moves)
		if hint_used and order_state["bonus_ok"]:
			order_state["bonus_ok"] = false
			order_state["pay"] = int(level.order.get("pay", 0))
		if is_race():  # здесь считается время, а не повороты
			order_state["bonus_ok"] = false
			order_state["pay"] = int(level.order.get("pay", 0))
		if night_shift():
			order_state["pay"] = int(order_state["pay"]) * 2
		won = order_state["done"]
		if won and not paid:
			paid = true
			hint_paid.erase(_hint_key())
			for k in hint_paid.keys():  # брошенные заказы дня и вызовы не копим
				if not String(k).is_valid_int():
					hint_paid.erase(k)
			var first := false
			var leg: bool = is_five() and int(relay["k"]) + 1 < relay["levels"].size()  # впереди ещё заказы
			if leg:
				play("plink")
			elif is_race():
				race_end["t"] = race_time()
				_race_on = false
				if not race_end.has("won"):
					_race_result(true)
				if race_end["won"]:
					money += int(order_state["pay"])
				else:
					order_state["pay"] = 0
			elif daily_key != "":
				first = not daily.has(daily_key)
				if first:
					money += int(order_state["pay"])
					daily[daily_key] = {"moves": moves, "min": int(level.order.get("min_moves", 0)),
						"bonus": bool(order_state["bonus_ok"]), "hint": hint_used}
					if is_challenge():
						_beat_friend()
					if Winter.index_of(daily_key) >= 0:
						_check_winter()
			else:
				first = not done.has(index)
				if first:
					money += int(order_state["pay"])  # повтор заказа денег не даёт
			last_stars = _stars()
			if first and is_daily():
				week = Week.add(week, Week.now_id(), Week.for_daily(last_stars))
			if daily_key == "":
				week = Week.add(week, Week.now_id(), Week.for_order(int(done.get(index, 0)), last_stars, level.order.has("boss")))
				_after_order(int(done.get(index, 0)))
				if first and level.order.has("boss") and gift_orders().has(int(level.order["boss"])):
					_gift = int(level.order["boss"])
				done[index] = maxi(int(done.get(index, 0)), last_stars)
				_check_chapter()
				_check_district()
			if first and not is_race() and not hint_used and tool_used.is_empty() and moves == int(level.order.get("min_moves", -1)):
				perfect += 1
				if perfect >= GOLD_AFTER and not gold:
					gold = true
					if not owned.has("gold"):
						owned.append("gold")
					look["pipe"] = "gold"
					apply_look()
					show_toast(texts.ui("gold_unlocked"))
			save_progress()
			_celebrate(first)
			if leg:
				_after(0.45 if popup_delay > 0.0 else 0.0, _relay_next)
			elif tut_lesson < 0:
				_after(popup_delay, _show_win.bind(first))
			if tut_lesson >= 0 and coach.visible and coach.action:
				coach.hide_coach()
				if coach_delay > 0.0 and is_inside_tree():
					get_tree().create_timer(coach_delay).timeout.connect(_coach_advance)  # сначала праздник
				else:
					_coach_advance()
		var hard_fail: bool = result["win"] and not won
		if hard_fail and not _prev_hard_fail:
			play("fail")
			vibrate(40)
			_after(popup_delay * 0.6, _show_almost)
		_prev_hard_fail = hard_fail
	if rival > 0 and daily_key == "" and not won and moves >= rival and not _rival_done:
		_rival_done = true
		var brags: Array = texts.ui_list("rival_taunts")
		show_toast(String(brags[(index + moves) % brags.size()]))
	board.set_result(result)
	var ok_now := _count_ok()
	if ok_now > _prev_ok and not won:
		play("plink")
	_prev_ok = ok_now
	_update_next_button()
	btn_undo.disabled = won or undo_stack.is_empty()
	_update_info()


## Обогнал друга в его вызове (T-100) — деталь: один раз за код и не больше FRIEND_PARTS в день.
func _beat_friend() -> void:
	_parts_won = 0
	if friend_moves <= 0 or hint_used or not order_state.get("bonus_ok", false):
		return
	var today := Daily.today_key()
	var n := int(friend_day.get("n", 0)) if String(friend_day.get("day", "")) == today else 0
	if n >= FRIEND_PARTS:
		return
	friend_day = {"day": today, "n": n + 1}
	_parts_won = 1
	parts += 1


## Заказ кампании выполнен (T-98): инструмент потрачен, за первую победу над Рауфом — деталь, с босса две.
func _after_order(before: int) -> void:
	if not tool_used.is_empty() and not _tool_spent:
		var k := String(tool_used["kind"])
		tools[k] = maxi(0, int(tools[k]) - 1)
		_tool_spent = true
	_parts_won = 0
	if last_stars >= 2 and before < 2:
		_parts_won = 2 if level.order.has("boss") else 1
		parts += _parts_won


func _update_info() -> void:
	var lines := PackedStringArray()
	card.visible = not level.order.is_empty()
	info.visible = not card.visible
	if card.visible:
		var o: Dictionary = level.order
		var c: Dictionary = texts.client(o)
		var said: String = c["complaint"]
		if night_shift() and not won:
			said = texts.ui("night_line")
		var err := false
		var meas: Dictionary = Order.measure(level, o, result)
		var hard_story: String = texts.hard_text(o)
		if hard_story != "" and not won and not result["win"] and not night_shift():
			said += " " + hard_story  # причина условия — словами клиента
		if won:
			said = c["thanks"]
		elif result["win"]:
			said = texts.fail_text(meas)
			err = true
		var shown := {
			"face": face_key(), "theme": c.get("theme", ""), "name": c["name"], "place": c["place"],
			"said": said, "said_is_error": err, "hard": hard_story,
			"cond": texts.cond_text(o), "cond_state": _cond_state(meas),
			"taps_ok": _count_ok(), "taps_total": level.taps.size(), "goal_ok": bool(result["win"]),
			"bonus_n": int(o["bonus"]["n"]), "moves": moves, "rival": rival, "friend": is_challenge(),
			"pay": int(order_state["pay"]) if won else int(o.get("pay", 0)),
			"money": money, "call_no": int(o.get("client_id", 0)) % 1000,
			"done": won, "bonus_ok": won and order_state.get("bonus_ok", false),
			"status": _taps_line(),
			"hint_used": hint_used,
			"night": night_shift(),
			"boss": level.order.has("boss"),
			"measure": texts.measure_text(meas),
			# зелёная плашка — только когда вода дошла до всех кранов: «0 труб из 4» на старте не успех
			"measure_ok": meas.get("ok", true) and bool(result["connected"]),
		}
		if is_race():
			shown["race"] = {"t": race_time(), "limit": float(race_opp["time"]), "face": race_opp["face"], "lost": race_end.has("won") and not race_end["won"],
				"label": texts.ui("race_mine") if race_opp["kind"] == "solo" else texts.ui("race_row", {"name": race_opp["name"]})}
			if is_five():
				shown["race"].merge({"splits": relay["splits"], "mine": relay_place()})
				shown["race"]["label"] = texts.ui("five_row", {"k": int(relay["k"]) + 1, "name": race_opp["name"]})
		card.show_order(shown)
	else:
		lines.append("Уровень %d/%d · поле %d×%d · ходов %d" % [index + 1, levels.size(), level.w, level.h, moves])
		lines.append("Напор источника %d − протечки %d×%d = %d" % [level.H, result["leaks"], level.L, result["heff"]])
		lines.append(_taps_line())
		lines.append("Решено! Жми «Дальше»." if won else "Участок −1, поворот −1, развилка −1 за лишний конец.")
	info.text = "\n".join(lines)
	debug.text = _debug_line()
	# отладочная строка с seed — только в отладочных сборках, в релизе её нет
	debug.visible = OS.is_debug_build() and show_debug


## Состояние условия для карточки: выполнено — когда вода дошла до всех кранов и счётчик в норме;
## провал — когда предел уже превышен (труб/развилок больше N, есть протечка при «без протечек»).
func _cond_state(meas: Dictionary) -> String:
	if meas.is_empty():
		return "wait"
	if meas["ok"] and bool(result["connected"]):
		return "ok"
	var t := String(meas["type"])
	if (t == "max_pipes" or t == "max_tees") and not meas["ok"]:
		return "fail"
	if t == "no_leaks" and not meas["ok"] and bool(result["connected"]):
		return "fail"
	return "wait"


func _count_ok() -> int:
	var ok := 0
	for j in level.taps.size():
		var p = result["taps"][j]
		if p != null and int(p) >= int(level.req[level.taps[j]]):
			ok += 1
	return ok


## Победа: аккорд, кольца от кранов, вибрация; за оплату — звон монет.
func _celebrate(with_coins: bool) -> void:
	play("win")
	board.animate_win()
	vibrate(60)
	if with_coins and is_inside_tree():
		get_tree().create_timer(0.4).timeout.connect(func(): play("coin"))


func play(name: String) -> void:
	# вне дерева сцен (headless-тесты до запуска цикла) играть нельзя — молча пропускаем
	if not sound_on or _players.is_empty() or not _players[0].is_inside_tree():
		return
	for pl in _players:
		if not pl.playing:
			pl.stream = Sfx.get_stream(name)
			pl.play()
			return
	_players[0].stream = Sfx.get_stream(name)
	_players[0].play()


func vibrate(ms: int) -> void:
	if vibration_on:
		Input.vibrate_handheld(ms)


func _taps_line() -> String:
	var ok := 0
	for j in level.taps.size():
		var p = result["taps"][j]
		if p != null and int(p) >= int(level.req[level.taps[j]]):
			ok += 1
	return texts.ui("status", {"h": level.H, "l": result["leaks"], "L": level.L, "e": result["heff"], "ok": ok, "t": level.taps.size()})


## Отладочная строка для прототипа: по seed уровень можно воспроизвести.
func _debug_line() -> String:
	var m: Dictionary = level.meta
	var d: Dictionary = m.get("difficulty", {})
	if daily_key.contains(":"):
		return daily_key
	if daily_key != "":
		return "daily %s · №%d · seed %d · минимум %d" % [daily_key, Daily.number(daily_key), int(m.get("seed", 0)), int(level.order.get("min_moves", -1))]
	if not m.has("seed"):
		return "пример из документа"
	return "%d/%d · seed %d · оценка %.1f · минимум %d" % [index + 1, levels.size(), int(m["seed"]), float(d.get("score", 0)), int(level.order.get("min_moves", -1))]
