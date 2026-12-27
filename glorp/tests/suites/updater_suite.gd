extends RefCounted
## Updater contra un servidor HTTP propio en 127.0.0.1: nunca sale a internet ni toca la instalación.

const UPDATER: GDScript = preload("res://src/core/update/updater.gd")
const SETTINGS_PATH: String = "user://settings.cfg"
const STAGING: String = "user://prueba_actualizacion"

enum S { IDLE, CHECKING, UP_TO_DATE, AVAILABLE, DOWNLOADING, READY, INSTALLING, FAILED }


## Servidor mínimo: una respuesta por conexión, atendido en cada fotograma.
class Server:
	extends RefCounted
	var tcp := TCPServer.new()
	var base: String = ""
	## ruta -> {"code", "headers", "body", "length" (Content-Length falso), "hold" (se calla sin cerrar)}
	var routes: Dictionary = {}
	## Peticiones recibidas enteras, en orden.
	var seen: Array[String] = []
	var _open: Array[Dictionary] = []

	func start() -> bool:
		var ok: bool = tcp.listen(0, "127.0.0.1") == OK
		base = "http://127.0.0.1:%d" % tcp.get_local_port()
		return ok

	func hits(path: String) -> int:
		return seen.filter(func(r: String) -> bool: return r.begins_with("GET %s " % path)).size()

	func pump() -> void:
		while tcp.is_connection_available():
			_open.append({"peer": tcp.take_connection(), "in": "", "out": PackedByteArray(), "at": -1, "hold": false})
		for c: Dictionary in _open.duplicate():
			var peer: StreamPeerTCP = c["peer"]
			peer.poll()
			if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_open.erase(c)
				continue
			if int(c["at"]) < 0:
				if peer.get_available_bytes() > 0:
					c["in"] += peer.get_utf8_string(peer.get_available_bytes())
				if str(c["in"]).contains("\r\n\r\n"):
					_answer(c)
				continue
			var out: PackedByteArray = c["out"]
			if int(c["at"]) < out.size():
				var sent: Array = peer.put_partial_data(out.slice(int(c["at"]), int(c["at"]) + 262144))
				c["at"] += int(sent[1])
			elif not bool(c["hold"]):
				peer.disconnect_from_host()
				_open.erase(c)

	func _answer(c: Dictionary) -> void:
		seen.append(str(c["in"]))
		var path: String = str(c["in"]).get_slice(" ", 1)
		var r: Dictionary = routes.get(path, {"code": 404, "body": "{}".to_utf8_buffer()})
		var body: PackedByteArray = r.get("body", PackedByteArray())
		var head: String = "HTTP/1.1 %d X\r\nContent-Length: %d\r\nConnection: close\r\n" % [r.get("code", 200), r.get("length", body.size())]
		for h: String in r.get("headers", []):
			head += h + "\r\n"
		c["out"] = (head + "\r\n").to_utf8_buffer() + body
		c["hold"] = r.get("hold", false)
		c["at"] = 0


var _tree: SceneTree
var _check: Callable
var _srv: Server
var _file: PackedByteArray
var _name: String = ""
## Lo que hizo el desempaquetador falso, que corre en el hilo.
var _unpacks: Array[String] = []
var _unpack_ms: int = 0
var _unpack_error: String = ""


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_name = UPDATER.asset_name_for(OS.get_name(), Engine.get_architecture_name())
	_srv = Server.new()
	check.call(_srv.start(), "Servidor de prueba en marcha")
	check.call(_name != "", "Este sistema tiene archivo publicado")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_file.resize(3 * 1024 * 1024 + 17)
	for i: int in range(0, _file.size() - 4, 4):
		_file.encode_u32(i, rng.randi())
	_srv.routes["/f"] = {"body": _file}

	# Restos de una prueba anterior interrumpida.
	UPDATER._wipe(UPDATER.DOWNLOAD_DIR)
	UPDATER._wipe(STAGING)

	_test_versions()
	_test_cleaning()
	_test_autoload()
	_test_settings()
	# Lo anterior es un solo fotograma larguísimo: que no cuente como espera de la primera consulta.
	await tree.process_frame
	await tree.process_frame
	await _test_check()
	await _test_bad_answers()
	await _test_download()
	await _test_download_failures()
	await _test_cancel()
	await _test_exit()
	await _test_install()
	_srv.tcp.stop()
	check.call(_parts().is_empty(), "No quedan descargas a medias: %s" % str(_parts()))
	check.call(not DirAccess.dir_exists_absolute(STAGING), "No queda nada desempaquetado")


