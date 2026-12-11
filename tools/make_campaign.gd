## Кампания из 30 заказов с плавной сложностью (T-29), headless:
##   godot --headless -s tools/make_campaign.gd -- --out levels/packs/proto.json
##   затем: godot --headless -s tools/add_orders.gd -- levels/packs/proto.json  (клиенты и оплата)
## Каждая позиция пака задана схемой: размер, краны, нужное условие клиента,
## целевая оценка сложности и (для обучения) коридор касаний. Для позиции
## перебираются seed'ы, берётся уровень с оценкой ближе всего к цели.
## Всё детерминировано: тот же код — тот же пак.
extends SceneTree

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Gen = preload("res://game/logic/pressure_generator.gd")
const Difficulty = preload("res://game/logic/difficulty.gd")

## Мягкие параметры для обучающих полей: напор ещё не главное, колец и приманок нет.
const EASY := {"max_pass_ratio": 1.0, "min_cut": 0, "loop_prob": 0.0, "decoy_prob": 0.0}

## [w, h, кранов, условие ("none" — без условия, "" — любое), цель оценки, касаний от, касаний до, босс?]
## 6 глав по 10 заказов (районы Баку). Каждый 10-й — босс (T-46): поле больше, кранов больше,
## оценка выше соседей, двойная оплата, спрятан «золотой вентиль».
## Условия вводятся по одному: «без протечек» (6), «труб не больше» (9),
## «развилок не больше» (11), «напор на кране со звездой» (12). Передышки: 15, 25, 35, 45, 55.
const SCHEMA := [
	[3, 3, 1, "none", 0.0, 2, 2],
	[3, 3, 1, "none", 0.3, 3, 3],
	[4, 4, 1, "none", 1.0, 3, 4],
	[4, 4, 1, "none", 3.0, 4, 5],
	[4, 4, 2, "none", 8.0, 4, 6],
	[4, 4, 2, "no_leaks", 9.5, 5, 9],
	[5, 5, 2, "none", 10.5, 5, 99],
	[5, 5, 2, "no_leaks", 11.0, 5, 99],
	[5, 5, 2, "max_pipes", 11.5, 5, 99],
	[6, 6, 3, "max_pipes", 15.0, 7, 99, true],
	[5, 5, 2, "max_tees", 12.5, 5, 99],
	[5, 5, 2, "tap_min", 13.0, 5, 99],
	[6, 6, 2, "", 13.0, 5, 99],
	[6, 6, 2, "", 13.5, 5, 99],
	[6, 6, 2, "none", 13.0, 5, 99],
	[6, 6, 2, "", 14.5, 6, 99],
	[6, 6, 2, "", 15.5, 6, 99],
	[6, 7, 3, "", 16.5, 7, 99],
	[6, 7, 3, "", 17.0, 7, 99],
	[6, 7, 3, "", 21.5, 9, 99, true],
	[6, 7, 3, "", 18.0, 8, 99],
	[6, 7, 3, "", 19.0, 8, 99],
	[6, 7, 3, "", 20.0, 8, 99],
	[7, 8, 3, "", 20.0, 8, 99],
	[7, 8, 3, "none", 19.0, 8, 99],
	[7, 8, 3, "", 21.0, 8, 99],
	[7, 8, 3, "", 22.0, 9, 99],
	[7, 9, 3, "", 22.0, 9, 99],
	[7, 9, 3, "", 23.5, 9, 99],
	[7, 9, 4, "", 27.0, 11, 99, true],
	[7, 8, 3, "", 22.0, 9, 99],
	[7, 8, 3, "", 22.5, 9, 99],
	[7, 8, 3, "", 23.0, 9, 99],
	[7, 8, 3, "", 23.5, 9, 99],
	[7, 8, 3, "none", 22.0, 9, 99],
	[7, 9, 3, "", 24.0, 10, 99],
	[7, 9, 3, "", 24.5, 10, 99],
	[7, 9, 3, "", 25.0, 10, 99],
	[7, 9, 3, "", 25.5, 10, 99],
	[7, 9, 4, "", 29.0, 12, 99, true],
	[7, 9, 3, "", 25.5, 10, 99],
	[7, 9, 4, "", 26.0, 10, 99],
	[7, 9, 3, "", 26.5, 10, 99],
	[7, 9, 4, "", 27.0, 11, 99],
	[7, 9, 3, "none", 25.0, 10, 99],
	[7, 9, 4, "", 27.5, 11, 99],
	[7, 9, 4, "", 28.0, 11, 99],
	[7, 9, 4, "", 28.5, 11, 99],
	[7, 9, 4, "", 29.0, 11, 99],
	[7, 9, 4, "", 31.0, 12, 99, true],
	[7, 9, 4, "", 28.0, 11, 99],
	[7, 9, 4, "", 28.5, 11, 99],
	[7, 9, 4, "", 29.0, 11, 99],
	[7, 9, 4, "", 29.5, 12, 99],
	[7, 9, 4, "none", 27.5, 11, 99],
	[7, 9, 4, "", 30.0, 12, 99],
	[7, 9, 4, "", 30.5, 12, 99],
	[7, 9, 4, "", 31.0, 12, 99],
	[7, 9, 4, "", 31.5, 12, 99],
	[7, 9, 4, "", 34.0, 13, 99, true],
]
## Позиции, которые в T-46 не менялись: при --keep их уровни копируются из старого пака.
const KEEP := [1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 23, 24, 25, 26, 27, 28, 29]
const TRIES := 24       ## seed'ов на позицию (максимум)
const CORRIDOR := 0.06  ## «достаточно близко к цели» — можно не перебирать дальше


