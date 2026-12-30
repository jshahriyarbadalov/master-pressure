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


## Код с результатом друга: PP-7K3F2QX-12M — 12 поворотов и свой контрольный знак.
static func with_result(code: String, moves: int) -> String:
	return "%s-%d%s" % [code, moves, _sign(code, moves)]


## Код гонки (T-104): PP-7K3F2QX-T453K — 45,3 секунды и контрольный знак.
static func with_time(code: String, sec: float) -> String:
	var t := clampi(roundi(sec * 10.0), 1, 9999)
	return "%s-T%d%s" % [code, t, _sign(code, t + 1000)]


## Пять заказов подряд (T-106): PP-7K3F2QX-M2154K — 215,4 секунды на все.
static func with_total(code: String, sec: float) -> String:
	var t := clampi(roundi(sec * 10.0), 1, 99999)
	return "%s-M%d%s" % [code, t, _sign(code, t + 2000)]


static func _sign(code: String, moves: int) -> String:
	return ALPHA[(ALPHA.find(code[-1]) * 7 + moves * 13 + 5) % 32]


## Код из любого текста: можно вставить всё сообщение друга целиком.
## {"code", "moves"} — moves = 0, если результата нет или он испорчен; {} — кода нет.
## У кода гонки вместо поворотов время: {"code", "moves": 0, "time"}, у пяти заказов — "total".
static func parse(text: String) -> Dictionary:
	var up := text.strip_edges().to_upper()
	var re := RegEx.create_from_string("PP-([0-9A-Z]{7})(?:-([0-9]{1,3})([0-9A-Z]))?(?![0-9A-Z])")
	var m := re.search(up)
	var c := decode("PP-" + m.get_string(1)) if m != null else decode(text)
	if c.is_empty():
		return {}
	var code := encode(int(c["preset"]), int(c["seed"]))
	var moves := 0
	if m != null and m.get_string(2) != "" and _sign(code, int(m.get_string(2))) == m.get_string(3):
		moves = int(m.get_string(2))
	var rt := RegEx.create_from_string("PP-[0-9A-Z]{7}-T([0-9]{1,4})([0-9A-Z])(?![0-9A-Z])").search(up)
	if rt != null and _sign(code, int(rt.get_string(1)) + 1000) == rt.get_string(2):
		return {"code": code, "moves": 0, "time": int(rt.get_string(1)) / 10.0}
	var rm := RegEx.create_from_string("PP-[0-9A-Z]{7}-M([0-9]{1,5})([0-9A-Z])(?![0-9A-Z])").search(up)
	if rm != null and _sign(code, int(rm.get_string(1)) + 2000) == rm.get_string(2):
		return {"code": code, "moves": 0, "total": int(rm.get_string(1)) / 10.0}
	return {"code": code, "moves": moves}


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
