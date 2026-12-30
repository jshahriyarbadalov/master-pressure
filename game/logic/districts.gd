## Борьба за районы (T-99, 1.1.0): вначале все районы держит Рауф. Глава — это район.
## Каждый выполненный заказ возвращает району воду, а район становится твоим,
## когда ты обошёл Рауфа в NEED заказах из десяти. Проигранный заказ можно переиграть.
extends RefCounted

const NEED := 6


static func _count(done: Dictionary, ch: int, least: int) -> int:
	var n := 0
	for i in range(ch * 10, ch * 10 + 10):
		if int(done.get(i, 0)) >= least:
			n += 1
	return n


## Сколько домов района с водой (выполнено заказов).
static func water(done: Dictionary, ch: int) -> int:
	return _count(done, ch, 1)


## В скольких заказах обошёл Рауфа.
static func beaten(done: Dictionary, ch: int) -> int:
	return _count(done, ch, 2)


static func mine(done: Dictionary, ch: int) -> bool:
	return beaten(done, ch) >= NEED


## Твои районы среди глав [from, to).
static func owned(done: Dictionary, from: int, to: int) -> Array:
	return range(from, to).filter(func(ch): return mine(done, ch))
