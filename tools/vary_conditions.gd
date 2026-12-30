## Разнообразить условия клиентов в готовой главе (T-94): поле и решения те же, меняется только
## условие — из тех, что для этого поля возможны и оставляют не больше Order.MAX_OK решений.
##   godot --headless -s tools/vary_conditions.gd -- --in /tmp/ch13.json --out /tmp/ch13v.json
## Первый заказ (знакомство с деталью) не трогаем. Каждый раз берём тип, который встречался реже.
extends SceneTree

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const Order = preload("res://game/logic/order.gd")
const SeededRng = preload("res://addons/master_core/rng/seeded_rng.gd")
const TYPES := ["no_leaks", "tap_min", "max_tees", "max_pipes"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var levels: Array = JsonIo.read(a[a.find("--in") + 1])
	var used := {}
	for k in range(1, levels.size()):
		var d: Dictionary = levels[k]
		var lv = PressureLevel.from_dict(d)
		var sols: Array = Order.from_rots(lv, Order.decode_rots(d["winners"]))
		var can := {}
		for t in TYPES:
			var o: Dictionary = Order.make(lv, SeededRng.new(k * 10 + TYPES.find(t)), sols, t)
			if o.has("hard"):
				can[t] = o
		var pick := ""
		for t in TYPES:
			if can.has(t) and (pick == "" or int(used.get(t, 0)) < int(used.get(pick, 0))):
				pick = t
		print("%d: было %s, можно %s, стало %s" % [k + 1, d["order"].get("hard", {}).get("type", "—"), can.keys(), pick])
		if pick == "":
			continue
		used[pick] = int(used.get(pick, 0)) + 1
		for f in ["hard", "min_moves", "bonus"]:
			d["order"][f] = can[pick][f]
	var f := FileAccess.open(a[a.find("--out") + 1], FileAccess.WRITE)
	f.store_string(JSON.stringify(JsonIo.ints(levels), " "))
	f.close()
	quit()
