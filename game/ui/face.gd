## Лица персонажей (T-61, 1.0.13): портрет из частей, нарисован кодом.
## У каждого клиента, босса и новогоднего гостя своя внешность (SPEC) — задана вручную
## по имени и роли: бабушка в платке, капитан в фуражке, буровик в каске.
## Места («Кафе», «Гостиница») говорят голосом работника — рисуем его.
## Настроение: "worried" — ждёт воду, "upset" — условие нарушено, "happy" — заказ выполнен,
## "calm" — мастер.
## Цвета — GameTheme.FACE. Новый персонаж = одна строка в SPEC (тест следит, что есть у всех
## и что двух одинаковых нет).
extends RefCounted

const GameTheme = preload("res://game/ui/game_theme.gd")

const MASTER := "mentor"  ## лицо мастера-помощника; он же наставник в обучении

## id → "пол возраст волосы цвет_волос кожа одежда [добавки…]"
## пол: m f; возраст: y (молодой) a (взрослый) o (пожилой)
## волосы: short side curly buzz bald wavy | long bob bun fluffy pony braid | hid (под убором)
## добавки: mustache beard stubble glasses earrings flower bowtie tie coat apron phones drop (капля на кепке)
##   и убор hat_<вид>_<цвет ткани>: cap bcap chef captain helmet santa tiara straw papakha
##   skullcap beanie band nurse scarf
const SPEC := {
	"c01": "f a bun black 1 c_red earrings",
	"c02": "m a side black 1 c_navy glasses tie",
	"c03": "f o bun grey 0 c_purple glasses",
	"c04": "m y side brown 1 c_white bowtie",
	"c05": "m y short black 1 c_teal",
	"c06": "f o hid grey 1 c_green hat_scarf_c_red",
	"c07": "m y curly black 1 c_purple phones",
	"c08": "m a short black 2 c_blue mustache",
	"c09": "f y long chestnut 1 c_pink earrings",
	"c10": "m o hid grey 2 c_grey mustache hat_cap_c_brown",
	"c11": "f y long brown 1 c_yellow hat_straw_c_yellow",
	"c12": "f y pony brown 0 c_lime",
	"c13": "m o bald grey 1 c_white glasses beard coat",
	"c14": "f a bob blond 0 c_blue",
	"c15": "m a hid black 2 c_white mustache apron hat_skullcap_c_red",
	"c16": "m y buzz black 2 c_orange hat_band_c_red",
	"c17": "f a hid brown 1 c_teal hat_scarf_c_green",
	"c18": "m a hid black 1 c_white mustache hat_chef_c_white",
	"c19": "m a hid brown 2 c_navy stubble hat_bcap_c_red",
	"c20": "f y bun black 0 c_navy earrings bowtie",
	"c21": "f y wavy black 1 c_white flower",
	"c22": "m o hid white 2 c_brown beard hat_papakha_c_black",
	"c23": "f a bob brown 0 c_purple glasses",
	"c24": "f y wavy brown 1 c_orange",
	"c25": "m y hid black 1 c_yellow hat_bcap_c_blue",
	"c26": "f a fluffy red 0 c_green earrings",
	"c27": "m a hid brown 1 c_white beard hat_chef_c_white",
	"c28": "m y side chestnut 0 c_teal glasses",
	"c29": "m a short brown 0 c_white coat stubble",
	"c30": "m o hid white 2 c_grey mustache hat_skullcap_c_black",
	"b01": "m o bald grey 2 c_green mustache",
	"b02": "f a bob black 1 c_red earrings",
	"b03": "m y hid black 1 c_white beard apron hat_skullcap_c_green",
	"b04": "f o hid white 1 c_brown glasses hat_scarf_c_blue",
	"b05": "m a hid brown 2 c_navy beard hat_captain_c_navy",
	"b06": "f y pony chestnut 0 c_green flower",
	"b07": "f a hid black 1 c_yellow earrings hat_scarf_c_purple",
	"b08": "f y bun chestnut 1 c_orange glasses",
	"b09": "m a buzz brown 2 c_red mustache hat_band_c_white",
	"b10": "m o hid grey 1 c_brown beard hat_cap_c_grey",
	"b11": "f y hid black 1 c_white hat_nurse_c_white",
	"b12": "m y hid brown 0 c_white hat_chef_c_white",
	"b13": "m a hid black 2 c_blue mustache hat_helmet_c_orange",
	"b14": "f o hid grey 2 c_red hat_scarf_c_yellow",
	"b15": "f y pony black 0 c_blue glasses",
	"b16": "m o hid grey 2 c_lime mustache hat_straw_c_yellow",
	"b17": "f a braid black 1 c_red",
	"b18": "m y curly brown 1 c_white bowtie",
	"b19": "m y hid blond 2 c_white hat_bcap_c_orange",
	"b20": "f a long chestnut 1 c_purple earrings flower",
	"b21": "m a hid brown 2 c_yellow beard hat_beanie_c_navy",
	"b22": "f a hid brown 1 c_white hat_chef_c_white",
	"b23": "m y buzz black 1 c_teal beard",
	"b24": "f y braid brown 1 c_lime hat_straw_c_yellow",
	"b25": "f a bun red 0 c_teal glasses",
	"b26": "m o hid white 1 c_navy beard hat_beanie_c_red",
	"b27": "f a bob grey 1 c_navy glasses earrings",
	"b28": "m y hid brown 1 c_orange hat_helmet_c_yellow",
	"b29": "m a hid black 2 c_white glasses hat_chef_c_white",
	"b30": "f a long black 0 c_white coat glasses",
	"b31": "m a side brown 2 c_blue mustache tie",
	"b32": "m o hid white 2 c_black beard hat_captain_c_white",
	"b33": "f y long brown 1 c_brown glasses",
	"b34": "m o hid white 1 c_green beard hat_straw_c_lime",
	"b35": "f o hid grey 1 c_white earrings hat_chef_c_white",
	"b36": "m y hid black 2 c_grey stubble hat_helmet_c_grey",
	"i01": "f o hid brown 1 c_blue hat_scarf_c_pink",
	"i02": "m a short grey 1 c_white mustache apron",
	"i03": "m a bald black 2 c_teal beard",
	"i04": "m y hid black 1 c_red mustache apron hat_cap_c_white",
	"i05": "m o hid grey 2 c_yellow mustache hat_beanie_c_teal",
	"i06": "m a curly black 2 c_purple mustache",
	"i07": "f y fluffy black 1 c_brown apron",
	"i08": "m o side grey 1 c_navy mustache bowtie",
	"i09": "f y bob red 0 c_yellow",
	"m01": "f o hid white 0 c_purple hat_scarf_c_red",
	"m02": "m y wavy brown 0 c_orange beard",
	"m03": "f a braid blond 0 c_red apron",
	"m04": "m a hid brown 1 c_white beard hat_papakha_c_grey",
	"m05": "f a hid chestnut 0 c_navy hat_bcap_c_red",
	"m06": "f y bun blond 0 c_pink earrings",
	"m07": "m o side white 0 c_white glasses beard coat",
	"m08": "m a hid black 1 c_green mustache hat_beanie_c_brown",
	"m09": "f y hid chestnut 0 c_teal hat_beanie_c_white",
	"l01": "f o fluffy white 0 c_blue glasses earrings",
	"l02": "m a hid black 2 c_red stubble hat_bcap_c_navy",
	"l03": "m a bald red 0 c_green beard apron",
	"l04": "f a hid blond 0 c_lime hat_straw_c_white",
	"l05": "m o side grey 0 c_black glasses tie",
	"l06": "m o curly white 0 c_brown glasses bowtie",
	"l07": "f a braid black 3 c_teal apron hat_band_c_yellow",
	"l08": "m y curly red 0 c_black phones",
	"l09": "m a hid brown 0 c_brown mustache tie hat_cap_c_brown",
	"n01": "f a bun black 2 c_orange apron earrings",
	"n02": "m a hid black 1 c_red mustache apron hat_chef_c_white",
	"n03": "m a short black 2 c_yellow glasses beard",
	"n04": "m o hid grey 3 c_purple beard hat_cap_c_black",
	"n05": "f y pony red 0 c_lime hat_band_c_white",
	"n06": "f a wavy red 0 c_red earrings flower",
	"n07": "m a hid brown 0 c_black mustache hat_helmet_c_red",
	"n08": "f o hid white 1 c_green hat_straw_c_yellow",
	"n09": "f y bob black 0 c_grey glasses phones",
	"w1": "m o hid white 0 c_red beard hat_santa_c_red",
	"w2": "f y braid blond 0 c_blue hat_tiara_c_blue",
	"w3": "f o hid white 0 c_red glasses hat_scarf_c_teal",
	"w4": "m y hid chestnut 0 c_blue hat_beanie_c_blue",
	"w5": "f y pony brown 1 c_green hat_santa_c_red",
	"w6": "m a side black 0 c_white mustache bowtie",
	"w7": "m a hid chestnut 1 c_orange beard hat_beanie_c_green",
	"boss0": "m a side grey 1 c_black tie",
	"boss1": "m o hid grey 2 c_purple beard hat_skullcap_c_purple",
	"boss2": "m a hid black 1 c_navy mustache hat_captain_c_white",
	"boss3": "m a bald brown 1 c_black glasses tie",
	"boss4": "m o hid white 2 c_brown glasses beard hat_straw_c_brown",
	"boss5": "f a bun blond 0 c_black glasses earrings",
	"boss6": "m y hid blond 0 c_teal hat_beanie_c_orange",
	"boss7": "m a hid grey 1 c_navy mustache hat_captain_c_red",
	"boss8": "f a wavy blond 1 c_teal earrings",
	"boss9": "m a hid grey 2 c_orange beard hat_helmet_c_white",
	"boss10": "m o bald white 1 c_brown glasses beard",
	"boss11": "m a hid grey 0 c_navy glasses mustache hat_captain_c_navy",
	"boss12": "f a hid black 3 c_navy glasses hat_captain_c_white",
	"boss13": "m o side white 0 c_navy glasses mustache tie",
	"friend": "f y pony chestnut 1 c_lime glasses phones",
	"bot1": "m y curly brown 0 c_yellow phones",
	"bot2": "f y bob black 0 c_teal earrings",
	"bot3": "m y hid brown 1 c_navy glasses hat_bcap_c_green",
	"bot4": "f y braid chestnut 1 c_red glasses",
	"bot5": "m a side black 1 c_orange beard",
	"bot6": "f a hid black 0 c_navy earrings hat_helmet_c_blue",
	"rauf": "m a hid black 2 c_orange mustache stubble hat_bcap_c_red",
	"master": "m o hid white 1 c_brown beard glasses hat_cap_c_navy",
	"mentor": "m a hid brown 1 c_blue mustache drop hat_bcap_c_navy",
}

