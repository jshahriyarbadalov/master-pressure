## Стиль интерфейса (T-43): кнопки и карточка заказа. Поле (карта) не меняется.
##   workshop — тёплая «мастерская»: латунь и медь, кнопки-«клавиши» с объёмным низом;
##   glass    — тёмное стекло и голубое свечение воды, кнопки-капсулы;
##   cartoon  — яркий мультяшный: толстый контур, тень, у каждого действия свой цвет.
##              С T-51 (1.0.8) цвета кнопок взяты из палитры самой игры — см. KIT.
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")

static var current := "cartoon"

const S := {
	"workshop": {
		"radius": 18, "border": 3, "lift": 6,
		"btn": "6b4a2b", "btn_border": "e6a96a", "btn_text": "fff3dc", "btn_edge": "3a2414",
		"primary": "3f8a55", "primary_edge": "1f4a2c", "hint": "c9962a", "hint_edge": "6b4a10",
		"card": "f3e6c8", "card_border": "b98a52", "card_shadow": "00000055",
		"bubble": "fffaf0", "row": "ead9b4", "ink": "2a1f1d", "ink_dim": "7a6a55",
		"band": false, "paper_edge": true,
	},
	"glass": {
		"radius": 30, "border": 2, "lift": 0,
		"btn": "1c2a3d", "btn_border": "5fc8f0", "btn_text": "dff6ff", "btn_edge": "0b1320",
		"primary": "1d7a8f", "primary_edge": "0b3a45", "hint": "2a3550", "hint_edge": "f2c14e",
		"card": "16233a", "card_border": "3a6f9a", "card_shadow": "00000088",
		"bubble": "22344f", "row": "1d2d45", "ink": "e6f4ff", "ink_dim": "8fb3cc",
		"band": false, "paper_edge": false,
	},
	"cartoon": {
		"radius": 26, "border": 4, "lift": 0,
		"btn": "2e4f7c", "btn_border": "101a2a", "btn_text": "fff3dc", "btn_edge": "101a2a",
		"primary": "4cb050", "primary_edge": "1b2a3a", "hint": "f2b12e", "hint_edge": "1b2a3a",
		# T-60: карточки и окна — тёмное стекло (как поле), текст кремовый
		"card": "22364f", "card_border": "0d1420", "card_shadow": "0d1420",
		"bubble": "2c4766", "row": "1f2c3d", "ink": "fff3dc", "ink_dim": "a9c4e0",
		"band": true, "paper_edge": false,
	},
}

## Яркий цвет помещения — полоса шапки карточки в cartoon, акцент в остальных.
const ROOM := {
	"kitchen": "e07a5f", "bathroom": "4aa3d8", "parquet": "c98b4f", "garden": "6bb04a", "cafe": "c46bb0",
	"school": "4fae8a", "garage": "8a95a5", "marble": "9a8fd0", "carpet": "d65a6a", "courtyard": "d6a44a",
}


static func room(theme: String) -> Color:
	return Color(ROOM.get(theme, "8a95a5"))


## Цвет кнопок по действию (только cartoon): у каждого своё (ключ в KIT).
const ACTION := {"menu": "menu", "undo": "normal", "restart": "restart"}

## T-51: кнопки cartoon в цветах игры — [фон, блик сверху, тёмный край/контур].
## Блик и тёмный край — как скос у плиток поля (cell_hi / cell_lo) и контур у труб.
const KIT := GameTheme.KIT  ## T-62: палитра кнопок живёт в game_theme.gd
const PAD_X := 22  ## поле слева и справа: текст не доходит до краёв кнопки
const MIN_FONT := 16


static func _kit_key(kind: String, action: String) -> String:
	if kind == "normal" and ACTION.has(action):
		return ACTION[action]
	return kind if KIT.has(kind) else "normal"


static func col(key: String) -> Color:
	return Color(S[current][key])


static func flag(key: String) -> bool:
	return bool(S[current][key])


