## Вызов другу (T-40): короткий код → один и тот же уровень на любом телефоне.
## Сервер не нужен: код — это seed и размер, уровень строит генератор.
## Формат: PP-XXXXXXX — 6 знаков данных (Crockford base32: без I, L, O, U) + 1 контрольный.
extends RefCounted

const Gen = preload("res://game/logic/pressure_generator.gd")
const Difficulty = preload("res://game/logic/difficulty.gd")
const Order = preload("res://game/logic/order.gd")

const ALPHA := "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
## Размеры вызова: [w, h, кранов] — средние, чтобы телефон строил уровень за секунды.
const PRESETS := [[5, 5, 2], [6, 6, 2], [6, 7, 3]]
const SEED_BITS := 27


static func encode(preset: int, seed: int) -> String:
	var v := ((seed & ((1 << SEED_BITS) - 1)) << 2) | (preset & 3)
	var s := ""
	for k in 6:
		s = ALPHA[v & 31] + s
		v >>= 5
	return "PP-" + s + ALPHA[_check(s)]


## Код → {"preset", "seed"} или {} (опечатка, лишние знаки, неверная контрольная).
static func decode(code: String) -> Dictionary:
	var s := code.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if s.begins_with("PP"):
		s = s.substr(2)
	s = s.replace("O", "0").replace("I", "1").replace("L", "1")
	if s.length() != 7:
		return {}
	var data := s.substr(0, 6)
	var v := 0
	for ch in data:
		var d := ALPHA.find(ch)
		if d < 0:
			return {}
		v = (v << 5) | d
	if ALPHA.find(s[6]) != _check(data):
		return {}
	var preset := v & 3
	if preset >= PRESETS.size():
		return {}
	return {"preset": preset, "seed": v >> 2}


static func _check(data: String) -> int:
	var sum := 7
	for k in data.length():
		sum = (sum * 31 + ALPHA.find(data[k]) + k) % 32
	return sum


## Новый вызов: случайный seed из часов и счётчика, размер по кругу.
static func new_code(salt: int) -> String:
	var seed := int(Time.get_unix_time_from_system() * 1000.0) ^ (salt * 2654435761)
	return encode(abs(salt) % PRESETS.size(), abs(seed))


## Уровень по коду (детерминированно — у друга будет тот же).
static func generate(code: String) -> Dictionary:
	var c := decode(code)
	if c.is_empty():
		return {}
	var p: Array = PRESETS[int(c["preset"])]
	for attempt in 20:
		var lv = Gen.new({"w": p[0], "h": p[1], "taps": p[2], "order": true}).generate(int(c["seed"]) * 17 + attempt)
		if lv == null:
			continue
		Difficulty.annotate(lv)
		lv.order["pay"] = Order.pay_for(lv)
		var d: Dictionary = lv.to_dict()
		d["winners"] = Order.encode_rots(Order.analyze(lv))
		d["meta"]["challenge"] = encode(int(c["preset"]), int(c["seed"]))
		return d
	return {}
