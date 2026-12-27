extends Node
## Autoload Updater: busca la última versión publicada en GitHub, la descarga y la instala.
## No envía nada del jugador. Todo lo que llega de fuera se valida antes de usarse.

## Cambió el estado, el progreso o los datos de la versión nueva.
signal changed()

enum State { IDLE, CHECKING, UP_TO_DATE, AVAILABLE, DOWNLOADING, READY, INSTALLING, FAILED }

const RELEASES_PAGE: String = "https://github.com/gato-07/glorp-arpg/releases/latest"
const DOWNLOAD_DIR: String = "user://actualizacion_descarga"
const HEADERS: PackedStringArray = ["Accept: application/vnd.github+json", "User-Agent: GLORP"]
const MAX_JSON: int = 1024 * 1024
const MAX_SIZE: int = 1024 * 1024 * 1024
const MAX_NOTES: int = 4000
const DOWNLOAD_CHUNK: int = 1024 * 1024
const HASH_CHUNK: int = 1024 * 1024
const PROGRESS_EVERY: float = 0.2
const AUTO_CHECK_DELAY: float = 2.5
## Un .part más viejo es resto de un cierre inesperado; uno reciente puede ser de otra copia abierta del juego.
const STALE_PART_SECONDS: int = 6 * 3600

const TXT_OFFLINE: String = "No se pudo conectar con GitHub. Revisa tu conexión a internet."
const TXT_LIMIT: String = "GitHub recibió demasiadas consultas desde tu red. Prueba de nuevo en una hora."
const TXT_SERVER: String = "GitHub no está disponible ahora mismo (error %d). Prueba más tarde."
const TXT_GARBAGE: String = "GitHub dio una respuesta que no se entiende. Prueba más tarde."
const TXT_BY_HAND: String = "Esta copia no puede actualizarse sola. Descarga la versión nueva desde su página."
const TXT_CUT: String = "La descarga se cortó. Revisa tu conexión e inténtalo de nuevo."
const TXT_DISK: String = "No se pudo guardar la descarga. Comprueba que quede espacio en el disco."
const TXT_DAMAGED: String = "La descarga llegó dañada y se borró. Inténtalo de nuevo."


## Lo que comparte el hilo de comprobar y desempaquetar con el juego.
class Job:
	extends RefCounted
	var path: String = ""
	var size: int = 0
	var sha256: String = ""
	var into: String = ""
	var unpacker: Callable
	var error: String = ""
	## Lo pone el juego; el hilo lo mira entre trozo y trozo.
	var cancelled: bool = false


var state: int = State.IDLE

## Los tests cambian todo esto para no salir a internet ni tocar la instalación.
var api_url: String = "https://api.github.com/repos/gato-07/glorp-arpg/releases/latest"
var any_host: bool = false
var version_override: String = ""
var staging: String = UpdateInstaller.STAGING
var check_seconds: float = 15.0
var stall_seconds: float = 30.0
var unpacker: Callable = UpdateInstaller.unpack
var launcher: Callable = UpdateInstaller.launch
var replace_check: Callable = UpdateInstaller.can_replace
var quitter: Callable = _quit_game

var _latest: Dictionary = {}
## Archivo de este sistema: {"url": String, "size": int, "sha256": String}. size 0 o sha256 "" si no son válidos.
var _asset: Dictionary = {}
var _can_replace: bool = false
var _error: String = ""
var _manual: bool = false
var _auto_check: bool = true
var _just_updated: String = ""

var _request: HTTPRequest = null
var _part: String = ""
var _parts: int = 0
var _got: int = 0
var _stalled: float = 0.0
var _emit_left: float = 0.0
## Descarga completa a la espera de que acabe el hilo de otra anterior que se canceló.
var _verify_pending: bool = false
var _thread: Thread = null
var _job: Job = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if UpdateApplyScreen.wanted():
		add_child(UpdateApplyScreen.new())
		return
	if OS.get_cmdline_user_args().has(UpdateInstaller.DONE_ARG):
		_just_updated = current_version()
	_load_settings()
	UpdateInstaller.cleanup()
	_clean_downloads()
	if _auto_check and OS.has_feature("template") and DisplayServer.get_name() != "headless":
		get_tree().create_timer(AUTO_CHECK_DELAY).timeout.connect(_check_on_start)