# --- Ayudas -------------------------------------------------------------------------

func _new_updater(current: String = "0.2.0") -> Node:
	var u: Node = UPDATER.new()
	u.set("api_url", _srv.base + "/api")
	u.set("any_host", true)
	u.set("version_override", current)
	u.set("staging", STAGING)
	u.set("unpacker", _fake_unpack)
	u.set("replace_check", func() -> bool: return true)
	u.set("launcher", func(_dir: String) -> String: return "sin permiso para probar")
	u.set("quitter", func() -> void: pass)
	_tree.root.add_child(u)
	return u


func _fake_unpack(archive: String, into: String) -> String:
	_unpacks.append(archive)
	DirAccess.make_dir_recursive_absolute(into.path_join("GLORP"))
	var f: FileAccess = FileAccess.open(into.path_join("GLORP/juego.txt"), FileAccess.WRITE)
	f.store_string("nuevo")
	f.close()
	OS.delay_msec(_unpack_ms)
	return _unpack_error


func _release(tag: Variant = "v0.10.0") -> Dictionary:
	return {
		"tag_name": tag, "draft": false, "prerelease": false, "published_at": "2026-12-27T01:02:03Z",
		"html_url": "https://github.com/gato-07/glorp-arpg/releases/tag/v0.10.0", "body": "## Hola\r\n- cosa",
		"assets": [
			{"name": "otro.txt", "size": 3, "browser_download_url": _srv.base + "/otro"},
			_asset(),
		],
	}


func _asset() -> Dictionary:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(_file)
	return {"name": _name, "state": "uploaded", "size": _file.size(), "browser_download_url": _srv.base + "/f",
			"digest": "sha256:" + ctx.finish().hex_encode()}


func _serve(release: Variant, code: int = 200) -> void:
	_srv.routes["/api"] = {"code": code, "body": JSON.stringify(release).to_utf8_buffer()}


## Atiende el servidor hasta que se cumpla `done` o pase el plazo.
func _wait(done: Callable, seconds: float = 10.0) -> bool:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		_srv.pump()
		if bool(done.call()):
			return true
		await _tree.process_frame
	return false


func _settle(u: Node, busy: int) -> int:
	await _wait(func() -> bool: return int(u.get("state")) != busy)
	return int(u.get("state"))


func _checked(u: Node, manual: bool = true) -> int:
	u.call("check", manual)
	return await _settle(u, S.CHECKING)


## Un Updater con la versión nueva ya encontrada.
func _available(change: Callable = Callable()) -> Node:
	var r: Dictionary = _release()
	if change.is_valid():
		change.call((r["assets"] as Array)[1])
	_serve(r)
	var u: Node = _new_updater()
	_check.call(await _checked(u) == S.AVAILABLE, "Encuentra la versión nueva")
	return u


func _downloaded(u: Node) -> int:
	u.call("download")
	return await _settle(u, S.DOWNLOADING)


func _parts() -> PackedStringArray:
	var dir: String = UPDATER.DOWNLOAD_DIR
	return DirAccess.get_files_at(dir) if DirAccess.dir_exists_absolute(dir) else PackedStringArray()


# --- Pruebas ------------------------------------------------------------------------

func _test_versions() -> void:
	for c: Array in [["0.10.0", "0.9.3", true], ["v0.2.1", "0.2.0", true], ["1.0", "0.9.9", true], ["0.2.0.1", "0.2.0", true],
			["v0.2.0", "0.2.0", false], ["0.2", "0.2.0", false], ["0.1.9", "0.2.0", false], ["0.9.3", "0.10.0", false],
			["", "0.2.0", false], ["v", "0.2.0", false], ["v9.0.0-beta", "0.2.0", false], ["nightly", "0.2.0", false],
			["9..1", "0.2.0", false], ["-9.0.0", "0.2.0", false], ["9.0.0\n", "0.2.0", false], ["99999999999999999999.0", "0.2.0", false],
			["9.0.0", "rara", false]]:
		_check.call(UPDATER.is_newer(c[0], c[1]) == bool(c[2]), "%s más nueva que %s: %s" % [str(c[0]).c_escape(), c[1], c[2]])
	_check.call(UPDATER.asset_name_for("Windows", "x86_64") == "GLORP-windows.zip", "Archivo de Windows")
	_check.call(UPDATER.asset_name_for("Linux", "x86_64") == "GLORP-linux.tar.gz", "Archivo de Linux")
	_check.call(UPDATER.asset_name_for("Linux", "arm64") == "" and UPDATER.asset_name_for("macOS", "x86_64") == "", "Sin archivo para otros")


