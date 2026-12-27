## Цена хода мастера (решение владельца 27.12, T-90): каждая следующая подсказка в заказе
## вдвое дороже, до максимума. Начальная цена — своя у каждого города тура, максимум — 5 начальных.
## Баку: 20 → 40 → 80 → 100 → 100…
extends RefCounted

const BASE := {"baku": 20, "istanbul": 30, "moscow": 40}
const BASE_LATER := 50  ## Дубай и дальше
const MAX_TIMES := 5


static func base(city: String) -> int:
	return int(BASE.get(city, BASE_LATER))


## paid — сколько ходов мастера в этом заказе уже куплено за монеты.
static func price(city: String, paid: int) -> int:
	var b := base(city)
	return mini(b << clampi(paid, 0, 8), b * MAX_TIMES)
