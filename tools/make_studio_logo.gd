## Логотип «Active Dream Studio» в PNG — из того же рисунка, что заставка в игре
## (game/ui/studio_intro.gd), чтобы логотип и заставка не расходились.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1024x1024 -s tools/make_studio_logo.gd -- --out store/studio/logo_1024.png [--clear 1]
## Размер картинки = --resolution (квадрат). --clear 1 — прозрачный фон (для наложения), иначе тёмный фон игры.
extends SceneTree

const StudioIntro = preload("res://game/ui/studio_intro.gd")

var intro: Control
var out := "logo.png"
var frames := 0


func _initialize() -> void:
	var a := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		a[args[i].trim_prefix("--")] = args[i + 1]
	out = String(a.get("out", out))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var px := float(mini(root.size.x, root.size.y))
	root.transparent_bg = a.get("clear", "0") == "1"
	# рисунок заставки рассчитан на экран 720 px; 520 — квадрат, где знак с надписью
	# занимает ~80 % ширины, а масштаб растягивает его до нужного размера
	var base := 520.0
	intro = StudioIntro.new()
	intro.clear_bg = root.transparent_bg
	root.add_child(intro)
	intro.size = Vector2(base, base)
	intro.scale = Vector2.ONE * (px / base)


func _process(_delta: float) -> bool:
	intro.modulate.a = 1.0
	intro.stop_animation()
	frames += 1
	if frames == 4:
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		root.get_texture().get_image().save_png(out)
		print("логотип: ", out)
		quit()
	return false