func _init() -> void:
	var a := _args()
	var out := String(a.get("out", "res://levels/packs/proto.json"))
	var pack := []
	var t0 := Time.get_ticks_msec()
	# --keep путь_к_старому_паку: заказы, схема которых не менялась, берутся оттуда
	var old: Array = JsonIo.read(String(a["keep"]))["levels"] if a.has("keep") else []
	for slot in SCHEMA.size():
		var sc: Array = SCHEMA[slot]
		var p := {"w": sc[0], "h": sc[1], "taps": sc[2], "order": true, "order_want": sc[3], "moves_floor": sc[5]}
		if slot < 5:  # обучающие поля 1–5
			p.merge(EASY, true)
		var target: float = sc[4]
		var boss: bool = sc.size() > 7 and sc[7]
		if KEEP.has(slot + 1) and old.size() > slot:
			pack.append(old[slot])  # уровень не менялся — берём готовый (быстрее, тот же самый)
			print("%2d  без изменений" % (slot + 1))
			continue
		if boss:
			p["decoy_prob"] = 0.35  # обманки — и пустые клетки под вентиль
		var best = null
		var best_d := INF
		for k in TRIES:
			var lv = Gen.new(p).generate(7000 + slot * 100 + k)
			if lv == null:
				continue
			var mv := int(lv.order.get("min_moves", 0))
			if mv < int(sc[5]) or mv > int(sc[6]):
				continue
			var f := Difficulty.annotate(lv)
			var d := absf(float(f["score"]) - target)
			# «любое условие»: уровни с условием клиента предпочтительнее — в них история
			if sc[3] == "" and not lv.order.has("hard"):
				d += 1.5
			if boss and _empty_cell(lv) < 0:
				d += 5.0  # боссу нужна пустая клетка для «золотого вентиля»
			if d < best_d:
				best_d = d
				best = lv
			if d <= maxf(0.3, target * CORRIDOR):
				break
		if best == null:
			push_error("позиция %d: не нашлось уровня" % (slot + 1))
			quit(1)
			return
		var dd: Dictionary = best.to_dict()
		dd["meta"]["campaign_slot"] = slot + 1
		if boss:
			dd["order"]["boss"] = (slot + 1) / 10 - 1     # 0–5: какой босс
			dd["order"]["valve"] = _empty_cell(best)    # клетка «золотого вентиля»
		pack.append(dd)
		print("%2d  %dx%d  кранов %d  %-9s  оценка %5.2f (цель %5.2f)  касаний %d" % [slot + 1, sc[0], sc[1], sc[2],
			String(best.order.get("hard", {}).get("type", "—")), float(best.meta["difficulty"]["score"]), target, int(best.order["min_moves"])])
	JsonIo.write(out, JsonIo.ints({"name": "proto", "version": 2, "levels": pack}), " ")
	print("campaign: %d уровней за %d с" % [pack.size(), (Time.get_ticks_msec() - t0) / 1000])
	quit(0)


## Пустая клетка ближе к краю — туда прячется «золотой вентиль» босса; -1 — нет.
func _empty_cell(lv) -> int:
	var best := -1
	var best_d := -1.0
	for i in lv.w * lv.h:
		if lv.kinds[i] == 0:  # EMPTY
			var x: int = i % lv.w
			var y: int = i / lv.w
			var d := absf(x - (lv.w - 1) / 2.0) + absf(y - (lv.h - 1) / 2.0)
			if d > best_d:
				best_d = d
				best = i
	return best


func _args() -> Dictionary:
	var d := {}
	var args := OS.get_cmdline_user_args()
	for i in range(0, args.size() - 1, 2):
		d[args[i].trim_prefix("--")] = args[i + 1]
	return d
