## Тексты заказа (клиенты, условия, бонус) из data/texts/clients_<lang>.json.
## Выбор детерминирован по client_id: один и тот же заказ — один и тот же клиент
## и одни и те же фразы на любом устройстве.
extends RefCounted

const JsonIo = preload("res://addons/master_core/level/json_io.gd")

## Языки игры в порядке переключения в настройках.
const LANGS := ["ru", "az", "tr", "en"]  ## tr — 1.0.12 (T-73)

## Золотая монета — валюта игры (1.0.7). Знак U+E000 из assets/fonts/coin.ttf
## (fallback основного шрифта, tools/make_coin_font.py), в текстах — «{coin}».
## Пробел перед монетой неразрывный: число и монета не расходятся по строкам.
const COIN := "\uE000"
const COIN_TOKEN := "{coin}"

var data := {}
var lang := "ru"


## T-92: на кранах манометры, а не числа — тексты берём без чисел (ключ с хвостом «_dial»).
var dial := true


func _t(d: Dictionary, key: String) -> Variant:
	return d[key + "_dial"] if dial and d.has(key + "_dial") else d[key]


func _init(l: String = "ru") -> void:
	lang = l if LANGS.has(l) else "en"
	data = JsonIo.read("res://data/texts/clients_%s.json" % lang)


## Язык по умолчанию — язык телефона, если игра его знает, иначе английский.
static func detect(locale: String) -> String:
	var code := locale.substr(0, 2).to_lower()
	return code if LANGS.has(code) else "en"


static func next_lang(l: String) -> String:
	return LANGS[(LANGS.find(l) + 1) % LANGS.size()]


## Клиенты первых заказов в выбранном городе (T-96): те же люди, что потом в главе города,
## но со своими простыми бедами.
const START_IDS := {"istanbul": "i%02d", "moscow": "m%02d", "london": "l%02d", "newyork": "n%02d"}


func _start_client(st: Dictionary) -> Dictionary:
	var k := int(st["k"])
	if k >= 9:
		return data["start_boss"]
	var id: String = START_IDS[st["city"]] % (k + 1)
	for c in data["clients_more"]:
		if c["id"] == id:
			var out: Dictionary = c.duplicate()
			out.merge(data["starts"][st["city"]][k], true)
			return out
	return data["clients"][k]


func client(order: Dictionary) -> Dictionary:
	if order.has("start"):
		return _start_client(order["start"])
	if order.has("boss"):  # босс главы (T-46)
		return data["bosses"][int(order["boss"])]
	if order.has("winter"):  # новогодний заказ (T-52)
		return data["winter"][int(order["winter"])]
	if order.has("more"):  # клиенты новых глав (T-68): свой список, старые 30 не сдвигаются
		return data["clients_more"][int(order["more"])]
	if order.has("secret"):  # пасхалка: секретный клиент вне списка 30
		return data["secret"][String(order["secret"])]
	var cl: Array = data["clients"]
	return cl[int(order.get("client_id", 0)) % cl.size()]


func _variant(list: Array, order: Dictionary, salt: int) -> String:
	return list[(int(order.get("client_id", 0)) / 7 + salt) % list.size()]


## Фраза жёсткого условия или "" если его нет.
func hard_text(order: Dictionary) -> String:
	if not order.has("hard"):
		return ""
	var h: Dictionary = order["hard"]
	var t := _variant(_t(data["hard"], h["type"]), order, 0)
	return t.format({"n": h.get("n", "")})


func bonus_text(order: Dictionary) -> String:
	if not order.has("bonus"):
		return ""
	return _variant(data["bonus"], order, 1).format({"n": order["bonus"]["n"]})


## Условие клиента коротко — строка задачи на карточке: «Труб не больше 6».
func cond_text(order: Dictionary) -> String:
	if not order.has("hard"):
		return ""
	var h: Dictionary = order["hard"]
	return String(_t(data["ui"]["cond"], h["type"])).format({"n": int(h.get("n", 0))})


## Короткий счётчик условия для плашки: «труб 7/6».
func measure_text(m: Dictionary) -> String:
	if m.is_empty():
		return ""
	if dial and m["type"] == "tap_min" and m.get("ok", false):
		return String(data["ui"]["measure"]["tap_min_ok"])
	return String(_t(data["ui"]["measure"], m["type"])).format({"v": m["value"], "n": m["n"]})


## Реплика при победе без выполненного условия — с конкретными числами.
func fail_text(m: Dictionary) -> String:
	var fw: Dictionary = data["ui"]["fail_what"]
	var key := String(m["type"])
	if fw.has(key + "_one") and is_one(int(m["value"])):
		key += "_one"  # «течёт в 1 месте», а не «в 1 местах»
	var what := String(_t(fw, key)).format({"v": m["value"], "n": m["n"]})
	return String(data["ui"]["hard_failed_detail"]).format({"what": what})


## Единственное число для текущего языка: ru — 1, 21, 31… (но не 11); en — 1; az — без форм.
func is_one(v: int) -> bool:
	match lang:
		"ru":
			return v % 10 == 1 and v % 100 != 11
		"en":
			return v == 1
	return false


## Совет мастера (T-61): ui.advice[key] с подстановками.
func advice(a: Dictionary) -> String:
	return coins(String(_t(data["ui"]["advice"], a["key"])).format(a["args"]))


func ui(key: String, args: Dictionary = {}) -> String:
	return coins(String(_t(data["ui"], key)).format(args))


## «{coin}» → знак монеты, «20 {coin}» не переносится на две строки.
static func coins(s: String) -> String:
	return s.replace(" " + COIN_TOKEN, "\u00a0" + COIN).replace(COIN_TOKEN, COIN)


## Число с монетой для надписей, нарисованных кодом: «20 🪙».
static func money(n: int, sign := "") -> String:
	return "%s%d\u00a0%s" % [sign, n, COIN]


func ui_list(key: String) -> Array:
	return _t(data["ui"], key)
