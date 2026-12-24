extends "res://tests/test_case.gd"

## T-84 (1.0.14): фон поля из Мастерской и кант труб — труба всегда отличается от клетки.

const GameTheme = preload("res://game/ui/game_theme.gd")
const GlassPipe = preload("res://game/ui/glass_pipe.gd")
const PixelArt = preload("res://game/ui/pixel_art.gd")
const UiStyle = preload("res://game/ui/ui_style.gd")
const SAVE := "user://test_progress_boards.json"


func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


func _contrast(a: Color, b: Color) -> float:
	var x := _lum(a)
	var y := _lum(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)


func _make() -> Control:
	var m: Control = load("res://game/ui/main.tscn").instantiate()
	tree.root.add_child(m)
	if m.board == null:
		m._ready()
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	m.size = Vector2(720, 1280)
	m.save_path = SAVE
	m.set_lang("ru")
	return m


## Жалоба игрока: «не различить цвет трубы и заднего фона» — было 1,1.
func test_dry_pipe_visible_on_every_board() -> bool:
	for id in GameTheme.BOARDS:
		for part in [1, 2]:
			for room in UiStyle.ROOM:
				var tile := GameTheme.b(part, id).lerp(UiStyle.room(room), 0.10)
				var body := _contrast(GameTheme.g("glass_dry"), tile)
				for mat in PixelArt.MATERIALS:
					var rim := _contrast(GlassPipe.rim_color(mat), tile)
					check(maxf(body, rim) >= 3.0, "%s / %s / %s: труба %.1f, кант %.1f" % [id, room, mat, body, rim])
	return ok()


func test_default_buy_and_save() -> bool:
	var m := _make()
	m.owned = ["copper", "blue"]  # сохранение до 1.0.14: фонов ещё нет
	m.look = {"pipe": "copper", "water": "blue", "board": "steel"}
	m.save_progress()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	d["owned"] = ["copper", "blue"]
	d["look"] = {"pipe": "copper", "water": "blue"}
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	m._load_progress(m.levels.size())
	m.apply_look()
	check_eq(GameTheme.board, "steel", "по умолчанию — «Сталь»")
	check(m.owned.has("steel") and m.owned.has("night"), "бесплатные фоны есть и в старом сохранении")
	m.money = 310
	m.menu.open("shop")
	m.menu.open_shop_tab("board")
	m.menu.shop_pick("sand")
	check_eq([m.money, m.look["board"]], [310, "steel"], "на «Песок» (500) не хватает")
	check_eq(m.menu._shop_look("board"), "sand", "но примерить можно")
	m.menu.shop_pick("sky")
	check_eq([m.money, m.look["board"], GameTheme.board], [10, "sky", "sky"], "«Небо» куплено за 300 и включено")
	check_eq(m.menu._shop_look("board"), "sky", "примерка сброшена")
	m.menu.shop_pick("night")
	check_eq([m.money, GameTheme.board], [10, "night"], "тёмный фон, как раньше, — бесплатно")
	m.menu.shop_pick("sky")
	m.look["board"] = "steel"
	m._load_progress(m.levels.size())
	check(m.owned.has("sky") and m.look["board"] == "sky", "покупка и выбор сохранились")
	m.look["board"] = "steel"
	m.apply_look()
	m.free()
	return ok()