func _test_cleaning() -> void:
	var s: String = UPDATER.clean_notes("a\r\nb\u0007\u001b[1m\tc\u202Ed\rñ")
	_check.call(s == "a\nb[1m cd\nñ", "Notas saneadas: %s" % s.c_escape())
	_check.call(UPDATER.clean_notes("x".repeat(50000)).length() == 4000, "Notas recortadas a 4000")
	_check.call(UPDATER.clean_notes(null) == "" and UPDATER.clean_notes([1]) == "", "Notas de otro tipo -> vacías")
	for bad: String in ["http://github.com/a", "https://github.com.malo.es/a", "https://malo.es/github.com/a",
			"https://github.com@malo.es/a", "https://github.com/a b", "https://github.com/a\nb", "file:///c:/a", ""]:
		_check.call(not UPDATER._is_github_url(bad), "Dirección rechazada: %s" % bad.c_escape())
	_check.call(UPDATER._is_github_url("https://github.com/gato-07/glorp-arpg/releases/download/v0.1.1/GLORP-windows.zip"), "Dirección de GitHub aceptada")
	for bad: Variant in [null, 5, "", "abc", "md5:" + "a".repeat(64), "sha256:" + "a".repeat(63), "sha256:" + "g".repeat(64)]:
		_check.call(UPDATER._clean_digest(bad) == "", "Digest rechazado: %s" % str(bad))
	for bad: Variant in [null, "12", true, 0.0, -5.0, 1.5, INF, NAN, 1e15]:
		_check.call(UPDATER._clean_size(bad) == 0, "Tamaño rechazado: %s" % str(bad))


func _test_autoload() -> void:
	var u: Node = _tree.root.get_node("Updater")
	_check.call(int(u.get("state")) == S.IDLE and not bool(u.call("has_update")), "El autoload no busca solo en las pruebas")
	_check.call(u.process_mode == Node.PROCESS_MODE_ALWAYS, "Funciona con el juego en pausa")
	var done: bool = OS.get_cmdline_user_args().has(UpdateInstaller.DONE_ARG)
	_check.call(str(u.call("just_updated")) == (str(u.call("current_version")) if done else ""), "just_updated según el argumento")
	u.call("download")
	u.call("cancel")
	u.call("install")
	_check.call(int(u.get("state")) == S.IDLE, "Sin versión nueva no descarga ni instala")


func _test_settings() -> void:
	var had: bool = FileAccess.file_exists(SETTINGS_PATH)
	var backup: PackedByteArray = FileAccess.get_file_as_bytes(SETTINGS_PATH) if had else PackedByteArray()
	var sm: Node = _tree.root.get_node("SoundManager")
	var cfg := ConfigFile.new()
	cfg.set_value("otra", "clave", 42)
	cfg.save(SETTINGS_PATH)
	sm.call("save_settings")
	var u: Node = _new_updater()
	_check.call(bool(u.call("auto_check")), "Buscar al arrancar viene encendido")
	u.call("set_auto_check", false)
	_check.call(not bool(u.call("auto_check")), "Se apaga")
	sm.call("save_settings")
	cfg = ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	_check.call(cfg.get_value("otra", "clave", 0) == 42 and cfg.has_section_key("audio", "muted") \
			and cfg.get_value("update", "auto_check", true) == false, "SoundManager y Updater conservan lo del otro")
	u.free()
	u = _new_updater()
	_check.call(not bool(u.call("auto_check")), "El ajuste sobrevive al reinicio")
	u.free()
	cfg.set_value("update", "auto_check", "quizá")
	cfg.save(SETTINGS_PATH)
	u = _new_updater()
	_check.call(bool(u.call("auto_check")), "Un ajuste ilegible cuenta como encendido")
	u.free()
	if had:
		var f: FileAccess = FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
		f.close()
	else:
		DirAccess.remove_absolute(SETTINGS_PATH)


