## Новогодние заказы (T-52) заранее, headless:
##   godot --headless -s tools/make_winter.gd
## Те же уровни игра сгенерировала бы сама — пак только экономит время на телефоне.
extends SceneTree

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Winter = preload("res://game/logic/winter.gd")


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var levels := []
	for k in Winter.COUNT:
		var d := Winter.generate(k)
		if d.is_empty():
			push_error("нет новогоднего заказа %d" % (k + 1))
			quit(1)
			return
		levels.append(d)
		print("заказ %d: %dx%d, льда %d, минимум %d, оплата %d" % [k + 1, int(d["w"]), int(d["h"]), d["meta"]["ice"].size(), int(d["order"]["min_moves"]), int(d["order"]["pay"])])
	# по нарастающей: меньше касаний — раньше; клиент идёт по порядку в паке
	levels.sort_custom(func(a, b): return int(a["order"]["min_moves"]) < int(b["order"]["min_moves"]))
	for k in levels.size():
		levels[k]["order"]["winter"] = k
		levels[k]["meta"]["winter"] = k + 1
	JsonIo.write(Winter.PACK, JsonIo.ints({"from": Winter.FROM, "to": Winter.TO, "levels": levels}))
	print("winter: %d заказов за %d с" % [levels.size(), (Time.get_ticks_msec() - t0) / 1000])
	quit(0)
