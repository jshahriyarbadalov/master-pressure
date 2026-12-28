## Ролик за награду (T-90). Работает только в сборке с плагином PipeAds и номерами рекламы;
## в остальных случаях enabled() == false, и игра ведёт себя как без рекламы.
## Награда — только когда Google сообщил, что ролик досмотрен, и после закрытия ролика.
extends Node

signal rewarded                 ## досмотрел и закрыл — выдать награду
signal failed                   ## ролик не показался
signal changed                  ## появилась кнопка настроек конфиденциальности

const Config = preload("res://game/logic/ads_config.gd")
const SINGLETON := "PipeAds"
const TTL_MS := 55 * 60 * 1000  ## загруженный ролик живёт час, обновляем чуть раньше
const RETRY_MS := 60 * 1000     ## не загрузился (нет сети) — снова не раньше чем через минуту

var privacy_required := false   ## закон требует кнопку «Настройки рекламы»
var clock: Callable = Time.get_ticks_msec  ## тесты подменяют
var _api: Object = null
var _unit := ""
var _awake := false
var _allowed := false           ## согласие получено или не нужно
var _loaded_at := -1            ## -1 — ролика нет
var _loading := false
var _failed_at := -RETRY_MS
var _reachable := false         ## реклама до игрока доходит: последняя загрузка удалась
var _open := false
var _earned := false


func start(api: Object = null, ids: Dictionary = {}) -> void:
	if ids.is_empty():
		ids = Config.ids(Config.read(), OS.has_feature(Config.TEST_FEATURE))
	if ids.is_empty():
		return
	if api == null and Engine.has_singleton(SINGLETON):
		api = Engine.get_singleton(SINGLETON)
	if api == null:
		return
	_api = api
	_unit = String(ids["rewarded"])
	# сигналы приходят из потока Android
	_api.connect("consent_checked", _on_consent, CONNECT_DEFERRED)
	_api.connect("ad_loaded", _on_loaded, CONNECT_DEFERRED)
	_api.connect("ad_load_failed", _on_load_failed, CONNECT_DEFERRED)
	_api.connect("ad_rewarded", _on_rewarded, CONNECT_DEFERRED)
	_api.connect("ad_closed", _on_closed, CONNECT_DEFERRED)
	_api.connect("ad_show_failed", _on_show_failed, CONNECT_DEFERRED)


func enabled() -> bool:
	return _api != null


## Игроку уже можно показывать рекламу: спросить согласие, запустить SDK, загрузить ролик.
## До этого вызова SDK Google не работает и ничего не отправляет. Повторный вызов —
## при входе в заказ — только обновляет ролик, если его нет или он устарел.
func wake() -> void:
	if _api == null or _open:
		return
	if not _awake:
		_awake = true
		_loading = true
		_api.start(_unit)
	elif not _allowed:
		if not _loading and _ticks() - _failed_at >= RETRY_MS:
			_loading = true
			_api.start(_unit)
	elif not ready_to_show():
		_load()


func ready_to_show() -> bool:
	return _api != null and _loaded_at >= 0 and not _open and _ticks() - _loaded_at < TTL_MS


## Реклама у игрока работает (сейчас ролик может ещё загружаться). Без сети или там,
## где Google рекламу не показывает, — false: цена подсказки тогда не растёт.
func reachable() -> bool:
	return _reachable


func show_rewarded() -> bool:
	if not ready_to_show():
		return false
	_loaded_at = -1
	_earned = false
	_open = true
	_api.show()
	return true


func open_privacy() -> void:
	if _api != null and privacy_required and not _open:
		# после ответа игрока плагин загрузит ролик заново — старый уже не годится
		_loaded_at = -1
		_loading = true
		_api.show_privacy_options()


func _ticks() -> int:
	return int(clock.call())


func _load() -> void:
	if _loading or _ticks() - _failed_at < RETRY_MS:
		return
	_loading = true
	_loaded_at = -1
	_api.load()


func _on_consent(can_request: bool, need_privacy: bool) -> void:
	_allowed = can_request
	if not can_request:
		_loading = false
		_loaded_at = -1
		_reachable = false
		_failed_at = _ticks()
	if need_privacy != privacy_required:
		privacy_required = need_privacy
		changed.emit()


func _on_loaded() -> void:
	_loading = false
	_loaded_at = _ticks()
	_reachable = true


func _on_load_failed(_code: int, _msg: String) -> void:
	_loading = false
	_loaded_at = -1
	_reachable = false
	_failed_at = _ticks()


func _on_rewarded() -> void:
	if _open:
		_earned = true  # награду покажем, когда ролик закроют
	else:
		rewarded.emit()  # у сторонних сетей награда бывает и после закрытия


func _on_closed() -> void:
	_open = false
	_load()
	if _earned:
		_earned = false
		rewarded.emit()


func _on_show_failed(_msg: String) -> void:
	_open = false
	_earned = false
	_load()
	failed.emit()
