## Play Games (T-55 + T-58, 1.0.15): вход, достижения, облачное сохранение.
## Работает только в сборке для Google Play с номером игры в data/play_games.json;
## в остальных случаях available() == false, и игра ведёт себя как раньше.
## Вход при запуске делает сам Google, без окон и вопросов от нас.
extends Node

signal changed                  ## вошёл / вышел
signal sign_in_failed           ## игрок сам нажал «Войти», и не вышло
signal cloud_loaded(data: Dictionary)

const JsonIo = preload("res://addons/master_core/level/json_io.gd")
const Achievements = preload("res://game/logic/achievements.gd")
const CloudMerge = preload("res://game/logic/cloud_merge.gd")
const CONFIG := "res://data/play_games.json"
const SINGLETON := "GodotPlayGameServices"
const SLOT := "progress"
const Week = preload("res://game/logic/week.gd")
const SPAN_WEEK := 1            ## таблица за неделю (LeaderboardVariant.TIME_SPAN_WEEKLY)
const SPAN_ALL := 2             ## таблица за всё время: рейтинг гонок (T-104)
const PUSH_DELAY := 3.0         ## сохранения подряд уходят в облако одним
const RETRY_MS := 60000         ## облако не ответило (нет сети) — спросить снова не раньше

var signed_in := false
var state: Callable             ## () -> Dictionary, текущее сохранение
var _api: Object = null
var _ids := {}
var _boards := {}
var _sent := {}
var _week_sent := {}            ## очки недели, которые уже отправлены: {"id", "pts"}
var _rating_sent := 0           ## лучший рейтинг, который уже отправлен
var _asked := false
var _cloud_known := false       ## облако прочитано: до этого писать нельзя — затрём прогресс со старого телефона
var _load_at := -RETRY_MS
var _wait := -1.0


func start(api: Object = null, cfg: Dictionary = {}) -> void:
	if cfg.is_empty():
		cfg = JsonIo.read(CONFIG)
	if String(cfg.get("game_id", "")) == "":
		return
	if api == null and Engine.has_singleton(SINGLETON):
		api = Engine.get_singleton(SINGLETON)
	if api == null:
		return
	_api = api
	_ids = cfg.get("achievements", {})
	_boards = cfg.get("leaderboards", {})
	# сигналы приходят из потока Android
	_api.connect("userAuthenticated", _on_auth, CONNECT_DEFERRED)
	_api.connect("gameLoaded", _on_loaded, CONNECT_DEFERRED)
	_api.initialize()
	_api.isAuthenticated()


func available() -> bool:
	return _api != null


## Кнопка в настройках: не вошёл — войти, вошёл — показать достижения.
func press() -> void:
	if _api == null:
		return
	if signed_in:
		_api.showAchievements()
	else:
		_asked = true
		_api.signIn()


## Таблица недели (T-100) есть, когда её номер вписан в data/play_games.json.
func has_week_board() -> bool:
	return _api != null and String(_boards.get("week", "")) != ""


## Показать таблицу; не вошёл — сначала предложить вход.
func show_week() -> void:
	if not has_week_board():
		return
	if signed_in:
		_sync_week()
		_api.showLeaderboardForTimeSpan(String(_boards["week"]), SPAN_WEEK)
	else:
		_asked = true
		_api.signIn()


## Google хранит лучший результат недели, поэтому повторная отправка ничего не портит.
func _sync_week() -> void:
	if not has_week_board():
		return
	var w: Dictionary = state.call().get("week", {})
	var pts := Week.points(w, Week.now_id())
	if pts <= 0 or (int(_week_sent.get("id", -1)) == int(w["id"]) and int(_week_sent["pts"]) >= pts):
		return
	_week_sent = {"id": int(w["id"]), "pts": pts}
	_api.submitScore(String(_boards["week"]), pts)


## Таблица рейтинга гонок (T-104): Google хранит лучший результат игрока.
func has_rating_board() -> bool:
	return _api != null and String(_boards.get("rating", "")) != ""


func show_rating() -> void:
	if not has_rating_board():
		return
	if signed_in:
		_sync_rating()
		_api.showLeaderboardForTimeSpan(String(_boards["rating"]), SPAN_ALL)
	else:
		_asked = true
		_api.signIn()


func _sync_rating() -> void:
	if not has_rating_board():
		return
	var r: Dictionary = state.call().get("race", {})
	var best := int(r.get("best", 0))
	if int(r.get("n", 0)) <= 0 or best <= _rating_sent:
		return
	_rating_sent = best
	_api.submitScore(String(_boards["rating"]), best)


## Прогресс сохранён на телефоне — открыть достижения и отправить в облако.
func progress_saved() -> void:
	if not signed_in:
		return
	_sync_achievements()
	_sync_week()
	_sync_rating()
	if _cloud_known:
		_wait = PUSH_DELAY
	else:
		_load()


func _on_auth(ok: bool) -> void:
	var was := signed_in
	signed_in = ok
	if not ok and _asked:
		sign_in_failed.emit()
	_asked = false
	if ok and not was:
		_sync_achievements()
		_sync_week()
		_sync_rating()
		_load()
	if ok != was:
		changed.emit()


func _load() -> void:
	var now := Time.get_ticks_msec()
	if _cloud_known or now - _load_at < RETRY_MS:
		return
	_load_at = now
	_api.loadGame(SLOT, false)


## json — "null", если облачного сохранения ещё нет. При ошибке сети сигнала не бывает.
func _on_loaded(json: String) -> void:
	_cloud_known = true
	var d = JSON.parse_string(json)
	if d is Dictionary and d.get("content") is Array:
		var bytes := PackedByteArray()
		for x in d["content"]:
			bytes.append(int(x) & 0xFF)
		var save = JSON.parse_string(bytes.get_string_from_utf8()) if not bytes.is_empty() else null
		if CloudMerge.valid(save):
			cloud_loaded.emit(save)
	_wait = 0.0


func _process(dt: float) -> void:
	if _wait < 0.0:
		return
	_wait -= dt
	if _wait <= 0.0:
		flush()


func flush() -> void:
	_wait = -1.0
	if not signed_in or not _cloud_known:
		return
	var s: Dictionary = state.call()
	var stars := 0
	for k in s["done"]:
		stars += int(s["done"][k])
	# если два телефона писали одновременно, Google оставит тот, где звёзд больше
	_api.saveGame(SLOT, "%d ★" % stars, JSON.stringify(s).to_utf8_buffer(), 0, stars)


func _sync_achievements() -> void:
	for k in Achievements.unlocked(state.call()):
		var id := String(_ids.get(k, ""))
		if id != "" and not _sent.has(k):
			_sent[k] = true
			_api.unlockAchievement(id)


func _notification(what: int) -> void:
	if _api == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED and _wait >= 0.0:
		flush()  # игру свернули — не ждать паузу
	elif what == NOTIFICATION_APPLICATION_RESUMED and not _asked:
		if signed_in:
			# пока игра была свёрнута, другой телефон мог записать новее: сначала прочитать, потом писать
			_cloud_known = false
			_load_at = -RETRY_MS
			_load()
		else:
			_api.isAuthenticated()  # мог войти в приложении Play Games