static var _cache := {}


## Ключ портрета заказа: тот же выбор, что у OrderTexts.client().
static func key_of(order: Dictionary, client: Dictionary) -> String:
	if order.has("boss"):
		return "boss%d" % int(order["boss"])
	if order.has("secret"):
		return String(order["secret"])
	return String(client.get("id", ""))


static func has(id: String) -> bool:
	return SPEC.has(id)


static func parse(id: String) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var p := String(SPEC.get(id, SPEC[MASTER])).split(" ")
	var d := {"f": p[0] == "f", "age": p[1], "hair": p[2], "hc": GameTheme.f(p[3]), "skin": GameTheme.f("skin" + p[4]),
		"cloth": GameTheme.f(p[5]), "acc": [], "hat": "", "hatc": GameTheme.f("c_white")}
	for k in range(6, p.size()):
		if p[k].begins_with("hat_"):
			d["hat"] = p[k].get_slice("_", 1)
			d["hatc"] = GameTheme.f(p[k].substr(5 + String(d["hat"]).length()))
		else:
			d["acc"].append(p[k])
	_cache[id] = d
	return d


## Моргание: раз в несколько секунд веки закрыты ~0,13 с; у каждого лица своя фаза.
static func blinking(id: String, t: float) -> bool:
	return fposmod(t + absi(hash(id)) % 400 / 100.0, 3.7) < 0.13


