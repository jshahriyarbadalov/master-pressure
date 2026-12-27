## Номера рекламы (T-90): data/ads.json — настоящие, здесь — общие тестовые блоки Google.
## Тестовые годятся только для проверочной сборки (метка ads_test): денег не приносят,
## зато за их просмотр аккаунт AdMob не заблокируют.
@tool
extends RefCounted

const PATH := "res://data/ads.json"
const TEST_FEATURE := "ads_test"
const TEST_IDS := {
	"app_id": "ca-app-pub-3940256099942544~3347511713",
	"rewarded": "ca-app-pub-3940256099942544/5224354917",
}


static func read() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return d if d is Dictionary else {}


## {app_id, rewarded} или {} — рекламы нет (выключена либо не хватает номера).
static func ids(cfg: Dictionary, test: bool) -> Dictionary:
	if test:
		return TEST_IDS
	var a := String(cfg.get("app_id", ""))
	var r := String(cfg.get("rewarded", ""))
	if not bool(cfg.get("enabled", false)) or a == "" or r == "":
		return {}
	return {"app_id": a, "rewarded": r}
