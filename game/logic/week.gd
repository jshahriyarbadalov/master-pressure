## Очки недели (T-100, 1.1.0) для таблицы живых игроков в Google Play Games.
## Очки дают только за новое: +10 за каждую новую звезду заказа (у босса +20) и до 30 за заказ дня.
## Свои вызовы очков не дают — их можно создавать без конца.
## Неделя сменяется вместе с таблицей Google: в ночь на воскресенье по UTC−7.
extends RefCounted

const STAR := 10
const LEN := 604800
const SHIFT := 284400  ## воскресенье 4 января 1970, 00:00 UTC−7


static func id_at(unix: int) -> int:
	return floori(float(unix - SHIFT) / LEN)


static func now_id() -> int:
	return id_at(int(Time.get_unix_time_from_system()))


## Очки текущей недели; прошлая неделя — уже ноль.
static func points(w: Dictionary, id: int) -> int:
	return int(w.get("pts", 0)) if int(w.get("id", -1)) == id else 0


static func add(w: Dictionary, id: int, pts: int) -> Dictionary:
	return {"id": id, "pts": points(w, id) + maxi(0, pts)}


static func for_order(before: int, after: int, boss: bool) -> int:
	return maxi(0, after - before) * STAR * (2 if boss else 1)


static func for_daily(stars: int) -> int:
	return stars * STAR


## Два телефона: та же неделя — больше очков, разные — более новая.
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	if int(a.get("id", -1)) == int(b.get("id", -1)):
		return a if int(a.get("pts", 0)) >= int(b.get("pts", 0)) else b
	return a if int(a.get("id", -1)) > int(b.get("id", -1)) else b