## Портрет в круге радиуса r. bg — цвет круга, ring — цвет ободка.
static func draw(ci: CanvasItem, c: Vector2, r: float, id: String, mood: String, t: float, bg: Color, ring: Color) -> void:
	var d := parse(id)
	var u := r / 50.0
	ci.draw_circle(c, r, bg, true, -1.0, true)
	var P := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * u
	var line := GameTheme.f("line")
	var lw := maxf(1.2, 2.2 * u)
	var skin: Color = d["skin"]
	var hc: Color = d["hc"]
	var acc: Array = d["acc"]
	var hat: String = d["hat"]
	var old: bool = d["age"] == "o"
	var fem: bool = d["f"]
	# волосы сзади
	match String(d["hair"]):
		"long":
			_blob(ci, _round_rect(P.call(-25, -26), P.call(25, 34), 20 * u), hc, line, lw)
		"wavy":
			_blob(ci, _ell(P.call(0, -4), 30 * u, 30 * u), hc, line, lw)
			for s in [-1.0, 1.0]:
				_blob(ci, _ell(P.call(23 * s, 22), 10 * u, 13 * u), hc, line, lw)
		"bob":
			_blob(ci, _round_rect(P.call(-27, -28), P.call(27, 16), 19 * u), hc, line, lw)
		"fluffy":
			for a in 9:
				var q: Vector2 = P.call(0, -6) + Vector2.from_angle(PI * 0.86 + a * PI * 1.28 / 8.0) * 23 * u
				_blob(ci, _ell(q, 12 * u, 12 * u), hc, line, lw)
			ci.draw_colored_polygon(_ell(P.call(0, -8), 25 * u, 24 * u), hc)
		"bun":
			_blob(ci, _ell(P.call(0, -36), 11 * u, 10 * u), hc, line, lw)
			_blob(ci, _ell(P.call(0, -8), 24 * u, 25 * u), hc, line, lw)
		"pony":
			_blob(ci, _ell(P.call(27, -4), 9 * u, 20 * u), hc, line, lw)
			_blob(ci, _ell(P.call(0, -8), 24 * u, 25 * u), hc, line, lw)
		"braid":
			_blob(ci, _ell(P.call(0, -8), 24 * u, 25 * u), hc, line, lw)
			for k in 3:
				_blob(ci, _ell(P.call(24 + k, 8 + 11 * k), (8 - k) * u, 7 * u), hc, line, lw)
	if hat == "scarf":
		_blob(ci, _ell(P.call(0, -3), 27 * u, 31 * u), d["hatc"], line, lw)
	# плечи — часть круга портрета
	var body := PackedVector2Array()
	for k in 17:
		var a := PI * 0.5 + (k / 16.0 - 0.5) * PI * 0.70
		body.append(c + Vector2.from_angle(a) * (r - lw * 0.5))
	body.append(P.call(-24, 27))
	body.append(P.call(-9, 22))
	body.append(P.call(9, 22))
	body.append(P.call(24, 27))
	_blob(ci, body, d["cloth"], line, lw)
	_blob(ci, PackedVector2Array([P.call(-7, 12), P.call(7, 12), P.call(8, 25), P.call(0, 31), P.call(-8, 25)]), skin.darkened(0.12), line, lw * 0.7)
	_clothes(ci, P, u, d, line, lw)
	# уши и голова
	if hat != "scarf" and not (fem and d["hair"] in ["long", "bob", "wavy", "fluffy"]):
		for s in [-1.0, 1.0]:
			_blob(ci, _ell(P.call(20.5 * s, -2), 4.5 * u, 6 * u), skin.darkened(0.06), line, lw * 0.8)
	var head := _head(P.call(0, -4), 20.5 * u, (22.5 if fem else 23.5) * u, fem)
	_blob(ci, head, skin, line, lw)
	if acc.has("earrings"):
		for s in [-1.0, 1.0]:
			ci.draw_circle(P.call(20 * s, 8), 3.0 * u, GameTheme.c("gold"), true, -1.0, true)
			ci.draw_arc(P.call(20 * s, 8), 3.0 * u, 0, TAU, 12, line, lw * 0.5, true)
	_features(ci, P, u, d, mood, blinking(id, t), line, lw)
	_front_hair(ci, P, u, d, line, lw)
	if hat != "":
		_hat(ci, P, u, d, line, lw)
	if acc.has("flower"):
		for k in 5:
			ci.draw_circle(P.call(-17, -21) + Vector2.from_angle(k * TAU / 5.0) * 4.2 * u, 3.4 * u, GameTheme.f("c_red"), true, -1.0, true)
		ci.draw_circle(P.call(-17, -21), 2.8 * u, GameTheme.c("gold"), true, -1.0, true)
	if acc.has("phones"):
		ci.draw_arc(P.call(0, -6), 25 * u, PI * 1.04, PI * 1.96, 24, GameTheme.f("c_black"), 5 * u, true)
		for s in [-1.0, 1.0]:
			_blob(ci, _round_rect(P.call(23 * s - 5, -8), P.call(23 * s + 5, 8), 4 * u), GameTheme.f("c_red"), line, lw * 0.8)
	ci.draw_arc(c, r, 0, TAU, 48, ring, maxf(2.0, 3.0 * u), true)


