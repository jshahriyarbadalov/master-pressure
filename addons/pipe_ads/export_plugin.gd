@tool
## Реклама в Android-сборке (T-90). bin/PipeAds.aar — свой, исходник и сборка в src/.
## Пока в data/ads.json "enabled": false, в сборку не попадает ничего: ни SDK Google,
## ни доступ в интернет, ни рекламный ID — AAB такой же, как без рекламы.
## Проверочная сборка — пресет с меткой ads_test: тестовые блоки Google, наших номеров не нужно.
extends EditorPlugin

const Config = preload("res://game/logic/ads_config.gd")
var _export: PipeAdsExport


func _enter_tree() -> void:
	_export = PipeAdsExport.new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null


class PipeAdsExport extends EditorExportPlugin:
	func _get_name() -> String:
		return "PipeAds"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	## Номера для этой сборки; {} — рекламы в ней нет.
	func _ids() -> Dictionary:
		if not bool(get_option("gradle_build/use_gradle_build")):
			return {}
		var p := get_export_preset()
		var test: bool = p != null and p.get_custom_features().split(",", false).has(Config.TEST_FEATURE)
		return Config.ids(Config.read(), test)

	func _get_android_libraries(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		return PackedStringArray() if _ids().is_empty() else PackedStringArray(["pipe_ads/bin/PipeAds.aar"])

	func _get_android_dependencies(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if _ids().is_empty():
			return PackedStringArray()
		return PackedStringArray(["com.google.android.gms:play-services-ads:25.6.0", "com.google.android.ump:user-messaging-platform:4.0.0"])

	## Без этого номера приложение с SDK рекламы падает при запуске.
	func _get_android_manifest_application_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		var ids := _ids()
		if ids.is_empty():
			return ""
		return '<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="%s"/>\n' % ids["app_id"]
