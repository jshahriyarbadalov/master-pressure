## Все лица одним листом — посмотреть глазами после правок в game/ui/face.gd:
##   xvfb-run -a -s "-screen 0 1500x1500x24" godot --rendering-driver opengl3 --resolution 1400x1240 -s tools/face_sheet.gd -- --out faces.png [--mood worried|upset|happy|calm] [--from N --count N --cols N]
extends SceneTree

const Face = preload("res://game/ui/face.gd")
const UiStyle = preload("res://game/ui/ui_style.gd")
const GameTheme = preload("res://game/ui/game_theme.gd")

var out := "faces.png"
var mood := "worried"
var from := 0
var count := 999
var cols := 14
var frames := 0
var sheet: Control


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		match args[i]:
			"--out": out = args[i + 1]
			"--mood": mood = args[i + 1]
			"--from": from = int(args[i + 1])
			"--count": count = int(args[i + 1])
			"--cols": cols = int(args[i + 1])
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	sheet = Control.new()
	root.add_child(sheet)
	sheet.draw.connect(_draw_sheet)


func _draw_sheet() -> void:
	var w := float(root.size.x)
	var step := w / cols
	sheet.draw_rect(Rect2(Vector2.ZERO, Vector2(root.size)), GameTheme.c("bg"))
	var ids: Array = Face.SPEC.keys().slice(from, from + count)
	for k in ids.size():
		var c := Vector2((k % cols + 0.5) * step, (k / cols + 0.5) * step * 1.22)
		Face.draw(sheet, c, step * 0.40, ids[k], mood, 1.0 if not Face.blinking(ids[k], 1.0) else 1.3, UiStyle.room(["kitchen", "bathroom", "garden", "school", "marble"][k % 5]).lightened(0.35), GameTheme.g("outline"))
		sheet.draw_string(sheet.get_theme_default_font(), c + Vector2(-step * 0.3, step * 0.60), ids[k], HORIZONTAL_ALIGNMENT_CENTER, step * 0.6, int(step * 0.14), GameTheme.c("text"))


func _process(_d: float) -> bool:
	frames += 1
	if frames == 4:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