static func _clothes(ci: CanvasItem, P: Callable, u: float, d: Dictionary, line: Color, lw: float) -> void:
	var acc: Array = d["acc"]
	if acc.has("coat"):  # халат: отвороты
		for s in [-1.0, 1.0]:
			_blob(ci, PackedVector2Array([P.call(7 * s, 23), P.call(17 * s, 26), P.call(3 * s, 45), P.call(0, 32)]), GameTheme.f("c_white").darkened(0.10), line, lw * 0.6)
	if acc.has("tie"):
		_blob(ci, PackedVector2Array([P.call(-8, 24), P.call(0, 31), P.call(8, 24), P.call(5, 34), P.call(-5, 34)]), GameTheme.f("c_white"), line, lw * 0.6)
		_blob(ci, PackedVector2Array([P.call(-3, 31), P.call(3, 31), P.call(4.5, 45), P.call(0, 49), P.call(-4.5, 45)]), GameTheme.f("c_red"), line, lw * 0.6)
	if acc.has("bowtie"):
		for s in [-1.0, 1.0]:
			_blob(ci, PackedVector2Array([P.call(0, 31), P.call(9 * s, 26), P.call(9 * s, 36)]), GameTheme.f("c_red"), line, lw * 0.6)
	if acc.has("apron"):
		_blob(ci, PackedVector2Array([P.call(-12, 33), P.call(12, 33), P.call(14, 46), P.call(0, 49), P.call(-14, 46)]), GameTheme.f("c_brown"), line, lw * 0.7)


