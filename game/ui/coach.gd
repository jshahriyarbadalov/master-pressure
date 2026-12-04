## Обучение во время игры (T-39): затемнение с «окном» на нужном месте,
## пульсирующая рамка и реплика наставника. Шаг «действие» пропускает касание
## только в окно (по клетке-цели); шаг «объяснение» ждёт кнопку «Дальше».
extends Control

const PixelArt = preload("res://game/ui/pixel_art.gd")

signal next_pressed
signal skip_pressed

var target := Rect2()
var text := ""
var action := false  ## true — ждём действие игрока в окне, а не кнопку
var btn: Button
var skip: Button
var _t0 := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	btn = _mk_button(true)
	btn.pressed.connect(func(): next_pressed.emit())
	skip = _mk_button(false)
	skip.pressed.connect(func(): skip_pressed.emit())


func _mk_button(primary: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 32 if primary else 22)
	var st := PixelArt.button_styles()
	if primary:
		st["normal"] = st["normal"].duplicate()
		st["normal"].bg_color = Color("3a5f3f")
		st["hover"] = st["normal"]
	for k in st:
		b.add_theme_stylebox_override(k, st[k])
	b.add_theme_color_override("font_color", PixelArt.C["text"])
	add_child(b)
	return b


func show_step(rect: Rect2, msg: String, is_action: bool, next_text: String, skip_text: String) -> void:
	target = rect
	text = msg
	action = is_action
	btn.text = next_text
	btn.visible = not is_action
	skip.text = skip_text
	visible = true
	_t0 = Time.get_ticks_msec() / 1000.0
	# в шаге-действии касания проходят сквозь (их фильтрует main по клетке-цели)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if is_action else Control.MOUSE_FILTER_STOP
	_layout()
	queue_redraw()


func hide_coach() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _layout() -> void:
	var pad := 16.0
	btn.size = Vector2(size.x - pad * 2, 100)
	btn.position = Vector2(pad, size.y - 100 - pad - 110)  # над нижней панелью игры
	skip.size = Vector2(size.x * 0.5, 56)
	skip.position = Vector2(size.x - skip.size.x - pad, pad)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func _process(_d: float) -> void:
	if visible:
		queue_redraw()


## Где рисовать реплику: над окном, если окно в нижней половине, иначе под ним.
func bubble_rect() -> Rect2:
	var w := size.x - 48
	var h := 150.0
	var y := target.position.y - h - 40 if target.get_center().y > size.y * 0.5 else target.end.y + 40
	y = clampf(y, 80, size.y - h - 240)
	return Rect2(24, y, w, h)


func _draw() -> void:
	var dim := Color(0, 0, 0, 0.62)
	var r := target.grow(6)
	# затемнение вокруг окна — четыре прямоугольника
	draw_rect(Rect2(0, 0, size.x, r.position.y), dim)
	draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), dim)
	draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), dim)
	draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), dim)
	var t := Time.get_ticks_msec() / 1000.0 - _t0
	var a := 0.6 + 0.4 * sin(t * 5.0)
	draw_rect(r, Color(Color("f2c14e"), a), false, 6.0)
	var b := bubble_rect()
	draw_rect(b, Color("efe3c4"))
	draw_rect(b, Color("8a6a3a"), false, 4.0)
	# хвостик к окну
	var tip_y := r.position.y if b.position.y < r.position.y else r.end.y
	var base_y := b.end.y if b.position.y < r.position.y else b.position.y
	var cx := clampf(r.get_center().x, b.position.x + 30, b.end.x - 30)
	draw_colored_polygon(PackedVector2Array([Vector2(cx - 16, base_y), Vector2(cx + 16, base_y), Vector2(r.get_center().x, tip_y)]), Color("efe3c4"))
	var font := get_theme_default_font()
	draw_multiline_string(font, b.position + Vector2(20, 44), text, HORIZONTAL_ALIGNMENT_LEFT, b.size.x - 40, 28, 4, Color("2a1f1d"))