func _test_check() -> void:
	var u: Node = await _available()
	var l: Dictionary = u.call("latest")
	_check.call(l == {"version": "0.10.0", "notes": "## Hola\n- cosa", "size": _file.size(), "date": "2026-12-27",
			"page": "https://github.com/gato-07/glorp-arpg/releases/tag/v0.10.0"}, "Datos de la versión: %s" % str(l))
	_check.call(bool(u.call("can_install")) and bool(u.call("has_update")), "Se puede instalar")
	var req: String = _srv.seen[-1].to_lower()
	_check.call(req.contains("user-agent: glorp\r\n") and req.contains("accept: application/vnd.github+json"), "Cabeceras de la consulta")
	_check.call(req.count("user-agent") == 1 and not req.contains("windows"), "La consulta no cuenta nada del equipo")

	var before: int = _srv.hits("/api")
	u.call("check")
	u.call("check")
	await _settle(u, S.CHECKING)
	_check.call(_srv.hits("/api") == before + 1, "Doble check, una sola consulta")

	# Fallos con una versión ya conocida: no se olvida.
	_serve({}, 500)
	_check.call(await _checked(u) == S.FAILED and bool(u.call("has_update")), "Un fallo no olvida la versión nueva")
	_check.call(await _checked(u, false) == S.AVAILABLE and str(u.call("error_text")) == "", "El fallo automático no molesta")
	_serve(_release("v0.2.0"))
	_check.call(await _checked(u) == S.UP_TO_DATE and not bool(u.call("has_update")) and (u.call("latest") as Dictionary).is_empty(), "Misma versión")
	u.free()

	var pre: Dictionary = _release()
	pre["prerelease"] = true
	var draft: Dictionary = _release()
	draft["draft"] = true
	var other_only: Dictionary = _release()
	(other_only["assets"] as Array).remove_at(1)
	var uploading: Dictionary = _release()
	uploading["assets"][1]["state"] = "starter"
	for c: Array in [["anterior", _release("v0.1.9")], ["preliminar", pre], ["borrador", draft], ["etiqueta rara", _release("nightly")],
			["sin archivo de este sistema", other_only], ["archivo aún subiéndose", uploading]]:
		_serve(c[1])
		u = _new_updater()
		_check.call(await _checked(u) == S.UP_TO_DATE and not bool(u.call("has_update")), "No se ofrece: %s" % c[0])
		u.free()

	# Sin permitir otros servidores, un archivo que no esté en github.com es como si no existiera.
	_serve(_release())
	u = _new_updater()
	u.set("any_host", false)
	_check.call(await _checked(u) == S.UP_TO_DATE, "Descarga fuera de github.com rechazada")
	u.free()

	_srv.routes["/viejo"] = {"code": 301, "headers": ["Location: %s/api" % _srv.base]}
	u = _new_updater()
	u.set("api_url", _srv.base + "/viejo")
	_check.call(await _checked(u) == S.AVAILABLE, "Consulta con redirección")
	u.free()

	u = await _available(func(a: Dictionary) -> void: a.erase("digest"))
	_check.call(not bool(u.call("can_install")), "Sin digest se ofrece, pero no se instala")
	u.call("download")
	_check.call(int(u.get("state")) == S.FAILED and str(u.call("error_text")) != "", "download() sin digest explica el motivo")
	u.free()
	u = await _available(func(a: Dictionary) -> void: a["size"] = "mucho")
	_check.call(not bool(u.call("can_install")) and int((u.call("latest") as Dictionary)["size"]) == 0, "Tamaño de tipo incorrecto")
	u.free()
	u = _new_updater()
	u.set("replace_check", func() -> bool: return false)
	await _checked(u)
	_check.call(bool(u.call("has_update")) and not bool(u.call("can_install")), "Carpeta sin permiso: solo la página")
	u.free()