static func _features(ci: CanvasItem, P: Callable, u: float, d: Dictionary, mood: String, blink: bool, line: Color, lw: float) -> void:
	var acc: Array = d["acc"]
	var fem: bool = d["f"]
	var old: bool = d["age"] == "o"
	var skin: Color = d["skin"]
	var hc: Color = d["hc"]
	# щёки
	var blush := 0.42 if mood == "happy" else (0.22 if fem else 0.12)
	for s in [-1.0, 1.0]:
		ci.draw_circle(P.call(12.5 * s, 5), 4.2 * u, GameTheme.f("blush", blush), true, -1.0, true)
	if old:  # морщинки у глаз и на лбу
		var wr := skin.darkened(0.25)
		for s in [-1.0, 1.0]:
			ci.draw_line(P.call(15 * s, 1), P.call(18 * s, 3), wr, lw * 0.55, true)
			ci.draw_line(P.call(15 * s, -1), P.call(18.5 * s, -1), wr, lw * 0.55, true)
	# борода — под ртом и носом
	if acc.has("beard"):
		var b := PackedVector2Array([P.call(-20, -1)])
		for k in 13:
			var a := PI - PI * k / 12.0
			b.append(P.call(cos(a) * 20.5, 4 + sin(a) * (25 if old else 20)))
		b.append(P.call(20, -1))
		b.append(P.call(14, 5))
		b.append(P.call(8, 6.5))
		b.append(P.call(-8, 6.5))
		b.append(P.call(-14, 5))
		_blob(ci, b, hc, line, lw * 0.8)
	if acc.has("stubble"):
		var st := PackedVector2Array()
		for k in 13:
			var a := PI - PI * k / 12.0
			st.append(P.call(cos(a) * 18.5, 4 + sin(a) * 14))
		st.append(P.call(9, 7))
		st.append(P.call(-9, 7))
		ci.draw_colored_polygon(st, Color(hc, 0.28))
	# глаза
	for s in [-1.0, 1.0]:
		var e: Vector2 = P.call(8.2 * s, -4)
		if blink:
			ci.draw_line(e + Vector2(-3.2, 0.5) * u, e + Vector2(3.2, 0.5) * u, line, lw * 0.9, true)
		elif mood == "happy":
			ci.draw_arc(e + Vector2(0, 1.8) * u, 3.6 * u, PI * 1.08, PI * 1.92, 10, line, lw * 1.15, true)
		else:
			ci.draw_circle(e, 4.3 * u, GameTheme.c("light"), true, -1.0, true)
			ci.draw_circle(e + Vector2(0, 0.4) * u, 2.9 * u, line, true, -1.0, true)
			ci.draw_circle(e + Vector2(1.0, -0.8) * u, 1.1 * u, GameTheme.c("light"), true, -1.0, true)
		if fem and not blink and mood != "happy":  # ресницы
			ci.draw_line(e + Vector2(3.6 * s, -2.2) * u, e + Vector2(6.0 * s, -4.0) * u, line, lw * 0.7, true)
	# брови: у встревоженных — домиком, у сердитых — к переносице
	var inner := -11.5
	var outer := -11.0
	match mood:
		"worried":
			inner = -14.0
			outer = -10.2
		"upset":
			inner = -9.4
			outer = -13.0
		"happy":
			inner = -13.4
			outer = -12.6
	var bc := hc.darkened(0.25) if d["hair"] != "hid" or hc.get_luminance() < 0.6 else hc.darkened(0.35)
	for s in [-1.0, 1.0]:
		ci.draw_line(P.call(4.2 * s, inner), P.call(12.6 * s, outer), bc, (lw * 1.0 if fem else lw * 1.5), true)
	# нос
	ci.draw_arc(P.call(0, 1.0), 2.9 * u, PI * 0.05, PI * 0.95, 8, skin.darkened(0.38), lw * 0.85, true)
	# рот
	var my := 11.0
	match mood:
		"happy":
			var m := PackedVector2Array()
			for k in 11:
				var a := PI * k / 10.0
				m.append(P.call(cos(a) * 7.6, my - 2.2 + sin(a) * 7.0))
			_blob(ci, m, GameTheme.f("mouth"), line, lw * 0.7)
			ci.draw_colored_polygon(PackedVector2Array([P.call(-6.2, my - 1.7), P.call(6.2, my - 1.7), P.call(5.0, my + 0.6), P.call(-5.0, my + 0.6)]), GameTheme.c("light"))
		"upset":
			ci.draw_arc(P.call(0, my + 6.5), 6.6 * u, PI * 1.18, PI * 1.82, 12, GameTheme.f("lips") if fem else line, lw * 1.2, true)
		"worried":
			ci.draw_arc(P.call(0, my + 6.0), 7.0 * u, PI * 1.28, PI * 1.72, 12, GameTheme.f("lips") if fem else line, lw * 1.15, true)
		_:
			ci.draw_arc(P.call(0, my - 5.5), 7.4 * u, PI * 0.25, PI * 0.75, 12, GameTheme.f("lips") if fem else line, lw * 1.15, true)
	if acc.has("mustache"):
		var ms := PackedVector2Array([P.call(0, 4.6)])
		for q in [[5, 4.4], [10, 6.4], [13.5, 9.6], [9, 9.8], [4, 8.6], [0, 7.6], [-4, 8.6], [-9, 9.8], [-13.5, 9.6], [-10, 6.4], [-5, 4.4]]:
			ms.append(P.call(q[0], q[1]))
		_blob(ci, ms, hc, line, lw * 0.6)
	if acc.has("glasses"):
		var gc := GameTheme.f("c_black")
		for s in [-1.0, 1.0]:
			ci.draw_circle(P.call(8.4 * s, -3.6), 6.6 * u, GameTheme.c("light", 0.16), true, -1.0, true)
			ci.draw_arc(P.call(8.4 * s, -3.6), 6.6 * u, 0, TAU, 20, gc, lw * 0.85, true)
			ci.draw_line(P.call(15 * s, -4.4), P.call(20 * s, -5.6), gc, lw * 0.8, true)
		ci.draw_arc(P.call(0, -3.2), 2.2 * u, PI * 1.1, PI * 1.9, 6, gc, lw * 0.85, true)


