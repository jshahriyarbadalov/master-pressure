## Заказы дня заранее (T-23), headless:
##   godot --headless -s tools/make_daily.gd -- --days 213 --out res://levels/daily.json
## Те же уровни игра сгенерировала бы сама по дате — пак только экономит время на телефоне.
extends SceneTree

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Daily = preload("res://game/logic/daily.gd")


func _init() -> void:
	var a := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		a[args[i].trim_prefix("--")] = args[i + 1]
	var days := int(a.get("days", 213))
	var out := String(a.get("out", Daily.PACK))
	var levels := {}
	var t0 := Time.get_ticks_msec()
	for k in days:
		var key := Daily.shift(Daily.START, k)
		var d := Daily.generate(key)
		if d.is_empty():
			push_error("нет уровня на " + key)
			quit(1)
			return
		levels[key] = d
		if k % 10 == 0:
			print("%s  №%d  %dx%d  %d с" % [key, Daily.number(key), int(d["w"]), int(d["h"]), (Time.get_ticks_msec() - t0) / 1000])
	JsonIo.write(out, JsonIo.ints({"start": Daily.START, "levels": levels}))
	print("daily: %d дней за %d с" % [days, (Time.get_ticks_msec() - t0) / 1000])
	quit(0)
