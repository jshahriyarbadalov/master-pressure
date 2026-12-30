## Мировой тур (1.0.13, T-48): города — отрезки одного пака кампании.
## Баку — заказы 1–100 (главы 1–10), Стамбул — 101–110 (глава 11, насос),
## Москва — 111–120 (глава 12, замёрзший насос), Лондон — 121–130 (глава 13, заглушка),
## Нью-Йорк — 131–140 (глава 14, насосы и заглушки вместе).
## В новый город переезжают за золотые монеты (решение владельца 18.12):
## билет продаётся, когда в Баку выполнено need заказов.
## Внутри города заказы открываются по очереди, как раньше; города друг друга не держат:
## купивший билет может играть Стамбул, не дойдя до конца Баку.
extends RefCounted

const CITIES := [
	{"id": "baku", "first": 0, "end": 100},
	{"id": "istanbul", "first": 100, "end": 110, "price": 1000, "need": 30},
	{"id": "moscow", "first": 110, "end": 120, "price": 1500, "need": 50},
	{"id": "london", "first": 120, "end": 130, "price": 1500, "need": 50},
	{"id": "newyork", "first": 130, "end": 140, "price": 1500, "need": 50},
]


## T-96: где начинает новый игрок. Первые START заказов Баку те же самые, но клиенты,
## картинка и название — выбранного города; дальше мировой тур идёт как обычно.
const START := 10
## Город, который стоит первым на экране выбора, — по языку телефона.
const LANG_CITY := {"az": "baku", "tr": "istanbul", "ru": "moscow", "en": "london"}


static func start_order(lang: String) -> Array:
	var ids := CITIES.filter(func(c): return not c.get("soon", false)).map(func(c): return String(c["id"]))
	var first := String(LANG_CITY.get(lang, "baku"))
	ids.erase(first)
	return [first] + ids


static func known(id: String) -> bool:
	return CITIES.any(func(c): return c["id"] == id and not c.get("soon", false))


static func get_city(id: String) -> Dictionary:
	for c in CITIES:
		if c["id"] == id:
			return c
	return CITIES[0]


## Города, у которых есть заказы в паке (n — число заказов в паке).
static func playable(n: int) -> Array:
	return CITIES.filter(func(c): return not c.get("soon", false) and int(c["first"]) < n)


## Город заказа i.
static func city_of(i: int) -> String:
	for c in CITIES:
		if not c.get("soon", false) and i >= int(c["first"]) and i < int(c["end"]):
			return String(c["id"])
	return "baku"


## Заказы города в паке: [first, end).
static func span(id: String, n: int) -> Vector2i:
	var c := get_city(id)  # у города «скоро» заказов ещё нет — пустой отрезок в конце пака
	return Vector2i(mini(int(c.get("first", n)), n), mini(int(c.get("end", n)), n))


## Главы города: [первая, после последней).
static func chapters(id: String, n: int) -> Vector2i:
	var s := span(id, n)
	return Vector2i(s.x / 10, ceili(s.y / 10.0))


static func price(id: String) -> int:
	return int(get_city(id).get("price", 0))


static func need(id: String) -> int:
	return int(get_city(id).get("need", 0))