func _test_bad_answers() -> void:
	var texts: Dictionary = {}
	for code: int in [403, 429, 500]:
		_serve({"message": "no"}, code)
		var u: Node = _new_updater()
		_check.call(await _checked(u) == S.FAILED and str(u.call("error_text")) != "", "Código %d -> FAILED" % code)
		texts[code] = str(u.call("error_text"))
		_check.call(await _checked(u, false) == S.IDLE and str(u.call("error_text")) == "", "Código %d al arrancar -> IDLE" % code)
		u.free()
	_check.call(texts[403] == texts[429] and texts[403] != texts[500], "El límite de consultas tiene su mensaje")

	_serve({}, 404)
	var n: Node = _new_updater()
	_check.call(await _checked(n) == S.UP_TO_DATE, "404: aún no hay versiones")
	n.free()

	var wrong: Array = ["{\"tag_name\": ", "", "[]", "null", "7", "<html></html>", "{}"]
	for change: Array in [["tag_name", 5], ["tag_name", null], ["draft", "no"], ["prerelease", 1], ["assets", {}], ["assets", null]]:
		var r: Dictionary = _release()
		r[change[0]] = change[1]
		wrong.append(JSON.stringify(r))
	for text: String in wrong:
		_srv.routes["/api"] = {"body": text.to_utf8_buffer()}
		var u: Node = _new_updater()
		_check.call(await _checked(u) == S.FAILED, "Respuesta basura -> FAILED: %s" % text.left(50))
		u.free()
	_srv.routes["/api"] = {"body": "a".repeat(1100000).to_utf8_buffer()}
	n = _new_updater()
	_check.call(await _checked(n) == S.FAILED, "Respuesta enorme rechazada")
	n.free()

	var odd: Dictionary = _release()
	odd.merge({"body": 9, "published_at": [], "html_url": "https://malo.es/x"}, true)
	(odd["assets"] as Array).insert(0, "texto")
	(odd["assets"] as Array).insert(0, {"name": {}, "browser_download_url": 3})
	(odd["assets"] as Array).insert(0, {"name": _name, "browser_download_url": 3})
	_serve(odd)
	n = _new_updater()
	_check.call(await _checked(n) == S.AVAILABLE, "Campos secundarios de otro tipo no estorban")
	var l: Dictionary = n.call("latest")
	_check.call(l.get("notes") == "" and l.get("date") == "" and str(l.get("page")).begins_with("https://github.com/"), "Quedan con valores seguros")
	n.free()

	# Un puerto donde no escucha nadie.
	var closed := TCPServer.new()
	closed.listen(0, "127.0.0.1")
	var port: int = closed.get_local_port()
	closed.stop()
	n = _new_updater()
	n.set("api_url", "http://127.0.0.1:%d/api" % port)
	n.set("check_seconds", 3.0)
	_check.call(await _checked(n) == S.FAILED and str(n.call("error_text")).contains("conexión"), "Sin conexión: %s" % n.call("error_text"))
	n.free()

	# El jugador pulsa «Buscar» durante la búsqueda del arranque.
	_serve({}, 500)
	n = _new_updater()
	n.call("check", false)
	n.call("check", true)
	_check.call(await _settle(n, S.CHECKING) == S.FAILED, "Pulsar durante la búsqueda automática sí avisa del fallo")
	n.free()


