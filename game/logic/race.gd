## Гонка на время и рейтинг (T-104, 1.1.0). Один заказ, кто быстрее: бот или время друга из кода.
## Сервера нет. Боты — это боты, так и подписаны: их время считается из рейтинга и числа поворотов.
## Рейтинг — как в шахматах (Эло): обошёл сильного — прибавка больше.
extends RefCounted

const Challenge = preload("res://game/logic/challenge.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")

const START := 1000
const FLOOR := 600
const K := 32.0
## [лицо, рейтинг]; имена — тексты race_bots, по порядку.
const BOTS := [["bot1", 800], ["bot2", 950], ["bot3", 1100], ["bot4", 1250], ["bot5", 1400], ["bot6", 1600], ["rauf", 1800], ["master", 2100]]
## С какого рейтинга разряд; названия — тексты race_ranks.
const RANKS := [0, 950, 1100, 1300, 1600, 1900]
const PAY := 20         ## монет за победу: немного, иначе гонки стали бы выгоднее заказов
const LEGS := [0, 0, 1, 1, 2]  ## пять заказов подряд (T-106): размеры полей, к концу больше
const PAY_FIVE := 40
## Подарок за победу в пяти заказах: первый раз — кубок на полку, дальше по кругу.
const GIFTS := ["part", "torch", "part", "pump"]
const GIFT_PARTS := 2
const RANK_PARTS := 2   ## деталей за каждый новый разряд
const FRIEND_DAY := 5   ## столько гонок с друзьями в день меняют рейтинг


static func empty() -> Dictionary:
	return {"r": START, "n": 0, "w": 0, "best": START, "codes": [], "day": "", "dn": 0, "five": 0}


## Из сохранения: чего нет — по умолчанию, числа — целые.
static func load_from(d: Variant) -> Dictionary:
	var out := empty()
	if d is Dictionary:
		for k in ["r", "n", "w", "best", "dn", "five"]:
			out[k] = int(d.get(k, out[k]))
		out["day"] = String(d.get("day", ""))
		out["codes"] = Array(d.get("codes", [])).map(func(v): return String(v))
	return out


## Соперник рядом по силе: один из двух ближайших.
static func bot_for(rating: int, salt: int) -> int:
	var ids := range(BOTS.size())
	ids.sort_custom(func(a, b):
		var da: int = absi(int(BOTS[a][1]) - rating)
		var db: int = absi(int(BOTS[b][1]) - rating)
		return da < db if da != db else a < b)
	return ids[posmod(salt, 2)]


## Размер поля растёт с рейтингом (номера Challenge.PRESETS).
static func preset_for(rating: int) -> int:
	return 0 if rating < 1100 else (1 if rating < 1500 else 2)


## Время бота в секундах: подумать и покрутить. Сильный крутит быстрее; разброс ±12 % — от заказа.
static func bot_time(bot: int, min_moves: int, salt: int) -> float:
	var per := 9.0 * pow(0.5, (float(BOTS[bot][1]) - 800.0) / 450.0)
	var noise := 0.88 + 0.24 * float(posmod(salt * 7919, 101)) / 100.0
	return snappedf((6.0 + per * maxi(min_moves, 3)) * noise, 0.1)


## Сколько прибавить или отнять.
static func delta(mine: int, other: int, won: bool) -> int:
	var expect := 1.0 / (1.0 + pow(10.0, (other - mine) / 400.0))
	var d := roundi(K * ((1.0 if won else 0.0) - expect))
	d = maxi(d, 4) if won else mini(d, -4)
	return maxi(d, FLOOR - mine)


static func rank(rating: int) -> int:
	var k := 0
	for i in RANKS.size():
		if rating >= int(RANKS[i]):
			k = i
	return k


## Доля пути до следующего разряда.
static func rank_part(rating: int) -> float:
	var k := rank(rating)
	if k + 1 >= RANKS.size():
		return 1.0
	var from := maxi(int(RANKS[k]), FLOOR)
	return clampf(float(rating - from) / (int(RANKS[k + 1]) - from), 0.0, 1.0)


