## Сырые кадры для скриншотов Google Play (T-109): семь экранов версии 1.1.0 за один запуск.
##   xvfb-run -s "-screen 0 900x1560x24" godot --rendering-driver opengl3 --resolution 900x1513 \
##     -s tools/store_shots.gd -- <язык> <начало имени файла>
## Прогресс для кадров свой, во временном сохранении. Подписи и рамку добавляет make_store_screens.py.
extends SceneTree

const Order = preload("res://game/logic/order.gd")
const Challenge = preload("res://game/logic/challenge.gd")
const Race = preload("res://game/logic/race.gd")
const Winter = preload("res://game/logic/winter.gd")
const SAVE := "user://store_shots.json"

var m: Control
var n := 0
var lang := "ru"
var out := ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	lang = a[0]
	out = a[1]
	Winter.force = -1  # новогоднее событие кончится, а картинки останутся
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	m = load("res://game/ui/main.tscn").instantiate()
	m.save_path = SAVE
	root.add_child(m)
	if m.board == null:
		m._ready()
	m.show_debug = false
	m.settings["scenes"] = false
	m.settings["seen_howto"] = true
	m.settings["sound"] = false
	m.home = "baku"
	m.popup_delay = 0.0
	m.set_lang(lang)
	for id in m.UNLOCK:
		m.seen_coach.append_array(["home_" + id, "new_" + id])
	m.seen_coach.append_array(["rival", "bonus", "tool", "box", "pump", "max_pipes", "max_tees", "no_leaks", "tap_min"])


## Первые count заказов сделаны; в chapters главах Рауф обойдён.
func _progress(count: int, chapters: int) -> void:
	m.done = {}
	for k in count:
		m.done[k] = 3 if k % 3 == 0 else 2
		if k >= chapters * 10 and k % 2 == 0:
			m.done[k] = 1


## Решать лучшим путём, пока не останется left поворотов.
func _solve(left: int) -> void:
	var lv = m.level
	var sols: Array = Order.from_rots(lv, Order.decode_rots(m._cur_dict()["winners"]))
	var steps: int = maxi(0, int(lv.order["min_moves"]) - left)
	while m.level == lv and not m.won and m.moves < steps:
		var h: Dictionary = Order.hint(lv, lv.order, sols, m.result["wet"])
		if h.is_empty():
			return
		m.tap_cell(h["cell"])


func _open(i: int) -> void:
	m.menu.close()
	m.load_pack(m.levels, i)
	m.popup.close()
	m.coach.hide_coach()


func _snap(name: String) -> void:
	root.get_texture().get_image().save_png("%s_%s.png" % [out, name])


func _process(_d: float) -> bool:
	n += 1
	if m.toast != null:
		m.toast.visible = false
	match n:
		3:
			m.money = 340
			_progress(36, 3)
			_open(36)
			_solve(3)
		60:
			_snap("1_game")
			m.race["r"] = 1180
			m.race["n"] = 14
			m.race["w"] = 9
			m._race_next = {"kind": "bot", "bot": 3, "salt": 5, "face": Race.BOTS[3][0], "name": m.texts.ui_list("race_bots")[3], "r": Race.BOTS[3][1], "time": 0.0}
			m._start_code(Challenge.encode(0, 20270), true, true)
			m._on_popup("race_go")
			_solve(0)
			_solve(0)
			_solve(0)
			_solve(3)
			m._race_t0 -= int(float(m.relay["splits"][2]) * 1000.0 * 0.92)
		110:
			_snap("2_race")
			m._race_on = false
			m.race_live = {}
			m.daily_key = ""
			m.tickets = ["istanbul"]
			_progress(57, 4)
			m.menu.open("map")
		120:
			_snap("3_map")
			_progress(80, 8)
			m.race["five"] = 1
			m.menu.open_shelf()
			m.menu.shelf_sel = 4
			m.menu.queue_redraw()
		130:
			_snap("4_shelf")
			m.money = 340
			_progress(12, 1)
			_open(12)
			_solve(0)
		380:
			_snap("5_win")
			_progress(92, 9)
			m.tools = {"pump": 2, "torch": 1}
			_open(92)
			_solve(5)
		440:
			_snap("6_ice")
			m.menu.open("start")
		452:
			_snap("7_cities")
			return true
	return false