func _test_download() -> void:
	_srv.routes["/salto"] = {"code": 302, "headers": ["Location: %s/f" % _srv.base]}
	var u: Node = await _available(func(a: Dictionary) -> void: a["browser_download_url"] = _srv.base + "/salto")
	_unpacks.clear()
	_unpack_ms = 600
	var emits: Array[int] = [0]
	u.connect("changed", func() -> void: emits[0] += 1)
	var before: int = _srv.hits("/salto")
	u.call("download")
	u.call("download")
	u.call("check")
	_check.call(int(u.get("state")) == S.DOWNLOADING, "Descargando")
	var last: float = 0.0
	var ordered: bool = true
	var frames: int = 0
	var worst: int = 0
	var tick: int = Time.get_ticks_msec()
	while int(u.get("state")) == S.DOWNLOADING and Time.get_ticks_msec() - tick < 10000:
		var t: int = Time.get_ticks_msec()
		_srv.pump()
		await _tree.process_frame
		worst = maxi(worst, Time.get_ticks_msec() - t)
		frames += 1
		var p: float = float(u.call("progress"))
		if int(u.get("state")) == S.DOWNLOADING:
			ordered = ordered and p >= last and p <= 1.0
			last = p
	_check.call(int(u.get("state")) == S.READY and str(u.call("error_text")) == "", "Descarga con redirección -> READY (%s)" % u.call("error_text"))
	_check.call(ordered and last == 1.0 and float(u.call("progress")) == 1.0, "El progreso solo sube, hasta 1")
	_check.call(worst < 300 and frames > 10, "El juego no se congela al comprobar y desempaquetar (peor fotograma %d ms, %d fotogramas)" % [worst, frames])
	_check.call(emits[0] < 20, "changed no se emite en cada fotograma (%d de %d)" % [emits[0], frames])
	_check.call(_srv.hits("/salto") == before + 1 and _unpacks.size() == 1, "Doble download, una sola descarga")
	_check.call(FileAccess.file_exists(STAGING + "/GLORP/juego.txt") and _parts().is_empty(), "Desempaquetado y sin .part")
	u.call("check")
	u.call("cancel")
	_check.call(int(u.get("state")) == S.READY, "READY no se pierde por buscar o cancelar")
	_unpack_ms = 0
	u.free()
	UPDATER._wipe(STAGING)


func _test_download_failures() -> void:
	var u: Node = await _available()
	_unpacks.clear()
	var broken: PackedByteArray = _file.duplicate()
	broken[100] = broken[100] ^ 1
	for c: Array in [
		["cortado", {"body": _file.slice(0, 100000), "length": _file.size()}],
		["más corto", {"body": _file.slice(0, 100000)}],
		["más largo", {"body": _file + _file}],
		["sha256 erróneo", {"body": broken}],
		["404", {"code": 404, "body": "nada".to_utf8_buffer()}],
		["403", {"code": 403}],
		["500", {"code": 500, "body": _file}],
	]:
		_srv.routes["/f"] = c[1]
		_check.call(await _downloaded(u) == S.FAILED and str(u.call("error_text")) != "", "Archivo %s -> FAILED: %s" % [c[0], u.call("error_text")])
		_check.call(_parts().is_empty() and bool(u.call("has_update")), "Archivo %s: borrado y se puede reintentar" % c[0])
	_check.call(_unpacks.is_empty(), "Nada sin comprobar llega a desempaquetarse")

	_srv.routes["/f"] = {"body": _file.slice(0, 100000), "length": _file.size(), "hold": true}
	u.set("stall_seconds", 0.5)
	_check.call(await _downloaded(u) == S.FAILED and _parts().is_empty(), "Servidor callado: se corta sola")
	u.set("stall_seconds", 30.0)

	_srv.routes["/f"] = {"body": _file}
	_unpack_error = "No cabe"
	_check.call(await _downloaded(u) == S.FAILED and str(u.call("error_text")) == "No cabe", "Fallo al desempaquetar con su motivo")
	_check.call(_parts().is_empty() and not DirAccess.dir_exists_absolute(STAGING), "Fallo al desempaquetar: todo borrado")
	_unpack_error = ""
	_check.call(await _downloaded(u) == S.READY and str(u.call("error_text")) == "", "Reintento tras fallo -> READY")
	u.free()
	UPDATER._wipe(STAGING)