## Стили кнопки: kind — normal / primary / hint, action — имя иконки (для цвета в cartoon).
static func button(kind: String = "normal", action: String = "") -> Dictionary:
	var d: Dictionary = S[current]
	var bg := Color(d["btn"])
	var edge := Color(d["btn_edge"])
	var border := Color(d["btn_border"])
	if current == "cartoon":
		var kit: Array = KIT[_kit_key(kind, action)]
		bg = Color(kit[0])
		edge = Color(kit[2])
		border = edge
	else:
		match kind:
			"primary":
				bg = Color(d["primary"])
				edge = Color(d["primary_edge"])
			"hint":
				bg = Color(d["hint"])
				edge = Color(d["hint_edge"])
				if current == "glass":
					border = edge
	var n := StyleBoxFlat.new()
	n.bg_color = bg
	n.set_corner_radius_all(int(d["radius"]))
	n.set_border_width_all(int(d["border"]))
	n.border_color = border if current != "workshop" or kind == "normal" else bg.lightened(0.35)
	n.corner_detail = 10
	n.anti_aliasing = true
	var lift := int(d["lift"])
	if lift > 0:  # объёмный низ: тень без размытия, смещённая вниз
		n.shadow_color = edge
		n.shadow_size = 0
		n.shadow_offset = Vector2(0, lift)
		n.expand_margin_bottom = 0
	elif current != "cartoon":  # стекло: мягкое свечение
		n.shadow_color = Color(border, 0.35)
		n.shadow_size = 10
	n.content_margin_top = 6
	n.content_margin_bottom = 6
	n.content_margin_left = PAD_X
	n.content_margin_right = PAD_X
	var p: StyleBoxFlat = n.duplicate()
	p.bg_color = bg.darkened(0.15)
	if lift > 0:
		p.shadow_offset = Vector2(0, 2)
		p.expand_margin_top = -(lift - 2)
		p.expand_margin_bottom = lift - 2
	var dis: StyleBoxFlat = n.duplicate()
	dis.bg_color = Color(bg, 0.45).darkened(0.3)
	dis.border_color = Color(border, 0.4)
	dis.shadow_color = Color(edge, 0.4)
	return {"normal": n, "hover": n, "pressed": p, "disabled": dis, "focus": StyleBoxEmpty.new()}


static func text_color() -> Color:
	return Color(S[current]["btn_text"])


## T-51: всё оформление кнопки разом — фоны состояний, цвет и контур текста, блик
## сверху и подгон размера шрифта, чтобы текст не доходил до краёв.
## base_font — желаемый размер; если текст не влезает, шрифт уменьшается (не меньше MIN_FONT).
static func apply(b: Button, kind := "normal", action := "", base_font := -1) -> void:
	var st := button(kind, action)
	for k in st:
		b.add_theme_stylebox_override(k, st[k])
	var tc := text_color()
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, tc)
	b.add_theme_color_override("font_disabled_color", Color(tc, 0.45))
	if base_font > 0:
		b.set_meta("fit_base", base_font)
	elif not b.has_meta("fit_base"):
		b.set_meta("fit_base", b.get_theme_font_size("font_size"))
	b.remove_meta("fit_key")
	if current == "cartoon":
		var kit: Array = KIT[_kit_key(kind, action)]
		b.set_meta("hl", Color(kit[1]))
		b.add_theme_color_override("font_outline_color", Color(kit[2]))
		b.add_theme_constant_override("outline_size", 6)
	else:
		b.remove_meta("hl")
		b.add_theme_constant_override("outline_size", 0)
	if current == "cartoon":
		# T-60: жидкость — отдельный слой ПОД текстом (show_behind_parent), стиль кнопки — только контур
		b.set_meta("liquid", GameTheme.kit(_kit_key(kind, action), 0))
		b.set_meta("empty_glass", _kit_key(kind, action) in ["normal", "menu", "card"])
		for k in ["normal", "hover", "pressed", "disabled", "focus"]:
			var sbk = b.get_theme_stylebox(k)
			if sbk is StyleBoxFlat:
				sbk.bg_color = GameTheme.c("shade", 0.0) if k != "focus" else sbk.bg_color
				sbk.set_border_width_all(int(S[current]["border"]))
				sbk.border_width_bottom = int(S[current]["border"]) + 4
				sbk.border_color = GameTheme.g("outline")
		if not b.has_node("Liquid"):
			var layer := Control.new()
			layer.name = "Liquid"
			layer.show_behind_parent = true
			layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.set_anchors_preset(Control.PRESET_FULL_RECT)
			layer.draw.connect(func(): _draw_liquid(b, layer))
			b.add_child(layer)
	if not b.has_meta("ui_hooked"):
		b.set_meta("ui_hooked", true)
		b.draw.connect(func(): _on_draw(b))
		b.resized.connect(func(): fit(b))
	fit(b)
	b.queue_redraw()


## Подогнать шрифт: ширина текста (с контуром) ≤ ширина кнопки − поля слева и справа.
static func fit(b: Button) -> void:
	if b.size.x < 10.0 or not b.has_meta("fit_base"):
		return
	var base := int(b.get_meta("fit_base"))
	var font := b.get_theme_font("font")
	var sb := b.get_theme_stylebox("normal")
	var avail := b.size.x - sb.get_content_margin(SIDE_LEFT) - sb.get_content_margin(SIDE_RIGHT) - b.get_theme_constant("outline_size")
	if b.icon != null and b.vertical_icon_alignment == VERTICAL_ALIGNMENT_CENTER:
		avail -= b.icon.get_width() + b.get_theme_constant("h_separation")
	var fs := base
	while fs > MIN_FONT and font.get_multiline_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > avail:
		fs -= 1
	b.add_theme_font_size_override("font_size", fs)
	b.set_meta("fit_key", "%s|%d|%d" % [b.text, int(b.size.x), base])


