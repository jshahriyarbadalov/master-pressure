extends "res://tests/test_case.gd"

## T-62: единый стиль. Цвета интерфейса — только из game/ui/game_theme.gd.

const GameTheme = preload("res://game/ui/game_theme.gd")
## Палитры пиксельных спрайтов — это рисунок, им можно (их перерисует T-60).
const ALLOWED := ["game_theme.gd", "pixel_art.gd", "themes.gd"]


func test_no_hardcoded_colors_in_ui() -> bool:
	var re := RegEx.new()
	re.compile("Color\\(\\s*(\"#?[0-9a-fA-F]{6,8}\"|[0-9.]+\\s*,)|Color\\.(WHITE|BLACK|RED|GREEN|BLUE|YELLOW)")
	var bad := []
	var dir := DirAccess.open("res://game/ui")
	for f in dir.get_files():
		if not f.ends_with(".gd") or ALLOWED.has(f):
			continue
		var lines := FileAccess.get_file_as_string("res://game/ui/" + f).split("\n")
		for n in lines.size():
			if re.search(lines[n]) != null:
				bad.append("%s:%d" % [f, n + 1])
	check(bad.is_empty(), "цвета только из GameTheme, а тут вписаны в код: %s" % [bad])
	return ok()


func test_palette_valid() -> bool:
	for k in GameTheme.C:
		check(Color.html_is_valid(String(GameTheme.C[k])), "цвет %s" % k)
	for k in GameTheme.KIT:
		var kit: Array = GameTheme.KIT[k]
		check_eq(kit.size(), 3, "кнопка %s: фон, блик, край" % k)
		for h in kit:
			check(Color.html_is_valid(String(h)), "кнопка %s: %s" % [k, h])
	var UiStyle = load("res://game/ui/ui_style.gd")
	check(UiStyle.KIT == GameTheme.KIT, "UiStyle берёт кнопки из GameTheme")
	return ok()
