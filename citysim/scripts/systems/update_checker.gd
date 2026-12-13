class_name UpdateChecker
extends Node
## Looks on the GitHub release page for a newer build of the game a few
## seconds after start (and when asked from Settings). On Windows it can
## download the installer and run it silently: the installer replaces the
## game and opens it again. On Android it opens the APK link (Android asks
## the player to confirm the install). Any failure (no internet, rate
## limit) is silent.

signal found(info: Dictionary)          # {"platform", "commit", "url"}
signal checked(newer: bool, error: String)
signal progress(fraction: float)

const RELEASE_API := "https://api.github.com/repos/hasanali6/hasanali6.github.io/releases/tags/citysim-latest"
const SETTINGS_PATH := "user://settings.cfg"

var local_commit: String = ""
var latest: Dictionary = {}
var _http: HTTPRequest
var _download: HTTPRequest
var _busy: bool = false


func _ready() -> void:
	local_commit = str(GameData.value("build/commit"))
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	_http.request_completed.connect(_on_release)
	if auto_enabled() and local_commit != "dev":
		get_tree().create_timer(5.0).timeout.connect(check)


static func platform() -> String:
	return "windows" if OS.get_name() == "Windows" else "android"


static func auto_enabled() -> bool:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	return bool(cfg.get_value("update", "auto", true))


static func set_auto(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("update", "auto", on)
	cfg.save(SETTINGS_PATH)


func check() -> void:
	if _busy:
		return
	_busy = true
	var err := _http.request(RELEASE_API, PackedStringArray(["User-Agent: CityLand-game", "Accept: application/vnd.github+json"]))
	if err != OK:
		_busy = false
		checked.emit(false, "request")


func _on_release(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		checked.emit(false, "http %d/%d" % [result, code])
		return
	var data: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not data is Dictionary:
		checked.emit(false, "json")
		return
	latest = data
	var plat := platform()
	var remote := UpdateRules.remote_commit(latest, plat)
	var newer := UpdateRules.is_newer(local_commit, remote)
	checked.emit(newer, "")
	if newer:
		var url := UpdateRules.asset_url(latest, UpdateRules.INSTALLER if plat == "windows" else UpdateRules.APK)
		if url != "":
			found.emit({"platform": plat, "commit": remote, "url": url})


## Windows: downloads the installer, saves the city and runs the installer
## silently (it reopens the game). Android: opens the APK download.
func install(info: Dictionary) -> void:
	if str(info.get("platform", "")) != "windows":
		OS.shell_open(str(info["url"]))
		return
	if _download != null:
		return
	DirAccess.make_dir_recursive_absolute("user://update")
	_download = HTTPRequest.new()
	_download.download_file = "user://update/CityLand-Kurulum.exe"
	_download.max_redirects = 10
	add_child(_download)
	_download.request_completed.connect(_on_installer)
	_download.request(str(info["url"]), PackedStringArray(["User-Agent: CityLand-game"]))
	set_process(true)


func _process(_delta: float) -> void:
	if _download == null:
		set_process(false)
		return
	var total := _download.get_body_size()
	if total > 0:
		progress.emit(float(_download.get_downloaded_bytes()) / float(total))


func _on_installer(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	var path := ProjectSettings.globalize_path("user://update/CityLand-Kurulum.exe")
	_download.queue_free()
	_download = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(path):
		checked.emit(false, "download %d/%d" % [result, code])
		return
	var save: Node = get_tree().current_scene.get_node_or_null("SaveSystem")
	if save != null:
		save.save_game()
	OS.create_process(path, PackedStringArray(["/S"]))
	get_tree().quit()
