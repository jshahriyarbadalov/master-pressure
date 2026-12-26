@tool
## Play Games в Android-сборке (T-83, 1.0.15).
## bin/*.aar — без изменений из github.com/godot-sdk-integrations/godot-play-game-services v3.4.0 (MIT, LICENSE).
## Экспорт свой: у исходного без номера игры сборка падает. Здесь пока game_id
## в data/play_games.json пуст, в сборку не попадает ничего — она такая же, как раньше.
extends EditorPlugin

var _export: PlayGamesExport


func _enter_tree() -> void:
	_export = PlayGamesExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class PlayGamesExport extends EditorExportPlugin:
	const CONFIG := "res://data/play_games.json"
	const RES_DIR := "res://android/build/res/values"

	func _get_name() -> String:
		return "PlayGames"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _game_id() -> String:
		var d = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
		return String(d.get("game_id", "")) if d is Dictionary else ""

	## Только Gradle-сборка (AAB для Google Play): тестовая APK собирается без Gradle.
	func _on() -> bool:
		return _game_id() != "" and bool(get_option("gradle_build/use_gradle_build"))

	func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
		if not (get_export_platform() is EditorExportPlatformAndroid) or not _on():
			return
		# номер — строковый ресурс: число прямо в манифесте Android прочитал бы как int
		var f := FileAccess.open(RES_DIR + "/play_games.xml", FileAccess.WRITE)
		if f == null:
			push_error("Play Games: нет папки %s" % RES_DIR)
			return
		f.store_string('<?xml version="1.0" encoding="utf-8"?>\n<resources><string name="game_services_project_id" translatable="false">%s</string></resources>\n' % _game_id())

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		if not _on():
			return PackedStringArray()
		return PackedStringArray(["play_games/bin/GodotPlayGameServices-%s.aar" % ("debug" if debug else "release")])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if not _on():
			return PackedStringArray()
		return PackedStringArray(["com.google.code.gson:gson:2.11.0", "com.google.android.gms:play-services-games-v2:21.0.0"])

	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		if not _on():
			return ""
		return '<meta-data android:name="com.google.android.gms.games.APP_ID" android:value="@string/game_services_project_id"/>\n'