func _exit_tree() -> void:
	_drop_request()
	_verify_pending = false
	if _thread != null:
		_job.cancelled = true
		_collect_thread()
	_delete_part()


func _process(delta: float) -> void:
	if _thread != null and not _thread.is_alive():
		var job: Job = _job
		_collect_thread()
		if not job.cancelled:
			_on_unpacked(job)
	if _verify_pending and _thread == null:
		_verify_pending = false
		_start_verify()
	if state == State.DOWNLOADING and _request != null:
		_watch_download(delta)
	if _thread == null and state != State.DOWNLOADING:
		set_process(false)


# --- Consulta ---------------------------------------------------------------------

## Versión de este juego, sin "v": "0.2.0".
func current_version() -> String:
	if version_override != "":
		return version_override
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## La versión nueva, o {} si no hay: {"version": String, "notes": String (Markdown de GitHub, una o varias
## líneas, ya saneado), "size": int (bytes), "date": String ("2026-12-27"), "page": String}
func latest() -> Dictionary:
	return _latest.duplicate()


## Hay una versión más nueva que esta (en cualquier estado posterior a AVAILABLE también).
func has_update() -> bool:
	return not _latest.is_empty()


## De 0 a 1 mientras descarga. Se queda en 1 mientras se comprueba y desempaqueta.
func progress() -> float:
	match state:
		State.DOWNLOADING:
			return clampf(float(_got) / maxf(1.0, float(_asset.get("size", 0))), 0.0, 1.0)
		State.READY, State.INSTALLING:
			return 1.0
	return 0.0


## Motivo del último fallo, listo para mostrar; "" si no lo hay.
func error_text() -> String:
	return _error


## False si este juego no puede sustituirse solo (se ejecuta desde el editor, carpeta sin permiso de
## escritura, sistema sin descarga): entonces la interfaz ofrece open_page().
func can_install() -> bool:
	return has_update() and _can_replace and str(_asset.get("url", "")) != "" \
			and int(_asset.get("size", 0)) > 0 and str(_asset.get("sha256", "")) != ""


## Versión recién instalada si este arranque viene de una actualización; "" si no. Vale para todo el arranque.
func just_updated() -> String:
	return _just_updated


## Abre en el navegador la página de la versión.
func open_page() -> void:
	OS.shell_open(str(_latest.get("page", RELEASES_PAGE)))


# --- Buscar -----------------------------------------------------------------------

## Busca si hay versión nueva. No hace nada si ya está buscando, descargando o instalando, ni con una
## versión lista para instalar.
## Con `manual` el fallo pasa a FAILED; sin él (al arrancar) vuelve a IDLE en silencio.
func check(manual: bool = true) -> void:
	if state == State.CHECKING:
		# Quien pulsa «Buscar» durante la búsqueda del arranque también quiere saber si falla.
		_manual = _manual or manual
		return
	if state in [State.DOWNLOADING, State.READY, State.INSTALLING]:
		return
	_manual = manual
	_request = _new_request()
	_request.timeout = check_seconds
	_request.body_size_limit = MAX_JSON
	_request.request_completed.connect(_on_checked)
	_set_state(State.CHECKING)
	if _request != null and _request.request(api_url, HEADERS) != OK:
		_drop_request()
		_check_failed(TXT_OFFLINE)


func _check_on_start() -> void:
	if state == State.IDLE and _auto_check:
		check(false)


