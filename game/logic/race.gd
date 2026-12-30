## Гонка на время и рейтинг (T-104, 1.1.0). Один заказ, кто быстрее: бот или время друга из кода.
## Сервера нет. Боты — это боты, так и подписаны: их время считается из рейтинга и числа поворотов.
## Рейтинг — как в шахматах (Эло): обошёл сильного — прибавка больше.
extends RefCounted

const START := 1000
const FLOOR := 600
const K := 32.0
## [лицо, рейтинг]; имена — тексты race_bots, по порядку.
const BOTS := [["bot1", 800], ["bot2", 950], ["bot3", 1100], ["bot4", 1250], ["bot5", 1400], ["bot6", 1600], ["rauf", 1800], ["master", 2100]]
## С какого рейтинга разряд; названия — тексты race_ranks.
const RANKS := [0, 950, 1100, 1300, 1600, 1900]
const PAY := 20         ## монет за победу: немного, иначе гонки стали бы выгоднее заказов
const RANK_PARTS := 2   ## деталей за каждый новый разряд
const FRIEND_DAY := 5   ## столько гонок с друзьями в день меняют рейтинг


static func empty() -> Dictionary:
	return {"r": START, "n": 0, "w": 0, "best": START, "codes": [], "day": "", "dn": 0}


## Из сохранения: чего нет — по умолчанию, числа — целые.
static func load_from(d: Variant) -> Dictionary:
	var out := empty()
	if d is Dictionary:
		for k in ["r", "n", "w", "best", "dn"]:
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
	for c in x["codes"] + y["codes"]:
		if not out["codes"].has(c):
			out["codes"].append(c)
	return out


## 75.34 → «1:15» или «1:15.3».
static func clock(t: float, tenths := false) -> String:
	var d := int(floorf(maxf(t, 0.0) * 10.0 + 0.0001))
	var s := "%d:%02d" % [d / 600, (d / 10) % 60]
	return s + ".%d" % (d % 10) if tenths else s
