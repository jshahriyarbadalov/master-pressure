## Уровень «Давления»: клетки, повороты, источник, краны, параметры напора.
## Формат JSON (version 1):
## {"version":1, "w":5, "h":2, "rows":["SYIYT","#LIL#"], "rots":["00000","00000"],
##  "outlets":[1], "taps":[{"x":4,"y":0,"req":3}], "H":8, "L":2,
##  "solution":["01010","00000"] (необязательно), "meta":{...}}
## Направления выходов источника: 0=N 1=E 2=S 3=W.
extends RefCounted

const Pieces = preload("res://game/logic/pieces.gd")
const JsonIo = preload("res://addons/master_core/level/json_io.gd")

var w := 0
var h := 0
var kinds := PackedByteArray()
var rots := PackedByteArray()
var src := -1
var outlets := 0           ## маска выходов источника
var taps := PackedInt32Array()  ## индексы кранов по порядку
var req := {}              ## индекс крана -> требуемый напор
var H := 10
var L := 2
var solution := PackedByteArray()  ## повороты задуманного решения (может быть пустым)
var meta := {}
var order := {}  ## заказ клиента (game/logic/order.gd), может быть пустым
## Насосы (1.0.13, Стамбул): клетки-прямые с насосом. Вода, прошедшая через насос,
## получает +boost к напору. В JSON: "pumps": [[x, y], …], "boost": 3.
var pumps := PackedInt32Array()
var boost := 3
const PUMP_BOOST := 3


func size() -> int:
	return w * h


func is_rotatable(i: int) -> bool:
	return Pieces.is_pipe(kinds[i]) and kinds[i] != Pieces.CROSS


## Маски концов всех клеток для текущих поворотов (0 у не-труб).
func masks() -> PackedByteArray:
	return masks_for(rots)


func masks_for(r: PackedByteArray) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(w * h)
	for i in w * h:
		if Pieces.is_pipe(kinds[i]):
			m[i] = Pieces.mask(kinds[i], r[i])
	return m


func rotate_cell(i: int) -> void:
	rots[i] = (rots[i] + 1) & 3


## Лёд (T-52): замёрзшие трубы — индексы клеток в meta["ice"].
## Первое касание скалывает лёд (это ход), потом труба крутится как обычно.
## Вода через лёд течёт: лёд мешает только повороту — и насосу (T-93).
func is_iced(i: int) -> bool:
	return meta.has("ice") and (meta["ice"] as Array).has(i)


func ice() -> Array:
	return meta.get("ice", [])


func set_ice(cells: Array) -> void:
	if cells.is_empty():
		meta.erase("ice")
	else:
		meta["ice"] = cells.duplicate()


func thaw(i: int) -> void:
	if is_iced(i):
		(meta["ice"] as Array).erase(i)


func is_pump(i: int) -> bool:
	return pumps.has(i)


## Насосы, которые работают: замёрзший (T-93, Москва) не помогает, пока не сколоть лёд.
func live_pumps() -> PackedInt32Array:
	if not meta.has("ice"):
		return pumps
	var out := PackedInt32Array()
	for i in pumps:
		if not is_iced(i):
			out.append(i)
	return out


func is_frozen_pump(i: int) -> bool:
	return is_pump(i) and is_iced(i)


func clone():
	var c = get_script().new()
	c.w = w
	c.h = h
	c.kinds = kinds.duplicate()
	c.rots = rots.duplicate()
	c.src = src
	c.outlets = outlets
	c.taps = taps.duplicate()
	c.req = req.duplicate()
	c.H = H
	c.L = L
	c.solution = solution.duplicate()
	c.meta = meta.duplicate(true)
	c.order = order.duplicate(true)
	c.pumps = pumps.duplicate()
	c.boost = boost
	return c


