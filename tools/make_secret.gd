## Секретный заказ «Мастер» (пасхалка T-38): вода рисует букву «M».
##   godot --headless -s tools/make_secret.gd
## Путь «M» задан вручную, вокруг — случайные трубы-обманки. Уровень принимается,
## только если у ЛЮБОГО решения мокрые клетки — ровно буква «M».
extends SceneTree

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Pieces = preload("res://game/logic/pieces.gd")
const PressureLevel = preload("res://game/logic/pressure_level.gd")
const Order = preload("res://game/logic/order.gd")
const Rng = preload("res://addons/master_core/rng/seeded_rng.gd")

const W := 7
const H := 9
const SRC := Vector2i(1, 8)
const TAP := Vector2i(5, 8)
## Путь воды от бака к крану: левая нога, «V» до середины, правая нога.
const PATH := [
	Vector2i(1, 7), Vector2i(1, 6), Vector2i(1, 5), Vector2i(1, 4), Vector2i(1, 3), Vector2i(1, 2), Vector2i(1, 1),
	Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 4),
	Vector2i(4, 3), Vector2i(4, 2), Vector2i(4, 1), Vector2i(5, 1),
	Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6), Vector2i(5, 7),
]
const BIT := {Vector2i(0, -1): 1, Vector2i(1, 0): 2, Vector2i(0, 1): 4, Vector2i(-1, 0): 8}


func _init() -> void:
	var chain := [SRC] + PATH + [TAP]
	var need := {}  # клетка → маска концов
	for k in range(1, chain.size() - 1):
		need[chain[k]] = BIT[chain[k - 1] - chain[k]] | BIT[chain[k + 1] - chain[k]]
	for seed in range(1, 400):
		var d := _build(need, seed)
		if d.is_empty():
			continue
		JsonIo.write("res://levels/secret/master.json", JsonIo.ints(d), " ")
		print("secret: seed %d, касаний %d" % [seed, int(d["order"]["min_moves"])])
		quit(0)
		return
	push_error("не нашлось уровня с единственной буквой")
	quit(1)


func _build(need: Dictionary, seed: int) -> Dictionary:
	var rng = Rng.new(seed)
	var rows := []
	var rots := []
	var sol := []
	for y in H:
		var r := ""
		var rr := ""
		var ss := ""
		for x in W:
			var p := Vector2i(x, y)
			var kind := Pieces.EMPTY
			var rot := 0
			var good := 0
			if p == SRC:
				kind = Pieces.SOURCE
			elif p == TAP:
				kind = Pieces.TAP
			elif need.has(p):
				var m: int = need[p]
				kind = Pieces.STRAIGHT if m == 0b0101 or m == 0b1010 else Pieces.CORNER
				for q in 4:
					if Pieces.mask(kind, q) == m:
						good = q
						break
				rot = rng.rand_int(0, 3)
			elif rng.chance(0.6):
				kind = [Pieces.STRAIGHT, Pieces.CORNER, Pieces.CORNER, Pieces.TEE][rng.rand_int(0, 3)]
				rot = rng.rand_int(0, 3)
				good = rot
			r += Pieces.to_char(kind)
			rr += str(rot)
			ss += str(good)
		rows.append(r)
		rots.append(rr)
		sol.append(ss)
	var loss := PATH.size() + 6  # трубы + повороты воды
	var d := {"version": 1, "w": W, "h": H, "rows": rows, "rots": rots, "outlets": [0],
		"taps": [{"x": TAP.x, "y": TAP.y, "req": 6}], "H": loss + 7, "L": 2, "solution": sol,
		"meta": {"secret": "master", "seed": seed}}
	var lv = PressureLevel.from_dict(d)
	var sols: Array = Order.analyze(lv)
	if sols.is_empty():
		return {}
	var path_idx := {}
	for p in PATH:
		path_idx[p.y * W + p.x] = true
	for s in sols:
		for i in W * H:
			var is_wet_pipe: bool = s["wet"][i] == 1 and Pieces.is_pipe(lv.kinds[i])
			if is_wet_pipe != path_idx.has(i):
				return {}  # есть решение не буквой «M»
	var mv := int(sols[0]["moves"])
	if mv < 10:
		return {}
	d["order"] = {"secret": "master", "min_moves": mv, "bonus": {"type": "max_moves", "n": mv}, "pay": 300}
	d["winners"] = Order.encode_rots(sols)
	return d
