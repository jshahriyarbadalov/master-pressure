## Вертикальный ролик для Shorts/Reels/TikTok (T-37): мастер решает заказ.
## Запуск через Movie Maker Godot (кадры и звук пишутся с фиксированным FPS):
##   xvfb-run godot --rendering-driver opengl3 --resolution 1080x1920 --fixed-fps 30 \
##     --write-movie /tmp/clip.avi -s tools/video.gd -- --level 8 --lang ru
## затем tools/make_videos.sh перекодирует в MP4.
extends SceneTree

const Order = preload("res://game/logic/order.gd")
const Daily = preload("res://game/logic/daily.gd")
const PixelArt = preload("res://game/ui/pixel_art.gd")

const INTRO := 2.0     ## с, показать заказ клиента до первого касания
const TAP := 0.36      ## с между касаниями одной трубы
const NEXT := 0.18     ## с паузы перед следующей трубой
const WIN := 2.6       ## с праздника после победы
const OUTRO := 2.2     ## с финальной заставки

## Крючок в начале ролика: вызов зрителю.
const HOOK := {
	"ru": "Сможешь за {n} поворотов?",
	"en": "Can you fix it in {n} moves?",
	"az": "{n} fırlatmada bacararsan?",
}

const OUTRO_TEXT := {
	"ru": ["Pipe Pressure", "Давление · мастер по вызову", "Скачай в Google Play"],
	"en": ["Pipe Pressure", "Plumber on call", "Get it on Google Play"],
	"az": ["Pipe Pressure", "Təzyiq · çağırışa gələn usta", "Google Play-dən yüklə"],
}

var main
var steps := []   ## клетки по очереди касаний
var t := 0.0
var stage := "intro"
var next_at := INTRO
var lang := "ru"
var outro: Control
var hook: Label


func _initialize() -> void:
	var a := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		a[args[i].trim_prefix("--")] = args[i + 1]
	lang = String(a.get("lang", "ru"))
	main = load("res://game/ui/main.tscn").instantiate()
	root.add_child(main)
	if main.board == null:
		main._ready()
	main.settings["seen_howto"] = true  # без обучения поверх кадра
	main.save_path = "user://video_progress.json"
	main.show_debug = false
	main.set_lang(lang)
	main.money = 0
	if a.has("daily"):
		main.play_daily(String(a["daily"]))
	else:
		main.menu.close()
		main.load_pack(main.levels, int(a.get("level", 8)))
	main._update_info()
	steps = _plan()
	hook = Label.new()
	hook.text = String(HOOK.get(lang, HOOK["en"])).format({"n": steps.size()})
	hook.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hook.add_theme_font_size_override("font_size", 50)
	hook.add_theme_color_override("font_color", Color.WHITE)
	hook.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	hook.add_theme_constant_override("outline_size", 14)
	main.add_child(hook)


## Порядок касаний: как подсказка мастера — каждая следующая труба рядом с водой,
## поэтому сеть «растёт» от бака к кранам. Решение — из пака, выполняет условие клиента.
func _plan() -> Array:
	var src: Dictionary = main._cur_dict()
	var sim = load("res://game/logic/pressure_level.gd").from_dict(src)
	var sols: Array = Order.from_rots(sim, Order.decode_rots(src.get("winners", [])))
	var PE = load("res://game/logic/pressure_eval.gd")
	var out := []
	for guard in 200:
		var r: Dictionary = PE.evaluate(sim, sim.masks())
		var h: Dictionary = Order.hint(sim, sim.order, sols, r["wet"])
		if h.is_empty():
			break
		var i: int = h["cell"]
		while sim.rots[i] != int(h["rot"]):
			sim.rotate_cell(i)
			out.append(i)
	return out


func _process(delta: float) -> bool:
	t += delta
	if hook != null:  # раскладка готова только после первого кадра
		hook.position = Vector2(0, main.board.position.y + main.board.size.y * 0.42)
		hook.size = Vector2(main.size.x, 80)
	match stage:
		"intro", "play":
			stage = "play"
			if t >= next_at:
				if steps.is_empty():
					stage = "win"
					next_at = t + WIN
				else:
					if hook != null:
						hook.queue_free()
						hook = null
					var i: int = steps.pop_front()
					main.tap_cell(i)
					next_at = t + TAP + (NEXT if steps.is_empty() or steps[0] != i else 0.0)
		"win":
			if t >= next_at:
				_show_outro()
				stage = "outro"
				next_at = t + OUTRO
		"outro":
			if t >= next_at:
				return true  # конец ролика
	return false


func _show_outro() -> void:
	outro = Control.new()
	outro.size = main.size
	var bg := ColorRect.new()
	bg.color = Color(PixelArt.C["bg"], 0.94)
	bg.size = main.size
	outro.add_child(bg)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/icons/icon_192.png")
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s: float = main.size.x * 0.36
	icon.size = Vector2(s, s)
	icon.position = Vector2((main.size.x - s) / 2, main.size.y * 0.26)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	outro.add_child(icon)
	var y: float = main.size.y * 0.26 + s + 40
	var lines: Array = OUTRO_TEXT.get(lang, OUTRO_TEXT["en"])
	var sizes := [96, 44, 52]
	var cols := [Color("e9a862"), PixelArt.C["text"], Color("7ec8e3")]
	for k in lines.size():
		var l := Label.new()
		l.text = lines[k]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", sizes[k])
		l.add_theme_color_override("font_color", cols[k])
		l.position = Vector2(0, y)
		l.size = Vector2(main.size.x, sizes[k] * 1.4)
		outro.add_child(l)
		y += sizes[k] * 1.6 + (40 if k == 1 else 0)
	main.add_child(outro)