static func _front_hair(ci: CanvasItem, P: Callable, u: float, d: Dictionary, line: Color, lw: float) -> void:
	var hc: Color = d["hc"]
	match String(d["hair"]):
		"short":
			_blob(ci, _cap(P, 21.5, -9, -12), hc, line, lw)
		"buzz":
			_blob(ci, _cap(P, 20.8, -13, -16), hc.lerp(d["skin"], 0.25), line, lw * 0.8)
		"side":
			var p := _arc_top(P, 22.0, 24.5)
			for q in [[21.5, -5], [18, -13], [4, -14], [-6, -18], [-16, -12], [-21.5, -5]]:
				p.append(P.call(q[0], q[1]))
			_blob(ci, p, hc, line, lw)
		"curly":
			for k in 8:
				var a := PI * 1.02 + k * PI * 0.96 / 7.0
				_blob(ci, _ell(P.call(cos(a) * 19, -8 + sin(a) * 17), 7.6 * u, 7.2 * u), hc, line, lw)
			ci.draw_colored_polygon(_ell(P.call(0, -20), 16 * u, 8 * u), hc)
		"bald":
			for s in [-1.0, 1.0]:
				_blob(ci, _ell(P.call(20.5 * s, -8), 4.4 * u, 8 * u), hc, line, lw * 0.8)
			ci.draw_arc(P.call(-5, -15), 8 * u, PI * 1.1, PI * 1.5, 8, GameTheme.c("light", 0.5), lw, true)
		"long", "wavy", "bob", "fluffy":
			for s in [-1.0, 1.0]:
				_blob(ci, PackedVector2Array([P.call(-1 * s, -27.5), P.call(12 * s, -26.5), P.call(20.5 * s, -18), P.call(21.5 * s, -2), P.call(17.5 * s, -9), P.call(10 * s, -16)]), hc, line, lw * 0.8)
		"bun", "pony", "braid":
			var h := _arc_top(P, 21.5, 24.0)
			for q in [[21.0, -7], [15, -15], [0, -18], [-15, -15], [-21.0, -7]]:
				h.append(P.call(q[0], q[1]))
			_blob(ci, h, hc, line, lw)
		"hid":
			if not d["f"]:  # виски из-под убора
				for s in [-1.0, 1.0]:
					_blob(ci, PackedVector2Array([P.call(20.5 * s, -14), P.call(16.5 * s, -14), P.call(18 * s, -5), P.call(20.8 * s, -5)]), hc, line, lw * 0.6)
			elif d["hat"] != "scarf":
				for s in [-1.0, 1.0]:
					_blob(ci, PackedVector2Array([P.call(21 * s, -16), P.call(8 * s, -16), P.call(17 * s, -8), P.call(18.5 * s, 5), P.call(22.5 * s, 4)]), hc, line, lw * 0.7)


