## Стиль интерфейса (T-43): кнопки и карточка заказа. Поле (карта) не меняется.
##   workshop — тёплая «мастерская»: латунь и медь, кнопки-«клавиши» с объёмным низом;
##   glass    — тёмное стекло и голубое свечение воды, кнопки-капсулы;
##   cartoon  — яркий мультяшный: толстый контур, тень, у каждого действия свой цвет.
##              С T-51 (1.0.8) цвета кнопок взяты из палитры самой игры — см. KIT.
extends RefCounted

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
		"radius": 26, "border": 4, "lift": 7,
		"btn": "2e4f7c", "btn_border": "101a2a", "btn_text": "fff3dc", "btn_edge": "101a2a",
		"primary": "4cb050", "primary_edge": "1b2a3a", "hint": "f2b12e", "hint_edge": "1b2a3a",
		"card": "fffdf6", "card_border": "1b2a3a", "card_shadow": "1b2a3a",
		"bubble": "eef6ff", "row": "f1ece0", "ink": "1b2a3a", "ink_dim": "5d6b7a",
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
const KIT := {
	"normal": ["2e4f7c", "5b84b8", "101a2a"],   # сталь в тени: обычные кнопки
	"primary": ["b8652e", "e6a96a", "4a2a16"],  # медь труб и заголовка: главное действие
	"water": ["2f7fc0", "8cc2ff", "12305a"],    # вода бака: заказ дня
	"hint": ["c9962a", "f3dc7a", "5a4210"],     # латунь: подсказка
	"menu": ["5a4596", "a48fe0", "221846"],     # лиловая вода: меню
	"restart": ["a8472f", "e08a6a", "3e170e"],  # кирпич стены: заново
	"festive": ["a3283a", "ec8592", "3a0c14"],  # T-52: новогодний красный — кнопка события
}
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
	else:  # стекло: мягкое свечение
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
	# блик сверху, как скос у плиток поля; при нажатии кнопка «проседает» вместе с ним
	var d: Dictionary = S[current]
	var r := float(d["radius"])
	var y := float(d["border"]) + 4.0
	if b.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED]:
		y += float(d["lift"]) - 2.0
	var a := 0.35 if b.disabled else 0.8
	b.draw_rect(Rect2(r * 0.75, y, b.size.x - r * 1.5, 4.0), Color(b.get_meta("hl"), a))


## Панель-карточка: скруглённая, с тенью (в cartoon — жёсткой, со сдвигом).
static func panel(bg_key: String, radius_scale := 1.0) -> StyleBoxFlat:
	var d: Dictionary = S[current]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(d[bg_key])
	sb.set_corner_radius_all(int(int(d["radius"]) * radius_scale))
	sb.corner_detail = 10
	sb.anti_aliasing = true
	return sb
