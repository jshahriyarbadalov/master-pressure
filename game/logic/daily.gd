## Заказ дня (T-23): один и тот же уровень у всех игроков в один день.
## Уровень задаётся датой: seed = ГГГГММДД, размер — по дню недели
## (понедельник лёгкий, суббота сложная). Готовые уровни лежат в
## levels/daily.json; дата за его пределами — генерируется на месте (тот же результат).
extends RefCounted

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Gen = preload("res://game/logic/pressure_generator.gd")
const Difficulty = preload("res://game/logic/difficulty.gd")
const Order = preload("res://game/logic/order.gd")

const START := "2026-12-01"  ## заказ дня №1
const PACK := "res://levels/daily.json"
const STORE_URL := "https://play.google.com/store/apps/details?id=com.davleniye.app"

## День недели (0 — воскресенье) → [w, h, кранов]
const SCHEDULE := {
	1: [5, 5, 2], 2: [5, 5, 2], 3: [6, 6, 2], 4: [6, 6, 2],
	5: [6, 7, 3], 6: [7, 8, 3], 0: [6, 6, 2],
}


static func key_from_unix(t: int) -> String:
	var d := Time.get_date_dict_from_unix_time(t)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


## Сегодняшняя дата по часам телефона (местное время).
static func today_key() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


static func unix(key: String) -> int:
	return Time.get_unix_time_from_datetime_string(key + "T12:00:00")


static func shift(key: String, days: int) -> String:
	return key_from_unix(unix(key) + days * 86400)


## Номер заказа дня: 1 — START.
static func number(key: String) -> int:
	return int(round(float(unix(key) - unix(START)) / 86400.0)) + 1


static func weekday(key: String) -> int:
	return int(Time.get_datetime_dict_from_unix_time(unix(key))["weekday"])


static func seed_for(key: String) -> int:
	return int(key.replace("-", ""))


## Сгенерировать уровень дня (детерминированно по дате).
static func generate(key: String) -> Dictionary:
	var sc: Array = SCHEDULE[weekday(key)]
	var s := seed_for(key)
	for attempt in 20:
		var lv = Gen.new({"w": sc[0], "h": sc[1], "taps": sc[2], "order": true}).generate(s * 31 + attempt)
		if lv == null:
			continue
		Difficulty.annotate(lv)
		lv.order["pay"] = Order.pay_for(lv)
		var d: Dictionary = lv.to_dict()
		d["winners"] = Order.encode_rots(Order.analyze(lv))
		d["meta"]["daily"] = key
		return d
	return {}


## Уровень дня: из готового пака, иначе генерация.
static func level_for(key: String, pack: Dictionary = {}) -> Dictionary:
	if pack.is_empty() and FileAccess.file_exists(PACK):
		pack = JsonIo.read(PACK)
	var levels: Dictionary = pack.get("levels", {})
	if levels.has(key):
		return JsonIo.ints(levels[key])
	return generate(key)


## Серия: сколько дней подряд выполнен заказ дня, считая сегодня
## (или вчера, если сегодня ещё не сыгран).
static func streak(results: Dictionary, today: String) -> int:
	var k := today if results.has(today) else shift(today, -1)
	var n := 0
	while results.has(k):
		n += 1
		k = shift(k, -1)
	return n


## Текст «Поделиться» без ответа: номер, повороты, премия, подсказка, серия.
static func share_text(texts, key: String, rec: Dictionary, streak_days: int) -> String:
	var lines := [texts.ui("share_title", {"n": number(key)})]
	lines.append(texts.ui("share_moves", {"m": int(rec.get("moves", 0)), "min": int(rec.get("min", 0))}))
	if rec.get("hint", false):
		lines.append(texts.ui("share_hint"))
	elif rec.get("bonus", false):
		lines.append(texts.ui("share_bonus"))
	if streak_days >= 2:
		lines.append(texts.ui("share_streak", {"n": streak_days}))
	lines.append(STORE_URL)
	return "\n".join(lines)