static func _hat(ci: CanvasItem, P: Callable, u: float, d: Dictionary, line: Color, lw: float) -> void:
	var h: Color = d["hatc"]
	var white := GameTheme.f("c_white")
	match String(d["hat"]):
		"scarf":  # платок: обод вокруг лица и узел под подбородком
			var rim := _arc_top(P, 24.5, 28)
			for q in [[23.5, 2], [19.5, -6], [12, -14.5], [0, -17], [-12, -14.5], [-19.5, -6], [-23.5, 2]]:
				rim.append(P.call(q[0], q[1]))
			_blob(ci, rim, h, line, lw)
			for s in [-1.0, 1.0]:
				_blob(ci, PackedVector2Array([P.call(0, 23), P.call(9 * s, 24), P.call(12 * s, 34), P.call(4 * s, 31)]), h.darkened(0.1), line, lw * 0.7)
			for q in [[-11, -22], [0, -25], [11, -22]]:
				ci.draw_circle(P.call(q[0], q[1]), 1.9 * u, GameTheme.c("light", 0.75), true, -1.0, true)
		"cap":
			_blob(ci, _dome(P, 23, -14, 15), h, line, lw)
			_blob(ci, PackedVector2Array([P.call(-25, -14), P.call(23, -16), P.call(20, -11), P.call(-24, -9.5)]), h.darkened(0.2), line, lw * 0.8)
		"bcap":
			_blob(ci, _dome(P, 22, -14, 17), h, line, lw)
			_blob(ci, PackedVector2Array([P.call(-21, -16), P.call(21, -16), P.call(25, -10.5), P.call(0, -13), P.call(-25, -10.5)]), h.darkened(0.22), line, lw * 0.8)
			if d["acc"].has("drop"):  # капля на кепке — знак мастера
				ci.draw_colored_polygon(PackedVector2Array([P.call(0, -28.5), P.call(3.4, -22.6), P.call(-3.4, -22.6)]), GameTheme.c("water_hi"))
				ci.draw_circle(P.call(0, -22), 3.5 * u, GameTheme.c("water_hi"), true, -1.0, true)
		"chef":
			for q in [[-13, -32, 10], [13, -32, 10], [0, -37, 12]]:
				_blob(ci, _ell(P.call(q[0], q[1]), q[2] * u, q[2] * u * 0.95), h, line, lw)
			ci.draw_colored_polygon(_ell(P.call(0, -31), 15 * u, 8 * u), h)
			_blob(ci, _round_rect(P.call(-20, -28), P.call(20, -15), 3 * u), h.darkened(0.05), line, lw)
		"captain":
			_blob(ci, PackedVector2Array([P.call(-20, -20), P.call(-28, -31), P.call(-14, -38), P.call(14, -38), P.call(28, -31), P.call(20, -20)]), h, line, lw)
			_blob(ci, PackedVector2Array([P.call(-21, -21), P.call(21, -21), P.call(21, -14.5), P.call(-21, -14.5)]), GameTheme.f("c_black"), line, lw * 0.8)
			_blob(ci, PackedVector2Array([P.call(-19, -15), P.call(19, -15), P.call(14, -10), P.call(-14, -10)]), GameTheme.f("c_black").lightened(0.1), line, lw * 0.8)
			ci.draw_circle(P.call(0, -26), 4.2 * u, GameTheme.c("gold"), true, -1.0, true)
			ci.draw_arc(P.call(0, -26), 4.2 * u, 0, TAU, 12, line, lw * 0.6, true)
		"helmet":
			_blob(ci, _dome(P, 23.5, -14, 20), h, line, lw)
			_blob(ci, PackedVector2Array([P.call(-4, -34), P.call(4, -34), P.call(4, -14), P.call(-4, -14)]), h.lightened(0.25), line, lw * 0.6)
			_blob(ci, _round_rect(P.call(-27, -16), P.call(27, -11), 2.4 * u), h.darkened(0.15), line, lw * 0.8)
		"santa":
			_blob(ci, PackedVector2Array([P.call(-21, -16), P.call(-14, -34), P.call(6, -43), P.call(27, -34), P.call(32, -18), P.call(25, -22), P.call(19, -28), P.call(21, -16)]), h, line, lw)
			_blob(ci, _round_rect(P.call(-24, -20), P.call(24, -11), 4.4 * u), white, line, lw)
			_blob(ci, _ell(P.call(32, -15), 6 * u, 6 * u), white, line, lw)
		"tiara":
			_blob(ci, PackedVector2Array([P.call(-21, -14), P.call(-22, -24), P.call(-11, -29), P.call(0, -40), P.call(11, -29), P.call(22, -24), P.call(21, -14), P.call(0, -18.5)]), h, line, lw)
			for q in [[-13, -22], [0, -27], [13, -22]]:
				ci.draw_circle(P.call(q[0], q[1]), 2.4 * u, white, true, -1.0, true)
		"straw":
			_blob(ci, _dome(P, 18, -18, 17), h, line, lw)
			_blob(ci, PackedVector2Array([P.call(-18.4, -22), P.call(18.4, -22), P.call(18.6, -17), P.call(-18.6, -17)]), GameTheme.f("c_red"), line, lw * 0.6)
			_blob(ci, _ell(P.call(0, -15), 34 * u, 5.2 * u), h.lightened(0.12), line, lw)
		"papakha":
			_blob(ci, _round_rect(P.call(-24, -41), P.call(24, -12), 8 * u), h, line, lw)
			for k in 9:
				ci.draw_arc(P.call(-16 + (k % 5) * 8, -33 + (k / 5) * 11), 3 * u, 0, PI, 6, h.lightened(0.18), lw * 0.7, true)
		"skullcap":
			_blob(ci, PackedVector2Array([P.call(-20, -15), P.call(-18.5, -30), P.call(-10, -34), P.call(10, -34), P.call(18.5, -30), P.call(20, -15), P.call(0, -18)]), h, line, lw)
			ci.draw_polyline(PackedVector2Array([P.call(-18.5, -20), P.call(0, -23), P.call(18.5, -20)]), GameTheme.c("gold"), lw, true)
		"beanie":
			_blob(ci, _dome(P, 22.5, -15, 21), h, line, lw)
			_blob(ci, _round_rect(P.call(-24, -20), P.call(24, -11), 4 * u), h.lightened(0.18), line, lw)
			_blob(ci, _ell(P.call(0, -37), 5.4 * u, 5.4 * u), white, line, lw * 0.8)
		"band":
			_blob(ci, PackedVector2Array([P.call(-21, -17), P.call(0, -20.5), P.call(21, -17), P.call(21, -11.5), P.call(0, -14.5), P.call(-21, -11.5)]), h, line, lw * 0.8)
		"nurse":
			_blob(ci, PackedVector2Array([P.call(-18, -18), P.call(-15, -33), P.call(15, -33), P.call(18, -18), P.call(0, -21)]), h, line, lw)
			ci.draw_line(P.call(-4.5, -27), P.call(4.5, -27), GameTheme.f("c_red"), 3 * u)
			ci.draw_line(P.call(0, -31.5), P.call(0, -22.5), GameTheme.f("c_red"), 3 * u)