## Построить из текстовых строк. reqs: Vector2i(x, y) -> требование.
static func from_rows(rows: Array, p_H: int, outlet_dirs: Array, reqs: Dictionary, p_L: int = 2):
	var lv = load("res://game/logic/pressure_level.gd").new()
	lv.h = rows.size()
	lv.w = (rows[0] as String).length()
	lv.kinds.resize(lv.w * lv.h)
	lv.rots.resize(lv.w * lv.h)
	for y in lv.h:
		var row: String = rows[y]
		assert(row.length() == lv.w, "строки разной длины")
		for x in lv.w:
			var k := Pieces.from_char(row[x])
			lv.kinds[y * lv.w + x] = k
			if k == Pieces.SOURCE:
				lv.src = y * lv.w + x
	lv.outlets = 0
	for d in outlet_dirs:
		lv.outlets |= 1 << int(d)
	for y in lv.h:
		for x in lv.w:
			var i: int = y * lv.w + x
			if lv.kinds[i] == Pieces.TAP:
				lv.taps.append(i)
				lv.req[i] = int(reqs.get(Vector2i(x, y), 0))
	lv.H = p_H
	lv.L = p_L
	return lv


func set_rots_from_rows(rows: Array) -> void:
	for y in h:
		for x in w:
			rots[y * w + x] = int((rows[y] as String)[x])


func rows_of(arr: PackedByteArray, as_kinds: bool) -> Array:
	var out := []
	for y in h:
		var s := ""
		for x in w:
			var v: int = arr[y * w + x]
			s += Pieces.to_char(v) if as_kinds else str(v)
		out.append(s)
	return out


func to_dict() -> Dictionary:
	var od := []
	for d in 4:
		if outlets >> d & 1:
			od.append(d)
	var td := []
	for t in taps:
		td.append({"x": t % w, "y": t / w, "req": req[t]})
	var d := {
		"version": 1, "w": w, "h": h,
		"rows": rows_of(kinds, true), "rots": rows_of(rots, false),
		"outlets": od, "taps": td, "H": H, "L": L, "meta": meta,
	}
	if solution.size() == w * h:
		d["solution"] = rows_of(solution, false)
	if not order.is_empty():
		d["order"] = order
	if not pumps.is_empty():
		var pl := []
		for i in pumps:
			pl.append([i % w, i / w])
		d["pumps"] = pl
		d["boost"] = boost
	return d


static func from_dict(d: Dictionary):
	var reqs := {}
	for t in d["taps"]:
		reqs[Vector2i(int(t["x"]), int(t["y"]))] = int(t["req"])
	var lv = from_rows(d["rows"], int(d["H"]), d["outlets"], reqs, int(d.get("L", 2)))
	lv.set_rots_from_rows(d["rots"])
	if d.has("solution"):
		lv.solution.resize(lv.w * lv.h)
		for y in lv.h:
			for x in lv.w:
				lv.solution[y * lv.w + x] = int((d["solution"][y] as String)[x])
	lv.meta = JsonIo.ints(d.get("meta", {}))
	lv.order = JsonIo.ints(d.get("order", {}))
	for xy in d.get("pumps", []):
		lv.pumps.append(int(xy[1]) * lv.w + int(xy[0]))
	lv.boost = int(d.get("boost", PUMP_BOOST))
	return lv


## Текстовая картинка сети: ┌─┐, «·» — сухая труба (если передан wet).
const GLYPH := {0b0101: "│", 0b1010: "─", 0b0011: "└", 0b0110: "┌", 0b1100: "┐", 0b1001: "┘",
	0b0111: "├", 0b1110: "┬", 0b1101: "┤", 0b1011: "┴", 0b1111: "┼",
	0b0001: "╵", 0b0010: "╶", 0b0100: "╷", 0b1000: "╴"}


func draw(r: PackedByteArray = PackedByteArray(), wet: PackedByteArray = PackedByteArray()) -> String:
	if r.is_empty():
		r = rots
	var lines := []
	for y in h:
		var s := ""
		for x in w:
			var i := y * w + x
			var k := kinds[i]
			if Pieces.is_pipe(k):
				if not wet.is_empty() and wet[i] == 0:
					s += "·"
				else:
					s += GLYPH[Pieces.mask(k, r[i])]
			else:
				s += {Pieces.EMPTY: " ", Pieces.WALL: "█", Pieces.SOURCE: "S", Pieces.TAP: "T"}[k]
		lines.append(s)
	return "\n".join(lines)
