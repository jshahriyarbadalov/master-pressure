## Архив достижений для Play Console (T-58): картинки 512×512, CSV и ZIP для «Import achievements».
##   godot --path . -s tools/make_achievements.gd      (нужен экран: картинки рисует движок)
## Тексты и очки — store/play_games/texts.json. Основной язык проекта в консоли — английский (en-US),
## остальные должны быть добавлены там же в Translations до импорта.
extends SceneTree

const GameTheme = preload("res://game/ui/game_theme.gd")
const PixelArt = preload("res://game/ui/pixel_art.gd")
const DIR := "res://store/play_games/"
const MAIN := "en-US"

var items: Array = []
var vp: SubViewport
var pic: Control
var k := -1
var wait := 0
var pngs := {}


func _initialize() -> void:
	items = JSON.parse_string(FileAccess.get_file_as_string(DIR + "texts.json"))
	vp = SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	pic = Control.new()
	pic.size = Vector2(512, 512)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vp.add_child(pic)
	pic.draw.connect(_draw)


func _draw() -> void:
	if k < 0 or k >= items.size():
		return
	var it: Dictionary = items[k]
	var c := Vector2(256, 256)
	var metal: Color = GameTheme.c("gold") if it["hidden"] else PixelArt.C["copper_ui"]
	pic.draw_rect(Rect2(0, 0, 512, 512), GameTheme.c("bg"))
	pic.draw_circle(c, 236, GameTheme.g("outline"), true, -1, true)
	pic.draw_circle(c, 224, metal, true, -1, true)
	pic.draw_circle(c, 194, GameTheme.g("outline"), true, -1, true)
	pic.draw_circle(c, 184, GameTheme.g("glass"), true, -1, true)
	pic.draw_arc(c, 166, PI * 1.12, PI * 1.5, 40, Color(1, 1, 1, 0.45), 10, true)  # блик стекла
	var label := String(it["label"])
	var at := c + Vector2(0, -44 if label != "" else 0)
	if it["icon"] == "star":
		var out := PackedVector2Array()
		var inn := PackedVector2Array()
		for i in 10:
			var a := -PI / 2 + i * PI / 5
			var dir := Vector2(cos(a), sin(a))
			out.append(at + dir * (112.0 if i % 2 == 0 else 54.0))
			inn.append(at + dir * (92.0 if i % 2 == 0 else 42.0))
		pic.draw_colored_polygon(out, GameTheme.g("outline"))
		pic.draw_colored_polygon(inn, GameTheme.c("gold"))
	else:
		var s := 15.0 if label != "" else 20.0
		var tex: Texture2D = PixelArt.ui_icon_outlined(it["icon"], GameTheme.c("light"), GameTheme.g("outline"), 6, 4)
		var w: float = tex.get_width() * s / 6.0
		pic.draw_texture_rect(tex, Rect2(at - Vector2(w, w) / 2, Vector2(w, w)), false)
	if label != "":
		var font: Font = load("res://assets/fonts/NotoSans-SemiBold.ttf")
		var p := Vector2(56, 388)
		pic.draw_string_outline(font, p, label, HORIZONTAL_ALIGNMENT_CENTER, 400, 104, 24, GameTheme.g("outline"))
		pic.draw_string(font, p, label, HORIZONTAL_ALIGNMENT_CENTER, 400, 104, GameTheme.c("gold"))


func _process(_d: float) -> bool:
	wait += 1
	if wait < 4:
		return false
	wait = 0
	if k >= 0:
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		pngs[String(items[k]["key"]) + ".png"] = im
	k += 1
	pic.queue_redraw()
	if k < items.size():
		return false
	_pack()
	return true


func _pack() -> void:
	var meta := ""
	var loc := ""
	var icons := ""
	for i in items.size():
		var it: Dictionary = items[i]
		var main: Array = it[MAIN]
		meta += "%s,%s,False,,%s,%d,%d\n" % [main[0], main[1], "Hidden" if it["hidden"] else "Revealed", int(it["points"]), i + 1]
		for l in ["ru-RU", "az-AZ", "tr-TR"]:
			loc += "%s,%s,%s,%s\n" % [main[0], it[l][0], it[l][1], l]
		icons += "%s,%s.png\n" % [main[0], it["key"]]
	var z := ZIPPacker.new()
	z.open(ProjectSettings.globalize_path(DIR + "achievements.zip"))
	for f in {"AchievementsMetadata.csv": meta, "AchievementsLocalizations.csv": loc, "AchievementsIconsMappings.csv": icons}.keys():
		z.start_file(f)
		z.write_file({"AchievementsMetadata.csv": meta, "AchievementsLocalizations.csv": loc, "AchievementsIconsMappings.csv": icons}[f].to_utf8_buffer())
		z.close_file()
	var sheet := Image.create(5 * 260, 4 * 260, false, Image.FORMAT_RGB8)
	var n := 0
	for f in pngs:
		z.start_file(f)
		z.write_file(pngs[f].save_png_to_buffer())
		z.close_file()
		var small: Image = pngs[f].duplicate()
		small.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(small, Rect2i(0, 0, 256, 256), Vector2i(n % 5 * 260, n / 5 * 260))
		n += 1
	z.close()
	sheet.save_png(ProjectSettings.globalize_path(DIR + "preview.png"))
	print("достижений: %d" % n)
