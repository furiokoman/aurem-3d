class_name ApkUpdate
extends Node
## Hält die App auf Android aktuell. Kind des Autoloads "Updater", dieselben
## Zustände und Funktionen wie SelfUpdate auf dem PC.
##
##   1. download() lädt die neue APK im Hintergrund nach user://update/ und
##      prüft die SHA-256-Summe. Im WLAN von selbst, bei mobilen Daten erst,
##      wenn jemand den Knopf drückt (`state` ASK).
##   2. install() öffnet die fertige APK mit dem Installer von Android. Der
##      fragt einmal nach und ersetzt die App, Spielstände bleiben.
##
## Ohne Nachfrage lässt Android keine App eine andere Fassung einspielen. Beim
## ersten Mal will es außerdem die Erlaubnis "Unbekannte Apps" für das Spiel,
## und manche Handys beenden es dabei. Deshalb bleibt die geprüfte Datei
## liegen: Der nächste Start findet sie und lädt nicht noch einmal.

const DIR := "user://update"

var state := SelfUpdate.State.IDLE

var _http: HTTPRequest
var _thread: Thread
var _build: Dictionary   # Eintrag "android" aus version.json


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.timeout = 1800.0
	add_child(_http)
	_http.request_completed.connect(_on_downloaded)


## Es gibt nichts Neues: Die Datei des letzten Updates kann weg.
func clean(keep := "") -> void:
	if state == SelfUpdate.State.LOADING or not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		if file != keep:
			DirAccess.remove_absolute(DIR.path_join(file))


func download(entry: Dictionary, asked := false) -> void:
	if state == SelfUpdate.State.LOADING or state == SelfUpdate.State.READY:
		return
	_build = entry
	clean(_apk().get_file())
	if FileAccess.file_exists(_apk()):
		state = SelfUpdate.State.LOADING
		_start_check(_apk())
		return
	if not asked and _metered():
		state = SelfUpdate.State.ASK
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	state = SelfUpdate.State.LOADING
	_http.download_file = _apk() + ".download"
	if _http.request(String(entry.get("url", ""))) != OK:
		state = SelfUpdate.State.IDLE


## Der Knopf bei mobilen Daten.
func download_now() -> void:
	download(_build, true)


## 0 bis 100
func percent() -> int:
	var size := int(_build.get("size", 0))
	return clampi(int(100.0 * _http.get_downloaded_bytes() / size), 0, 100) if size > 0 else 0


func megabytes() -> int:
	return ceili(int(_build.get("size", 0)) / 1000000.0)


## Godot reicht die Datei über seinen FileProvider an den Installer weiter.
func install() -> void:
	if not FileAccess.file_exists(_apk()) or OS.shell_open(ProjectSettings.globalize_path(_apk())) != OK:
		state = SelfUpdate.State.MANUAL


func open_download_page() -> void:
	OS.shell_open(String(_build.get("url", "")))


func _apk() -> String:
	return DIR.path_join("aurem3d-%s.apk" % String(_build.get("sha256", "")).left(16))


## Zahlt der Spieler für die Daten? Im Zweifel ja.
func _metered() -> bool:
	if not OS.has_feature("android"):
		return false
	var runtime = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	if runtime == null:
		return true
	var network = runtime.getApplicationContext().getSystemService("connectivity")
	return network == null or bool(network.isActiveNetworkMetered())


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN or result == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
		state = SelfUpdate.State.MANUAL   # Speicher voll
	elif result != HTTPRequest.RESULT_SUCCESS or code != 200:
		state = SelfUpdate.State.IDLE   # keine Verbindung: Updater versucht es später wieder
	else:
		_start_check(_apk() + ".download")


func _start_check(path: String) -> void:
	_thread = Thread.new()
	_thread.start(_check.bind(path, _apk(), String(_build.get("sha256", ""))))


## (Thread) Nur eine vollständige, unveränderte Datei bekommt den Namen .apk.
func _check(path: String, apk: String, sha256: String) -> void:
	var good := sha256 != "" and FileAccess.get_sha256(path) == sha256
	if good and path != apk:
		good = DirAccess.rename_absolute(path, apk) == OK
	if not good:
		DirAccess.remove_absolute(path)
	_finish.call_deferred(SelfUpdate.State.READY if good else SelfUpdate.State.IDLE)


func _finish(new_state: SelfUpdate.State) -> void:
	_thread.wait_to_finish()
	_thread = null
	state = new_state


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _thread:
		_thread.wait_to_finish()