func _on_checked(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_drop_request()
	if code == 404:
		_accept({}, {})
	elif code == 403 or code == 429:
		_check_failed(TXT_LIMIT)
	elif code >= 300:
		_check_failed(TXT_SERVER % code)
	elif result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
		_check_failed(TXT_GARBAGE)
	elif result != HTTPRequest.RESULT_SUCCESS:
		_check_failed(TXT_OFFLINE)
	else:
		_read_release(body.get_string_from_utf8())


func _check_failed(reason: String) -> void:
	if _manual:
		_fail(reason)
	else:
		_set_state(State.AVAILABLE if has_update() else State.IDLE)


func _accept(release: Dictionary, asset: Dictionary) -> void:
	_latest = release
	_asset = asset
	_can_replace = has_update() and bool(replace_check.call())
	if has_update() and not _manual:
		# Quien entró a jugar antes de acabar la búsqueda no ve el aviso de la portada.
		EventBus.toast_message.emit("Hay una versión nueva de GLORP (%s): actualiza desde el menú principal" % _latest["version"], Color("#6CD4FF"))
	_set_state(State.AVAILABLE if has_update() else State.UP_TO_DATE)


func _read_release(text: String) -> void:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		_check_failed(TXT_GARBAGE)
		return
	var d: Dictionary = json.data as Dictionary
	if not d.get("tag_name") is String or not d.get("draft", false) is bool \
			or not d.get("prerelease", false) is bool or not d.get("assets") is Array:
		_check_failed(TXT_GARBAGE)
		return
	var tag: String = d["tag_name"]
	var wanted: String = asset_name_for(OS.get_name(), Engine.get_architecture_name())
	var asset: Dictionary = _find_asset(d["assets"] as Array, wanted)
	# Sin el archivo de este sistema aún no hay nada que ofrecer. Los sistemas para los que no se
	# publica ninguno sí se enteran, para bajarla desde la página.
	if bool(d.get("draft", false)) or bool(d.get("prerelease", false)) or not is_newer(tag, current_version()) \
			or (wanted != "" and asset.is_empty()):
		_accept({}, {})
		return
	var page: Variant = d.get("html_url")
	_accept({
		"version": tag.trim_prefix("v"),
		"notes": clean_notes(d.get("body")),
		"size": int(asset.get("size", 0)),
		"date": _clean_date(d.get("published_at")),
		"page": str(page) if page is String and _is_github_url(page as String) else RELEASES_PAGE,
	}, asset)


func _find_asset(assets: Array, wanted: String) -> Dictionary:
	for raw: Variant in assets:
		if wanted == "" or not raw is Dictionary:
			continue
		var a: Dictionary = raw as Dictionary
		var url: Variant = a.get("browser_download_url")
		# str() antes de comparar: el campo puede traer cualquier tipo.
		if str(a.get("name")) != wanted or str(a.get("state", "uploaded")) != "uploaded" or not url is String:
			continue
		if not any_host and not _is_github_url(url as String):
			continue
		return {"url": url as String, "size": _clean_size(a.get("size")), "sha256": _clean_digest(a.get("digest"))}
	return {}


## Archivo que se publica para cada sistema; "" si para ese no hay.
static func asset_name_for(os_name: String, arch: String) -> String:
	if arch == "x86_64":
		if os_name == "Windows":
			return "GLORP-windows.zip"
		if os_name == "Linux":
			return "GLORP-linux.tar.gz"
	return ""


## Compara por partes numéricas ("0.10.0" > "0.9.3"). Una etiqueta que no sea una versión nunca es más nueva.
static func is_newer(candidate: String, than: String) -> bool:
	var a: PackedInt64Array = _version_parts(candidate)
	var b: PackedInt64Array = _version_parts(than)
	if a.is_empty() or b.is_empty():
		return false
	for i: int in a.size():
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


## Siempre cuatro partes, o vacío si no es una versión.
static func _version_parts(raw: String) -> PackedInt64Array:
	var out: PackedInt64Array = []
	if RegEx.create_from_string("\\Av?[0-9]{1,9}(\\.[0-9]{1,9}){0,3}\\z").search(raw) == null:
		return out
	for p: String in raw.trim_prefix("v").split("."):
		out.append(p.to_int())
	out.resize(4)
	return out


static func clean_notes(raw: Variant) -> String:
	if not raw is String:
		return ""
	var s: String = (raw as String).left(MAX_NOTES * 4).replace("\r\n", "\n").replace("\r", "\n").replace("\t", " ")
	# Controles menos el salto de línea, y las marcas invisibles que reordenan el texto.
	s = RegEx.create_from_string("[\\x{00}-\\x{09}\\x{0B}-\\x{1F}\\x{7F}-\\x{9F}\\x{200E}\\x{200F}\\x{2028}-\\x{202E}\\x{2066}-\\x{2069}\\x{FEFF}]") \
			.sub(s, "", true).strip_edges()
	return s if s.length() <= MAX_NOTES else s.left(MAX_NOTES - 1) + "…"


static func _clean_date(raw: Variant) -> String:
	if raw is String and RegEx.create_from_string("\\A[0-9]{4}-[0-9]{2}-[0-9]{2}(T|\\z)").search(raw as String) != null:
		return (raw as String).left(10)
	return ""


static func _clean_size(raw: Variant) -> int:
	if not (raw is float or raw is int):
		return 0
	var n: float = float(raw)
	return int(n) if n >= 1.0 and n <= float(MAX_SIZE) and n == floorf(n) else 0


static func _clean_digest(raw: Variant) -> String:
	if not raw is String:
		return ""
	var m: RegExMatch = RegEx.create_from_string("\\Asha256:([0-9a-fA-F]{64})\\z").search(raw as String)
	return m.get_string(1).to_lower() if m != null else ""


static func _is_github_url(url: String) -> bool:
	return RegEx.create_from_string("\\Ahttps://github\\.com/[A-Za-z0-9._~/%+-]+\\z").search(url) != null


# --- Descargar --------------------------------------------------------------------

## AVAILABLE o FAILED (con versión nueva conocida) -> DOWNLOADING -> READY, o FAILED.
func download() -> void:
	if not has_update() or not state in [State.AVAILABLE, State.FAILED]:
		return
	if not can_install():
		_fail(TXT_BY_HAND)
		return
	if DirAccess.make_dir_recursive_absolute(DOWNLOAD_DIR) != OK:
		_fail(TXT_DISK)
		return
	# Nombre propio por intento: el hilo de uno cancelado puede tener aún abierto el suyo.
	_parts += 1
	_part = "%s/%d-%d-%d.part" % [DOWNLOAD_DIR, OS.get_process_id(), get_instance_id(), _parts]
	_got = 0
	_stalled = 0.0
	_emit_left = PROGRESS_EVERY
	_request = _new_request()
	_request.accept_gzip = false
	_request.download_file = _part
	_request.body_size_limit = int(_asset["size"])
	_request.request_completed.connect(_on_downloaded)
	set_process(true)
	_set_state(State.DOWNLOADING)
	if _request != null and _request.request(str(_asset["url"]), PackedStringArray(["User-Agent: GLORP"])) != OK:
		_drop_request()
		_fail(TXT_CUT)


## Corta la descarga y vuelve a AVAILABLE.
func cancel() -> void:
	if state != State.DOWNLOADING:
		return
	_drop_request()
	_verify_pending = false
	if _thread != null:
		# No se espera aquí: _process lo recoge cuando acabe.
		_job.cancelled = true
	_delete_part()
	_set_state(State.AVAILABLE)


func _watch_download(delta: float) -> void:
	var got: int = _request.get_downloaded_bytes()
	_emit_left -= delta
	if got != _got:
		_got = got
		_stalled = 0.0
		if _emit_left <= 0.0:
			_emit_left = PROGRESS_EVERY
			changed.emit()
		return
	# Un fotograma larguísimo (equipo suspendido) no cuenta como silencio del servidor.
	_stalled += minf(delta, 1.0)
	if _stalled >= stall_seconds:
		_drop_request()
		_fail(TXT_CUT)


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_drop_request()
	if code == 403 or code == 429:
		_fail(TXT_LIMIT)
	elif code >= 300:
		_fail(TXT_SERVER % code)
	elif result in [HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR]:
		_fail(TXT_DISK)
	elif result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
		_fail(TXT_DAMAGED)
	elif result != HTTPRequest.RESULT_SUCCESS:
		_fail(TXT_CUT)
	else:
		_got = int(_asset["size"])
		_verify_pending = true
		changed.emit()


func _start_verify() -> void:
	_job = Job.new()
	_job.path = _part
	_job.size = int(_asset["size"])
	_job.sha256 = str(_asset["sha256"])
	_job.into = staging
	_job.unpacker = unpacker
	_thread = Thread.new()
	if _thread.start(_verify_and_unpack.bind(_job), Thread.PRIORITY_LOW) != OK:
		_thread = null
		_job = null
		_fail(TXT_DISK)


## En el hilo: no toca nada del juego, solo `job`. Borra el archivo descargado en cualquier caso.
static func _verify_and_unpack(job: Job) -> void:
	job.error = _verify(job)
	if job.error == "" and not job.cancelled:
		job.error = str(job.unpacker.call(job.path, job.into))
	DirAccess.remove_absolute(job.path)


static func _verify(job: Job) -> String:
	var f: FileAccess = FileAccess.open(job.path, FileAccess.READ)
	if f == null:
		return TXT_DISK
	if f.get_length() != job.size:
		return TXT_DAMAGED
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var left: int = job.size
	while left > 0 and not job.cancelled:
		var chunk: PackedByteArray = f.get_buffer(mini(left, HASH_CHUNK))
		if chunk.is_empty():
			return TXT_DAMAGED
		ctx.update(chunk)
		left -= chunk.size()
	var sum: String = ctx.finish().hex_encode()
	return "" if job.cancelled or sum == job.sha256 else TXT_DAMAGED


## Espera al hilo y, si lo suyo no sirve, borra lo que hubiera desempaquetado.
func _collect_thread() -> void:
	_thread.wait_to_finish()
	_thread = null
	if _job.cancelled or _job.error != "":
		_wipe(_job.into)
	_job = null


func _on_unpacked(job: Job) -> void:
	if job.error != "":
		_fail(job.error)
	else:
		_part = ""
		_set_state(State.READY)


# --- Instalar ---------------------------------------------------------------------

## READY -> INSTALLING: guarda la partida, lanza la copia nueva y cierra este juego.
func install() -> void:
	if state != State.READY:
		return
	_set_state(State.INSTALLING)
	# Primero la sala: al salir, un invitado recupera su propio mundo, que es el que se guarda.
	if Net.is_online() or Net.state == Net.State.CONNECTING:
		Net.leave_room()
	if SaveManager.has_current() and not SaveManager.save_current():
		_fail("No se pudo guardar la partida, así que no se instaló nada.")
		return
	var problem: String = str(launcher.call(staging))
	if problem != "":
		_fail(problem)
		return
	quitter.call()


func _quit_game() -> void:
	get_tree().quit()


# --- Ajustes ----------------------------------------------------------------------

## Buscar al arrancar (encendido de serie; se guarda en user://settings.cfg).
func auto_check() -> bool:
	return _auto_check


func set_auto_check(on: bool) -> void:
	_auto_check = on
	var cfg := ConfigFile.new()
	cfg.load(SoundManager.SETTINGS_PATH) # conserva las otras secciones; si no existe se crea
	cfg.set_value("update", "auto_check", on)
	if cfg.save(SoundManager.SETTINGS_PATH) != OK:
		push_warning("No se pudo guardar %s" % SoundManager.SETTINGS_PATH)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SoundManager.SETTINGS_PATH) == OK:
		var raw: Variant = cfg.get_value("update", "auto_check", true)
		_auto_check = raw as bool if raw is bool else true