## ---------- формы ----------

static func _blob(ci: CanvasItem, pts: PackedVector2Array, col: Color, line: Color, lw: float) -> void:
	ci.draw_colored_polygon(pts, col)
	var o := pts.duplicate()
	o.append(pts[0])
	o.append(pts[1])  # перекрыть стык, чтобы у начала контура не было зазубрины
	ci.draw_polyline(o, line, lw, true)


static func _ell(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 28:
		var a := TAU * k / 28.0
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


## Голова: сверху круглая, к подбородку сужается (у женщин сильнее).
static func _head(c: Vector2, rx: float, ry: float, fem: bool) -> PackedVector2Array:
	var p := PackedVector2Array()
	var pinch := 0.20 if fem else 0.10
	for k in 36:
		var a := TAU * k / 36.0
		var y := sin(a)
		p.append(c + Vector2(cos(a) * rx * (1.0 - pinch * maxf(0.0, y)), y * ry))
	return p


static func _round_rect(a: Vector2, b: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	r = minf(r, minf(b.x - a.x, b.y - a.y) / 2.0)
	for q in [[b.x - r, b.y - r, 0.0], [a.x + r, b.y - r, 0.5], [a.x + r, a.y + r, 1.0], [b.x - r, a.y + r, 1.5]]:
		for k in 6:
			var ang: float = PI * float(q[2]) + PI * 0.5 * k / 5.0
			p.append(Vector2(float(q[0]), float(q[1])) + Vector2.from_angle(ang) * r)
	return p


## Верхняя дуга головы слева направо.
static func _arc_top(P: Callable, rx: float, ry: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 15:
		var a := PI + PI * k / 14.0
		p.append(P.call(cos(a) * rx, -5 + sin(a) * ry))
	return p


## Шапка волос: дуга сверху и ровная чёлка.
static func _cap(P: Callable, rx: float, side_y: float, mid_y: float) -> PackedVector2Array:
	var p := _arc_top(P, rx, 24.5)
	p.append(P.call(rx - 1.5, side_y))
	p.append(P.call(rx * 0.6, mid_y))
	p.append(P.call(0, mid_y - 1.5))
	p.append(P.call(-rx * 0.6, mid_y))
	p.append(P.call(-rx + 1.5, side_y))
	return p


## Купол убора: полуширина, нижний край, высота.
static func _dome(P: Callable, rx: float, y: float, h: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		p.append(P.call(cos(a) * rx, y + sin(a) * h))
	return p