## Итог гонки в рейтинг. Возвращает {"race", "delta", "ranks"} — ranks: сколько новых разрядов.
static func finish(race: Dictionary, other: int, won: bool) -> Dictionary:
	var out := race.duplicate(true)
	var d := delta(int(race["r"]), other, won)
	out["r"] = int(race["r"]) + d
	out["n"] = int(race["n"]) + 1
	out["w"] = int(race["w"]) + (1 if won else 0)
	out["best"] = maxi(int(race["best"]), int(out["r"]))
	return {"race": out, "delta": d, "ranks": rank(int(out["best"])) - rank(int(race["best"]))}


## Гонка с другом меняет рейтинг один раз за код и не больше FRIEND_DAY в день.
static func friend_counts(race: Dictionary, code: String, today: String) -> bool:
	return not Array(race["codes"]).has(code) and (String(race["day"]) != today or int(race["dn"]) < FRIEND_DAY)


static func note_friend(race: Dictionary, code: String, today: String) -> Dictionary:
	var out := race.duplicate(true)
	out["codes"].append(code)
	out["codes"] = out["codes"].slice(-60)
	out["dn"] = int(race["dn"]) + 1 if String(race["day"]) == today else 1
	out["day"] = today
	return out


## Два телефона: рейтинг того, где сыграно больше; лучший — больший из двух.
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var x := load_from(a)
	var y := load_from(b)
	var out: Dictionary = (x if int(x["n"]) >= int(y["n"]) else y).duplicate(true)
	out["best"] = maxi(int(x["best"]), int(y["best"]))
	out["five"] = maxi(int(x["five"]), int(y["five"]))
	for c in x["codes"] + y["codes"]:
		if not out["codes"].has(c):
			out["codes"].append(c)
	return out


## Готовые поля: телефон строил бы одно поле несколько секунд, а пять — ещё дольше.
## Набор выпущенной версии не менять: по нему у друга открывается тот же заказ.
const PACK := "res://levels/race.json"
static var _pack := {}
static var _by_preset := []


static func pack() -> Dictionary:
	if _pack.is_empty():
		_pack = JsonIo.ints(JsonIo.read(PACK)["levels"])
		_by_preset = []
		for p in Challenge.PRESETS.size():
			var l := _pack.keys().filter(func(c): return int(Challenge.decode(c)["preset"]) == p)
			l.sort()
			_by_preset.append(l)
	return _pack


## Код готового поля нужного размера; одинаковый seed — одинаковый код.
static func pick(preset: int, seed: int) -> String:
	pack()
	var l: Array = _by_preset[preset]
	return l[posmod(seed, l.size())]


## Поле по коду: готовое, а если код чужой — построить.
static func level(code: String) -> Dictionary:
	return pack()[code].duplicate(true) if pack().has(code) else Challenge.generate(code)


## Коды пяти заказов из одного кода: у друга будут те же, повторов внутри гонки нет.
static func leg_codes(code: String) -> Array:
	var v := int(Challenge.decode(code)["seed"])
	var out := []
	for p in LEGS:
		v = (v * 1103515245 + 12345) & 0x7fffffff
		var s := v >> 8
		while out.has(pick(p, s)):
			s += 1
		out.append(pick(p, s))
	return out


static func legs(code: String) -> Array:
	return leg_codes(code).map(func(c): return level(c))


## Когда соперник заканчивает каждый из заказов (секунды от старта).
## total > 0 — это друг: известно только общее время, делим его по числу поворотов.
static func splits(levels: Array, bot: int, salt: int, total := 0.0) -> Array:
	var least: Array = levels.map(func(d): return maxi(int(d["order"].get("min_moves", 8)), 3))
	var sum: int = least.reduce(func(a, b): return a + b, 0)
	var out := []
	var t := 0.0
	for k in levels.size():
		t += total * least[k] / sum if total > 0.0 else bot_time(bot, least[k], salt + k * 13)
		out.append(snappedf(t, 0.1))
	return out


## Где соперник в момент t: 0 — старт, 1 — финиш.
static func place(cuts: Array, t: float) -> float:
	var from := 0.0
	for k in cuts.size():
		if t < float(cuts[k]):
			return (k + (t - from) / maxf(float(cuts[k]) - from, 0.1)) / cuts.size()
		from = float(cuts[k])
	return 1.0


## 75.34 → «1:15» или «1:15.3».
static func clock(t: float, tenths := false) -> String:
	var d := int(floorf(maxf(t, 0.0) * 10.0 + 0.0001))
	var s := "%d:%02d" % [d / 600, (d / 10) % 60]
	return s + ".%d" % (d % 10) if tenths else s
