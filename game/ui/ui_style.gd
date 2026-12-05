## Стиль интерфейса (T-43): кнопки и карточка заказа. Поле (карта) не меняется.
##   workshop — тёплая «мастерская»: латунь и медь, кнопки-«клавиши» с объёмным низом;
##   glass    — тёмное стекло и голубое свечение воды, кнопки-капсулы;
##   cartoon  — яркий мультяшный: толстый контур, тень, у каждого действия свой цвет.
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
		"btn": "3b82c4", "btn_border": "1b2a3a", "btn_text": "ffffff", "btn_edge": "1b2a3a",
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


## Цвет кнопок по действию (только cartoon): у каждого своё.
const ACTION := {"menu": "6c63c9", "undo": "3b82c4", "restart": "e08a2e"}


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
	match kind:
		"primary":
			bg = Color(d["primary"])
			edge = Color(d["primary_edge"])
		"hint":
			bg = Color(d["hint"])
			edge = Color(d["hint_edge"])
			if current == "glass":
				border = edge
		_:
			if current == "cartoon" and ACTION.has(action):
				bg = Color(ACTION[action])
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


## Панель-карточка: скруглённая, с тенью (в cartoon — жёсткой, со сдвигом).
static func panel(bg_key: String, radius_scale := 1.0) -> StyleBoxFlat:
	var d: Dictionary = S[current]
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(d[bg_key])
	sb.set_corner_radius_all(int(int(d["radius"]) * radius_scale))
	sb.corner_detail = 10
	sb.anti_aliasing = true
	return sb