# --- Interno ----------------------------------------------------------------------

func _set_state(to: int) -> void:
	state = to
	if to != State.FAILED:
		_error = ""
	changed.emit()


func _fail(reason: String) -> void:
	_delete_part()
	_error = reason
	_set_state(State.FAILED)


func _new_request() -> HTTPRequest:
	var r := HTTPRequest.new()
	# Sin use_threads: su hilo lee en modo bloqueante, así que cancelar o salir con el servidor callado
	# dejaría el juego colgado. A cambio, trozos grandes para no limitar la velocidad a un trozo pequeño por fotograma.
	r.download_chunk_size = DOWNLOAD_CHUNK
	add_child(r)
	return r


## Corta la petición en curso y suelta su archivo. Al liberar el nodo no puede llegar un aviso atrasado.
func _drop_request() -> void:
	if _request == null:
		return
	for c: Dictionary in _request.request_completed.get_connections():
		_request.request_completed.disconnect(c["callable"] as Callable)
	_request.cancel_request()
	_request.queue_free()
	_request = null


## Borra el .part, salvo que lo tenga el hilo: ese lo borra él.
func _delete_part() -> void:
	if _part != "" and (_job == null or _job.path != _part) and FileAccess.file_exists(_part):
		DirAccess.remove_absolute(_part)
	_part = ""


func _clean_downloads() -> void:
	if not DirAccess.dir_exists_absolute(DOWNLOAD_DIR):
		return
	var now: int = int(Time.get_unix_time_from_system())
	for f: String in DirAccess.get_files_at(DOWNLOAD_DIR):
		var path: String = DOWNLOAD_DIR.path_join(f)
		if f.ends_with(".part") and now - int(FileAccess.get_modified_time(path)) > STALE_PART_SECONDS:
			DirAccess.remove_absolute(path)


static func _wipe(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	dir.include_hidden = true
	for f: String in dir.get_files():
		dir.remove(f)
	for d: String in dir.get_directories():
		if dir.is_link(d):
			dir.remove(d)
		else:
			_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)