static func _on_draw(b: Button) -> void:
	# текст поменяли после подгона (язык, цена подсказки) — подогнать заново
	if b.get_meta("fit_key", "") != "%s|%d|%d" % [b.text, int(b.size.x), int(b.get_meta("fit_base", 0))]:
		(func(): fit(b)).call_deferred()
	if not b.has_meta("hl"):
		return
	# T-60 «Стекло и медь»: стенка трубки, уровень жидкости, блик, хомуты, живая вода
	var d: Dictionary = S[current]
	var r := minf(float(d["radius"]), b.size.y / 2.0)
	var bw := float(d["border"])
	var dy := 0.0
	if b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]:
		dy = float(d["lift"]) - 2.0
	var inner := Rect2(bw, bw + dy, b.size.x - 2 * bw, b.size.y - 2 * bw - 4)
	var a := 0.35 if b.disabled else 0.8
	if b.has_node("Liquid"):
		b.get_node("Liquid").queue_redraw()
	# блик сверху
	b.draw_line(Vector2(r * 0.8, bw + 7 + dy), Vector2(b.size.x - r * 0.8, bw + 7 + dy), Color(b.get_meta("hl"), a * 0.8), 3.0, true)
	# стенка трубки: кольцо стекла внутри контура — жидкость видна «внутри»
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = GameTheme.g("glass")
	rim.set_border_width_all(4)
	rim.set_corner_radius_all(int(r - bw))
	rim.corner_detail = 8
	rim.anti_aliasing = true
	b.draw_style_box(rim, inner)
	# медные хомуты у широких кнопок
	if b.size.x >= 400.0 and not b.get_meta("no_clamps", false):
		for cx in [r * 0.9, b.size.x - r * 0.9]:
			var cr := Rect2(cx - 6, bw - 2 + dy, 12, b.size.y - 2 * bw)
			b.draw_rect(cr.grow(2), GameTheme.g("outline"))
			b.draw_rect(cr, GameTheme.g("copper"))
			b.draw_rect(Rect2(cr.position, Vector2(4, cr.size.y)), GameTheme.g("copper_hi"))


## T-60: стекло и жидкость кнопки — рисуется слоем под текстом. Уровень (meta "level")
## показывает прогресс; «живая» кнопка (meta "live") — бегущие блики и пузырьки.
static func _draw_liquid(b: Button, layer: Control) -> void:
	var d: Dictionary = S[current]
	var bw := float(d["border"])
	var r := minf(float(d["radius"]), b.size.y / 2.0)
	var inner := Rect2(bw, bw, b.size.x - 2 * bw, b.size.y - 2 * bw - 4)
	var glass := StyleBoxFlat.new()
	glass.bg_color = GameTheme.g("glass") if not b.disabled else GameTheme.g("glass_dry")
	glass.set_corner_radius_all(int(r - bw))
	glass.corner_detail = 8
	glass.anti_aliasing = true
	layer.draw_style_box(glass, inner)
	if b.get_meta("empty_glass", true) or b.disabled:
		return
	var lvl := clampf(float(b.get_meta("level", 1.0)), 0.0, 1.0)
	var liquid := StyleBoxFlat.new()
	liquid.bg_color = b.get_meta("liquid")
	var top_r := int(r - bw) if lvl > 0.92 else 4
	liquid.corner_radius_top_left = top_r
	liquid.corner_radius_top_right = top_r
	liquid.corner_radius_bottom_left = int(r - bw)
	liquid.corner_radius_bottom_right = int(r - bw)
	liquid.corner_detail = 8
	liquid.anti_aliasing = true
	var lh := inner.size.y * lvl
	var lr := Rect2(inner.position.x, inner.end.y - lh, inner.size.x, lh)
	layer.draw_style_box(liquid, lr)
	if b.get_meta("live", false):
		var t := Time.get_ticks_msec() / 1000.0
		var mid := lr.get_center().y
		var period := 34.0
		var x := lr.position.x + r * 0.6 - period + fposmod(t * 60.0, period)
		while x < lr.end.x - r * 0.6:
			if x > lr.position.x + r * 0.6:
				layer.draw_line(Vector2(x, mid), Vector2(minf(x + 12.0, lr.end.x - r * 0.6), mid), GameTheme.c("light", 0.45), 3.0)
			x += period
		for k in 4:
			var bx := lr.position.x + r + fposmod(k * 97.0, maxf(1.0, lr.size.x - 2 * r))
			var by := lr.end.y - 8.0 - fposmod(t * 22.0 + k * 13.0, maxf(8.0, lh - 12.0))
			layer.draw_rect(Rect2(bx, by, 4, 4), GameTheme.c("light", 0.7))
		# не из draw через call_deferred: это зацикливает очередь сообщений в том же кадре
		if not layer.get_tree().process_frame.is_connected(layer.queue_redraw):
			layer.get_tree().process_frame.connect(layer.queue_redraw, CONNECT_ONE_SHOT)


## Панель-карточка: скруглённая, с тенью (в cartoon — жёсткой, со сдвигом).
static func panel(bg_key: String, radius_scale := 1.0) -> StyleBoxFlat:
	var d: Dictionary = S[current]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(d[bg_key])
	sb.set_corner_radius_all(int(int(d["radius"]) * radius_scale))
	sb.corner_detail = 10
	sb.anti_aliasing = true
	return sb
