## Все сценки одним листом — посмотреть глазами после правок в game/ui/scene_art.gd:
##   xvfb-run -a -s "-screen 0 1700x1500x24" godot --rendering-driver opengl3 --resolution 1650x1230 -s tools/scene_sheet.gd -- --out scenes.png [--at 1.4] [--boss 1]
extends SceneTree

const SceneIntro = preload("res://game/ui/scene_intro.gd")
const OrderTexts = preload("res://game/logic/order_texts.gd")

var out := "scenes.png"
var frames := 0


func _initialize() -> void:
	var a := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		a[args[i].trim_prefix("--")] = args[i + 1]
	out = String(a.get("out", out))
	var at := float(a.get("at", 1.4))
	var t := OrderTexts.new("ru")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for k in t.ui_list("chapters").size():
		var s: Control = SceneIntro.new()
		if a.has("boss"):
			s.setup(k, k, t.ui("boss_title"), String(t.data["bosses"][k]["name"]))
		else:
			s.setup(k, -1, "Глава %d" % (k + 1), String(t.ui_list("chapters")[k]))
		s.set_process(false)
		s.clip_contents = true
		root.add_child(s)
		s.set_anchors_preset(Control.PRESET_TOP_LEFT)
		s.position = Vector2((k % 6) * 275, (k / 6) * 615)
		s.size = Vector2(270, 610)
		s._t = at


func _process(_d: float) -> bool:
	frames += 1
	var k := 0
	for s in root.get_children():
		if s is Control:
			s.position = Vector2((k % 6) * 275, (k / 6) * 615)
			s.size = Vector2(270, 610)
			s.queue_redraw()
			k += 1
	if frames == 5:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
