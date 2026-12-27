## Панель мастера-помощника (T-61, 1.0.13): лицо, совет и две кнопки —
## «Понятно» и «Сделай ход · 20 монет» (второй уровень подсказки).
## Встаёт на место карточки заказа, поле не закрывает: видно и совет, и подсвеченные клетки.
## Касание по полю работает сразу — панель закроется сама (main._refresh).
extends Control

const GameTheme = preload("res://game/ui/game_theme.gd")
const UiStyle = preload("res://game/ui/ui_style.gd")
const Face = preload("res://game/ui/face.gd")

signal move_pressed
signal ad_pressed

const BTN_H := 92.0
const PAD := 20.0

var btn_ok: Button
var btn_move: Button
var btn_ad: Button     ## «Бесплатно за ролик» (T-90) — видна, только когда ролик готов
var name_l: Label
var text_l: Label
var note_l: Label
var _t0 := 0.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	name_l = _label(22, UiStyle.col("ink_dim"))
	text_l = _label(26, UiStyle.col("ink"))
	text_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	text_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# без этого надпись помнит высоту прежнего текста, и новый совет уезжает под кнопки (T-90)
	text_l.clip_text = true
	note_l = _label(17, UiStyle.col("ink_dim"))
	note_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	resized.connect(relayout)


func _label(fs: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Кнопки делает main (общая фабрика с «живым» нажатием), панель их только расставляет.
func setup(ok: Button, move: Button, ad: Button) -> void:
	btn_ok = ok
	btn_move = move
	btn_ad = ad
	btn_ad.visible = false
	for b in [ok, move, ad]:
		if b.get_parent() != null:
			b.get_parent().remove_child(b)
		b.clip_text = true  # ширину задаёт панель, а не длина подписи; шрифт подгонит UiStyle.fit
		add_child(b)
	ok.pressed.connect(close)
	move.pressed.connect(func(): move_pressed.emit())
	ad.pressed.connect(func(): ad_pressed.emit())


func open(who: String, text: String, ok_text: String, move_text: String, note: String, can_move: bool, ad_text := "") -> void:
	name_l.text = who
	text_l.text = text
	note_l.text = note
	btn_ok.text = ok_text
	btn_move.text = move_text
	btn_move.disabled = not can_move
	UiStyle.apply(btn_ok, "primary", "", 30)
	UiStyle.apply(btn_move, "hint", "", 28)
	btn_ad.visible = ad_text != ""
	btn_ad.text = ad_text
	UiStyle.apply(btn_ad, "primary", "", 28)
	if btn_ad.visible:
		UiStyle.apply(btn_ok, "normal", "", 28)
	visible = true
	_t0 = _now()
	relayout()
	queue_redraw()


func close() -> void:
	visible = false


func relayout() -> void:
	if btn_ok == null or size.x < 100.0:
		return
	var y := size.y - PAD - BTN_H
	var w := size.x - 2 * (PAD + 14)
	var okw := floorf(w * 0.40)
	var x0 := PAD + 14
	if btn_ad.visible:  # три кнопки в ряд: «Понятно», ход за монеты, ход за ролик
		okw = floorf(w * 0.25)
		var mw := floorf((w - okw - 24) * 0.47)
		btn_move.position = Vector2(x0 + okw + 12, y)
		btn_move.size = Vector2(mw, BTN_H)
		btn_ad.position = Vector2(x0 + okw + mw + 24, y)
		btn_ad.size = Vector2(w - okw - mw - 24, BTN_H)
	else:
		btn_move.position = Vector2(x0 + okw + 14, y)
		btn_move.size = Vector2(w - okw - 14, BTN_H)
	btn_ok.position = Vector2(x0, y)
	btn_ok.size = Vector2(okw, BTN_H)
	for b in [btn_ok, btn_move, btn_ad]:
		UiStyle.fit(b)
	var x := 186.0
	name_l.position = Vector2(x, 22)
	name_l.size = Vector2(size.x - x - 40, 30)
	note_l.position = Vector2(x, y - 30)
	note_l.size = Vector2(size.x - x - 36, 24)
	var box := Rect2(x, 52, size.x - x - 36, y - 34 - 52)
	# текст подгоняется под место: 4 языка разной длины, экраны разной высоты
	var font := text_l.get_theme_font("font")
	var fs := 28
	while fs > 18 and font.get_multiline_string_size(text_l.text, HORIZONTAL_ALIGNMENT_LEFT, box.size.x, fs).y > box.size.y:
		fs -= 1
	text_l.add_theme_font_size_override("font_size", fs)
	text_l.position = box.position
	text_l.size = box.size


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _process(_d: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	var t := _now()
	var k := clampf((t - _t0) / 0.25, 0.0, 1.0)
	var r := Rect2(10, 4, size.x - 20, size.y - 12)  # чуть больше карточки: её хомуты не торчат из-под панели
	var sh := UiStyle.panel("card")
	sh.bg_color = UiStyle.col("card_shadow")
	sh.draw(get_canvas_item(), Rect2(r.position + Vector2(0, 7), r.size))
	var p := UiStyle.panel("card")
	p.set_border_width_all(5)
	p.border_color = GameTheme.g("copper")
	p.draw(get_canvas_item(), r)
	# мастер «выглядывает» при открытии и чуть покачивается
	var y := (size.y - PAD - BTN_H) * 0.5 + 6.0
	var rad := minf(66.0, y - 20.0)
	var c := Vector2(100, y + 26.0 * pow(1.0 - k, 3) + 1.5 * sin(t * 2.0))
	Face.draw(self, c, rad, Face.MASTER, "calm", t, UiStyle.room("bathroom").lightened(0.35), GameTheme.g("copper"))
