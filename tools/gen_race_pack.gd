## Поля для гонок (T-106): готовый набор, чтобы телефон не строил их по несколько секунд.
##   godot --headless -s tools/gen_race_pack.gd -- <размер 0..2> <сколько> <первый seed> <файл>
## Собрать части в levels/race.json — tools/join_race_pack.py. Набор выпущенной версии НЕ менять:
## по нему у друга открывается тот же заказ.
extends SceneTree

const Challenge = preload("res://game/logic/challenge.gd")


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var preset := int(a[0])
	var out := {}
	var s := int(a[2])
	while out.size() < int(a[1]):
		var t := Time.get_ticks_msec()
		var code := Challenge.encode(preset, s)
		s += 1
		var d := Challenge.generate(code)
		if not d.is_empty():
			out[code] = d
		print("%s %d мс, %d" % [code, Time.get_ticks_msec() - t, out.size()])
		var f := FileAccess.open(a[3], FileAccess.WRITE)
		f.store_string(JSON.stringify(out))
		f.close()
	quit()