func _test_cancel() -> void:
	var u: Node = await _available()
	_srv.routes["/f"] = {"body": _file.slice(0, 500000), "length": _file.size(), "hold": true}
	u.call("download")
	u.call("cancel")
	_check.call(int(u.get("state")) == S.AVAILABLE, "Cancelar nada más empezar")
	u.call("download")
	await _wait(func() -> bool: return float(u.call("progress")) > 0.0)
	var t: int = Time.get_ticks_msec()
	u.call("cancel")
	_check.call(Time.get_ticks_msec() - t < 200 and int(u.get("state")) == S.AVAILABLE, "Cancelar a mitad de la descarga")
	_check.call(_parts().is_empty() and float(u.call("progress")) == 0.0, "Cancelar borra lo descargado")

	# Cancelar mientras desempaqueta y volver a descargar antes de que acabe ese hilo.
	_srv.routes["/f"] = {"body": _file}
	_unpacks.clear()
	_unpack_ms = 700
	u.call("download")
	await _wait(func() -> bool: return _unpacks.size() == 1)
	t = Time.get_ticks_msec()
	u.call("cancel")
	_check.call(Time.get_ticks_msec() - t < 200 and int(u.get("state")) == S.AVAILABLE, "Cancelar al desempaquetar no espera")
	_unpack_ms = 0
	_check.call(await _downloaded(u) == S.READY and _unpacks.size() == 2, "Otra descarga espera su turno y termina")
	_check.call(FileAccess.file_exists(STAGING + "/GLORP/juego.txt") and _parts().is_empty(), "La cancelada no borra lo de la segunda")
	u.free()
	UPDATER._wipe(STAGING)

	u = await _available()
	_unpack_ms = 300
	_unpacks.clear()
	u.call("download")
	await _wait(func() -> bool: return _unpacks.size() == 1)
	u.call("cancel")
	await _wait(func() -> bool: return u.get("_thread") == null)
	_check.call(u.get("_thread") == null and int(u.get("state")) == S.AVAILABLE, "El hilo cancelado se recoge")
	_check.call(_parts().is_empty() and not DirAccess.dir_exists_absolute(STAGING), "Cancelar borra lo desempaquetado")
	_unpack_ms = 0
	u.free()


func _test_exit() -> void:
	var u: Node = await _available()
	u.call("check")
	u.free()
	u = await _available()
	_srv.routes["/f"] = {"body": _file.slice(0, 500000), "length": _file.size(), "hold": true}
	u.call("download")
	await _wait(func() -> bool: return float(u.call("progress")) > 0.0)
	var t: int = Time.get_ticks_msec()
	u.free()
	_check.call(Time.get_ticks_msec() - t < 300 and _parts().is_empty(), "Salir a mitad de la descarga")
	_srv.routes["/f"] = {"body": _file}
	u = await _available()
	_unpacks.clear()
	_unpack_ms = 400
	u.call("download")
	await _wait(func() -> bool: return _unpacks.size() == 1)
	t = Time.get_ticks_msec()
	u.free()
	_check.call(Time.get_ticks_msec() - t < 1000 and _parts().is_empty() and not DirAccess.dir_exists_absolute(STAGING), "Salir al desempaquetar")
	_unpack_ms = 0


func _test_install() -> void:
	var u: Node = await _available()
	var log: Array[String] = []
	u.set("quitter", func() -> void: log.append("salir"))
	u.call("install")
	_check.call(int(u.get("state")) == S.AVAILABLE, "install() solo desde READY")
	await _downloaded(u)
	u.call("install")
	_check.call(int(u.get("state")) == S.FAILED and str(u.call("error_text")).contains("permiso") and log.is_empty(), "Si no arranca la copia nueva, el juego sigue abierto")
	_check.call(await _downloaded(u) == S.READY, "Se puede volver a intentar")

	var saves: Node = _tree.root.get_node("SaveManager")
	var net: Node = _tree.root.get_node("Net")
	var old_dir: String = saves.get("save_dir")
	saves.set("save_dir", "user://prueba_guardados")
	saves.set("current_id", "prueba")
	net.set("open_to_network", false)
	net.call("host_room", "Prueba")
	_check.call(bool(net.call("is_online")), "Sala abierta para la prueba")
	u.set("launcher", func(dir: String) -> String:
		log.append("%s sala=%s guardado=%s estado=%d" % [dir, net.call("is_online"),
				FileAccess.file_exists("user://prueba_guardados/prueba.json"), u.get("state")])
		return "")
	u.call("install")
	_check.call(log == ["%s sala=false guardado=true estado=%d" % [STAGING, S.INSTALLING], "salir"], "Sale de la sala, guarda, lanza y cierra: %s" % str(log))
	u.call("install")
	u.call("cancel")
	u.call("check")
	_check.call(log.size() == 2 and int(u.get("state")) == S.INSTALLING, "Instalando no admite nada más")
	saves.call("release_current")
	saves.set("save_dir", old_dir)
	net.set("open_to_network", true)
	UPDATER._wipe("user://prueba_guardados")
	u.free()
	UPDATER._wipe(STAGING)
