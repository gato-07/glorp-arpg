extends RefCounted

# Instalar una versión: paquetes buenos y maliciosos, sustitución, fallos en cada paso y cortes de luz.
const ROOT: String = "user://test_update_install"

var _check: Callable
var _root: String
var _exe: String = "GLORP.exe" if OS.get_name() == "Windows" else "GLORP.x86_64"
var _ext: String = "." + _exe.get_extension()


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_root = ProjectSettings.globalize_path(ROOT)
	UpdateInstaller._wipe(_root, "", true)
	DirAccess.make_dir_recursive_absolute(_root)
	_packages()
	_bad_packages()
	_unpack_folder()
	_plain_apply()
	_bad_targets()
	_failures()
	_power_cuts()
	_old_leftovers()
	_locks()
	_cleaning()
	await _screen(tree)
	UpdateInstaller.probe = Callable()
	_check.call(UpdateInstaller._wipe(_root, "", true), "La suite recoge su carpeta")


# --- Paquetes ---

func _packages() -> void:
	var into: String = _root.path_join("out")
	var files: Dictionary = _release("2", 3000000)
	# Los .part: así se llama de verdad lo que descarga Updater
	for archive: String in [_zip("ok.zip", files), _targz("ok.tar.gz", _tar(files)), _targz("pax.tar.gz", _tar(files, true)), _zip("zip.part", files), _targz("tar.part", _tar(files))]:
		var err: String = UpdateInstaller.unpack(archive, into)
		_check.call(err == "", "%s se extrae: %s" % [archive.get_file(), err])
		var same: bool = DirAccess.get_files_at(into).size() == files.size()
		for n: String in files:
			same = same and FileAccess.get_file_as_bytes(into.path_join(n.get_file())) == files[n]
		_check.call(same, "%s deja los archivos idénticos" % archive.get_file())
		if OS.get_name() == "Linux":
			_check.call(FileAccess.get_unix_permissions(into.path_join(_exe)) == 493, "El ejecutable tiene permiso de ejecución")
	# Carpeta explícita y nombre partido en prefix + name, como hacen algunos tar
	var split: PackedByteArray = _entry("GLORP/", PackedByteArray(), "5")
	for n: String in files:
		split.append_array(_entry(n.get_file(), files[n], "0", "", "GLORP"))
	split.resize(split.size() + 1024)
	_check.call(UpdateInstaller.unpack(_targz("split.tar.gz", split), into) == "", "Tar con entrada de carpeta y prefix")


func _bad_packages() -> void:
	var into: String = _root.path_join("out")
	var good: Dictionary = _release("2")
	for bad: String in ["../fuera.txt", "GLORP/../fuera.txt", "GLORP/..\\fuera.txt", "/abs.txt", "C:/abs.txt", "GLORP/sub/a.txt",
			"GLORP/otro.dll", "GLORP/.txt", "GLORP/a:b.txt", "suelto.txt", "GLORP/glorp.PCK"]:
		var files: Dictionary = {bad: "x".to_utf8_buffer()}
		files.merge(good)
		_rejects(_zip("bad.zip", files), "zip con " + bad)
		_rejects(_targz("bad.tar.gz", _tar(files)), "tar con " + bad)
	_check.call(not FileAccess.file_exists(_root.path_join("fuera.txt")) and not FileAccess.file_exists("user://fuera.txt"), "Nada se escribe fuera")

	for type: String in ["1", "2", "3", "5", "6"]:
		var data: PackedByteArray = _entry("GLORP/LINK.txt", PackedByteArray(), type, "../../secreto")
		data.append_array(_tar(good))
		_rejects(_targz("link.tar.gz", data), "tar con entrada de tipo " + type)
	var linked: Dictionary = good.duplicate()
	linked["GLORP/LINK.txt"] = "../../secreto".to_utf8_buffer()
	var zip_path: String = _zip("link.zip", linked)
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(zip_path)
	var at: int = _find_last(raw, "GLORP/LINK.txt") - 46
	raw.encode_u32(at + 38, 0xA1FF << 16)
	_write(zip_path, raw)
	_rejects(zip_path, "zip con enlace")
	raw.encode_u32(at + 38, 0)
	raw.encode_u32(at + 24, 0x7FFFFFFF)
	_write(zip_path, raw)
	_rejects(zip_path, "zip que declara un archivo enorme")

	for skip: String in ["GLORP/GLORP.pck", "GLORP/" + _exe]:
		var files: Dictionary = good.duplicate()
		files.erase(skip)
		_rejects(_zip("bad.zip", files), "zip sin " + skip)
		_rejects(_targz("bad.tar.gz", _tar(files)), "tar sin " + skip)
		for content: String in ["", "esto no es lo que dice ser"]:
			files[skip] = content.to_utf8_buffer()
			_rejects(_zip("bad.zip", files), "zip con %s falso" % skip)
			_rejects(_targz("bad.tar.gz", _tar(files)), "tar con %s falso" % skip)
	var twice: PackedByteArray = _entry("GLORP/GLORP.pck", good["GLORP/GLORP.pck"])
	twice.append_array(_tar(good))
	_rejects(_targz("bad.tar.gz", twice), "tar con un archivo repetido")

	for path: String in [_zip("cut.zip", good), _targz("cut.tar.gz", _tar(good))]:
		var whole: PackedByteArray = FileAccess.get_file_as_bytes(path)
		for part: float in [0.0, 0.1, 0.5, 0.9]:
			_write(path, whole.slice(0, int(whole.size() * part)))
			_rejects(path, "%s cortado al %d %%" % [path.get_file(), int(part * 100.0)])
	var short: PackedByteArray = _tar(good)
	_rejects(_targz("cut.tar.gz", short.slice(0, short.size() - 1024 - 512)), "tar sin final")
	short[10] ^= 1
	_rejects(_targz("cut.tar.gz", short), "tar con la cabecera alterada")
	# Un byte cambiado dentro de los datos comprimidos del .pck
	var flip: PackedByteArray = FileAccess.get_file_as_bytes(_zip("flip.zip", good))
	flip[int(flip.size() * 0.4)] ^= 0x55
	_write(_root.path_join("flip.zip"), flip)
	_rejects(_root.path_join("flip.zip"), "zip con un byte cambiado")
	flip = FileAccess.get_file_as_bytes(_targz("flip.tar.gz", _tar(good)))
	flip[int(flip.size() * 0.4)] ^= 0x55
	_write(_root.path_join("flip.tar.gz"), flip)
	_rejects(_root.path_join("flip.tar.gz"), "tar.gz con un byte cambiado")
	_write(_root.path_join("raro.rar"), "x".to_utf8_buffer())
	_rejects(_root.path_join("raro.rar"), "formato desconocido")
	_rejects(_root.path_join("no_existe.zip"), "archivo que no existe")


func _rejects(archive: String, what: String) -> void:
	var into: String = _root.path_join("out")
	var err: String = UpdateInstaller.unpack(archive, into)
	_check.call(err != "" and DirAccess.get_files_at(into).is_empty(), "Se rechaza %s (%s)" % [what, err])


func _unpack_folder() -> void:
	var outside: String = _root.get_base_dir().get_base_dir().path_join("glorp_fuera")
	DirAccess.make_dir_recursive_absolute(outside)
	_write(outside.path_join("mio.txt"), "mío".to_utf8_buffer())
	var archive: String = _zip("ok.zip", _release("2"))
	for into: String in [outside, "user://", "user://../glorp_fuera", "res://", ""]:
		_check.call(UpdateInstaller.unpack(archive, into) != "", "No se extrae en «%s»" % into)
	_check.call(FileAccess.file_exists(outside.path_join("mio.txt")), "Una carpeta ajena no se vacía")
	# La descarga puede estar en la misma carpeta que se vacía, junto a restos y a un enlace
	var into: String = _root.path_join("dentro")
	DirAccess.make_dir_recursive_absolute(into.path_join("resto/sub"))
	_write(into.path_join("resto/sub/a.txt"), "a".to_utf8_buffer())
	if OS.get_name() == "Windows":
		OS.execute("cmd.exe", ["/c", "mklink", "/J", into.path_join("enlace").replace("/", "\\"), outside.replace("/", "\\")])
	else:
		DirAccess.open(into).create_link(outside, into.path_join("enlace"))
	_check.call(DirAccess.dir_exists_absolute(into.path_join("enlace")), "Hay un enlace a una carpeta ajena")
	var inside: String = into.path_join("bajada.zip")
	DirAccess.copy_absolute(archive, inside)
	_check.call(UpdateInstaller.unpack(inside, into) == "", "Se extrae aunque la descarga esté en la misma carpeta")
	_check.call(FileAccess.file_exists(inside) and DirAccess.get_directories_at(into).is_empty(), "Se vacía lo demás y se conserva la descarga")
	_check.call(FileAccess.file_exists(outside.path_join("mio.txt")), "Vaciar no sigue enlaces")
	DirAccess.remove_absolute(outside.path_join("mio.txt"))
	DirAccess.remove_absolute(outside)


# --- Sustitución ---

func _plain_apply() -> void:
	for base: String in ["GLORP", "Otro juego ñandú v0.2"]:
		var source: String = _source()
		var dest: String = _install("inst á b", base)
		var seen: Array[float] = []
		var err: String = UpdateInstaller.apply(source, dest, base, 1.0, func(v: float) -> void: seen.append(v))
		_check.call(err == "", "Se instala como «%s»: %s" % [base, err])
		_check.call(_version(dest, base) == "2222", "Todos los archivos son los nuevos")
		_check.call(_foreign_ok(dest), "Los archivos ajenos no cambian")
		_check.call(not seen.is_empty() and is_equal_approx(seen[-1], 1.0), "El progreso llega al final")
		_check.call(_leftovers(dest, UpdateInstaller.NEW_SUFFIX) == 0, "No quedan archivos .glorp-nuevo")
		if base != "GLORP":
			_check.call(not FileAccess.file_exists(dest.path_join(_exe)) and not FileAccess.file_exists(dest.path_join("GLORP.pck")),
				"Con otro nombre no aparece un segundo juego")
		_check.call(UpdateInstaller.clean_target(dest, base) and _leftovers(dest, UpdateInstaller.OLD_SUFFIX) == 0, "La limpieza quita las copias viejas")
		_check.call(_version(dest, base) == "2222" and _foreign_ok(dest), "Y nada más")
	# Un texto nuevo que coincide con uno del jugador
	var from: String = _source()
	_write(from.path_join("notas.txt"), "del juego".to_utf8_buffer())
	_write(from.path_join("NOVEDADES.txt"), "del juego".to_utf8_buffer())
	var to: String = _install("inst")
	_check.call(UpdateInstaller.apply(from, to, "GLORP", 1.0) == "" and _foreign_ok(to), "Un .txt del jugador no se pisa")
	_check.call(FileAccess.file_exists(to.path_join("NOVEDADES.txt")), "Un .txt nuevo se añade")


func _bad_targets() -> void:
	var source: String = _source()
	var dest: String = _install("inst")
	for bad: Array in [["", "GLORP"], ["inst", "GLORP"], [dest + "/../inst", "GLORP"], [ROOT + "/inst", "GLORP"], [dest, ""], [dest, "../GLORP"],
			[dest, "Otro"], [_root.path_join("no"), "GLORP"], [source, "GLORP"]]:
		_check.call(UpdateInstaller.apply(source, str(bad[0]), str(bad[1]), 0.0) != "", "Destino no válido: %s" % str(bad))
	_check.call(_version(dest) == "1111" and _leftovers(dest, "") == 6, "Un destino no válido no se toca")
	DirAccess.remove_absolute(source.path_join("GLORP.pck"))
	_check.call(UpdateInstaller.apply(source, dest, "GLORP", 0.0) != "" and _version(dest) == "1111", "Sin .pck nuevo no se toca nada")


func _steps(base: String) -> Array[String]:
	var out: Array[String] = ["espacio"]
	for n: String in ["GLORP.pck", _exe, "GODOT_COPYRIGHT.txt", "GODOT_LICENSE.txt"]:
		out.append("copia:" + n)
		out.append("verifica:" + n)
		var there: String = n.replace("GLORP", base)
		out.append("viejo:" + there)
		out.append("nuevo:" + there)
	out.append("final")
	return out


func _failures() -> void:
	for base: String in ["GLORP", "Otro"]:
		for step: String in _steps(base):
			var source: String = _source()
			var dest: String = _install("inst", base)
			var hit: Array[bool] = [false]
			UpdateInstaller.probe = func(id: String) -> String:
				hit[0] = hit[0] or id == step
				return "fallo" if id == step else ""
			var err: String = UpdateInstaller.apply(source, dest, base, 1.0)
			UpdateInstaller.probe = Callable()
			_check.call(hit[0] and err != "", "Fallo en %s avisa (%s)" % [step, err])
			_check.call(_version(dest, base) == "1111" and _foreign_ok(dest), "Fallo en %s: vuelve todo lo anterior" % step)
			_check.call(_leftovers(dest, "") == 6, "Fallo en %s: no deja restos" % step)


func _power_cuts() -> void:
	for step: String in _steps("GLORP"):
		var source: String = _source()
		var dest: String = _install("inst")
		UpdateInstaller.probe = func(id: String) -> String: return "corte" if id == step else ""
		var err: String = UpdateInstaller.apply(source, dest, "GLORP", 1.0)
		UpdateInstaller.probe = Callable()
		_check.call(err == "corte", "Corte simulado en " + step)
		# Tras el corte siempre existe cada archivo, en su sitio o apartado
		var all: bool = true
		for n: String in ["GLORP.pck", _exe, "GODOT_LICENSE.txt"]:
			all = all and (FileAccess.file_exists(dest.path_join(n)) or FileAccess.file_exists(dest.path_join(n + UpdateInstaller.OLD_SUFFIX)))
		_check.call(all, "Corte en %s: no se pierde ningún archivo" % step)
		# Un segundo corte durante el reintento, un fallo después y, al final, se instala
		UpdateInstaller.probe = func(id: String) -> String: return "corte" if id == "nuevo:" + _exe else ""
		UpdateInstaller.apply(source, dest, "GLORP", 1.0)
		UpdateInstaller.probe = func(id: String) -> String: return "fallo" if id == "final" else ""
		UpdateInstaller.apply(source, dest, "GLORP", 1.0)
		UpdateInstaller.probe = Callable()
		var kept: String = _version(dest)
		_check.call(kept == "1111" or kept == "2222", "Corte en %s: al recuperar no se mezclan versiones (%s)" % [step, kept])
		_check.call(UpdateInstaller.apply(source, dest, "GLORP", 1.0) == "" and _version(dest) == "2222", "Corte en %s: el reintento instala" % step)
		_check.call(_foreign_ok(dest), "Corte en %s: lo ajeno sigue igual" % step)


func _old_leftovers() -> void:
	# Falta el bueno: el .glorp-viejo vuelve, aunque luego la instalación falle
	var dest: String = _install("inst")
	DirAccess.rename_absolute(dest.path_join("GLORP.pck"), dest.path_join("GLORP.pck" + UpdateInstaller.OLD_SUFFIX))
	UpdateInstaller.probe = func(id: String) -> String: return "fallo" if id == "espacio" else ""
	UpdateInstaller.apply(_source(), dest, "GLORP", 1.0)
	UpdateInstaller.probe = Callable()
	_check.call(_version(dest) == "1111", "El .pck apartado vuelve a su sitio")
	# El que está no vale (apagón a media escritura) y el apartado sí
	dest = _install("inst")
	DirAccess.rename_absolute(dest.path_join(_exe), dest.path_join(_exe + UpdateInstaller.OLD_SUFFIX))
	_write(dest.path_join(_exe), PackedByteArray([0, 0, 0, 0, 0, 0]))
	_check.call(UpdateInstaller.clean_target(dest, "GLORP") and FileAccess.file_exists(dest.path_join(_exe + UpdateInstaller.OLD_SUFFIX)),
		"La limpieza no borra la copia vieja si el ejecutable está dañado")
	_check.call(UpdateInstaller.apply(_source(), dest, "GLORP", 1.0) == "" and _version(dest) == "2222", "Se recupera de un ejecutable dañado")
	# Ninguno vale: no se toca nada
	dest = _install("inst")
	_write(dest.path_join("GLORP.pck"), PackedByteArray([0, 0, 0, 0, 0]))
	_write(dest.path_join("GLORP.pck" + UpdateInstaller.OLD_SUFFIX), PackedByteArray([0, 0, 0, 0, 0]))
	_check.call(UpdateInstaller.apply(_source(), dest, "GLORP", 1.0) != "" and FileAccess.file_exists(dest.path_join("GLORP.pck" + UpdateInstaller.OLD_SUFFIX)),
		"Si no hay nada bueno, no se borra nada")


func _locks() -> void:
	# El juego viejo sigue en marcha 2 s: un ejecutable del sistema con su nombre
	var tool: String = "C:/Windows/System32/ping.exe" if OS.get_name() == "Windows" else "/bin/sleep"
	var args: PackedStringArray = ["-n", "3", "127.0.0.1"] if OS.get_name() == "Windows" else PackedStringArray(["2"])
	for wait: float in [0.4, 15.0]:
		var dest: String = _install("inst")
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(tool)
		_write(dest.path_join(_exe), bytes)
		if OS.get_name() == "Linux":
			FileAccess.set_unix_permissions(dest.path_join(_exe), 493)
		var pid: int = OS.create_process(dest.path_join(_exe), args)
		OS.delay_msec(300)
		_check.call(pid > 0 and OS.is_process_running(pid), "El juego viejo está en marcha")
		var t: int = Time.get_ticks_msec()
		var err: String = UpdateInstaller.apply(_source(), dest, "GLORP", wait)
		if wait < 1.0:
			_check.call(err != "" and FileAccess.get_file_as_bytes(dest.path_join(_exe)) == bytes and _leftovers(dest, "") == 6,
				"Si no se cierra, no se toca nada (%s)" % err)
			while OS.is_process_running(pid):
				OS.delay_msec(100)
		else:
			_check.call(err == "" and Time.get_ticks_msec() - t > 1000 and _version(dest) == "2222", "Espera a que se cierre y entonces instala: " + err)
	if OS.get_name() != "Windows":
		return
	# El .pck abierto por otro programa: compartido (como Godot) o en exclusiva
	for share: String in ["ReadWrite", "None"]:
		var dest: String = _install("inst")
		var pid: int = _hold(dest.path_join("GLORP.pck"), share, 2000)
		var t: int = Time.get_ticks_msec()
		var err: String = UpdateInstaller.apply(_source(), dest, "GLORP", 15.0)
		_check.call(err == "" and Time.get_ticks_msec() - t > 1000 and _version(dest) == "2222", ".pck bloqueado (%s) 2 s: espera e instala %s" % [share, err])
		_wait(pid)
	# Bloqueado más de la cuenta, y el ejecutable bloqueado cuando el .pck ya se ha cambiado
	for file: String in ["GLORP.pck", _exe]:
		var dest: String = _install("inst")
		var holder: Array[int] = [0]
		if file == "GLORP.pck":
			holder[0] = _hold(dest.path_join(file), "ReadWrite", 3500)
		else:
			UpdateInstaller.probe = func(id: String) -> String:
				if id == "viejo:" + _exe:
					holder[0] = _hold(dest.path_join(_exe), "ReadWrite", 3500)
				return ""
		var err: String = UpdateInstaller.apply(_source(), dest, "GLORP", 0.5)
		UpdateInstaller.probe = Callable()
		_check.call(err != "", "%s bloqueado demasiado tiempo: avisa (%s)" % [file, err])
		_wait(holder[0])
		_check.call(_version(dest) == "1111" and _leftovers(dest, "") == 6, "%s bloqueado: queda como estaba" % file)


func _cleaning() -> void:
	var dest: String = _install("inst", "Otro")
	for n: String in ["Otro.pck", "Otro" + _ext, "GODOT_LICENSE.txt"]:
		_write(dest.path_join(n + UpdateInstaller.OLD_SUFFIX), "GDPCviejo".to_utf8_buffer())
		_write(dest.path_join(n + UpdateInstaller.NEW_SUFFIX), "GDPCnuevo".to_utf8_buffer())
	_write(dest.path_join("foto.png" + UpdateInstaller.OLD_SUFFIX), "ajeno".to_utf8_buffer())
	_check.call(UpdateInstaller.clean_target(dest, "Otro") and _version(dest, "Otro") == "1111", "La limpieza deja el juego")
	_check.call(_leftovers(dest, "") == 7 and FileAccess.file_exists(dest.path_join("foto.png" + UpdateInstaller.OLD_SUFFIX)), "Solo quita lo suyo")
	DirAccess.rename_absolute(dest.path_join("Otro.pck"), dest.path_join("Otro.pck" + UpdateInstaller.OLD_SUFFIX))
	UpdateInstaller.clean_target(dest, "Otro")
	_check.call(FileAccess.file_exists(dest.path_join("Otro.pck" + UpdateInstaller.OLD_SUFFIX)), "Sin el .pck bueno no borra el viejo")

	var staging: String = ProjectSettings.globalize_path(UpdateInstaller.STAGING)
	DirAccess.make_dir_recursive_absolute(staging.path_join("sub"))
	_write(staging.path_join("sub/a.bin"), "a".to_utf8_buffer())
	UpdateInstaller.cleanup()
	_check.call(not DirAccess.dir_exists_absolute(staging), "cleanup borra la carpeta temporal")
	UpdateInstaller.cleanup()
	if not OS.has_feature("template"):
		_check.call(not UpdateInstaller.can_replace(), "El editor no se sustituye")
		_check.call(UpdateInstaller.launch(_source()) != "", "El editor no lanza instalaciones")


func _screen(tree: SceneTree) -> void:
	_check.call(not UpdateApplyScreen.wanted(), "Un arranque normal no instala nada")
	var muted: bool = AudioServer.is_bus_mute(0)
	var screen := UpdateApplyScreen.new()
	tree.root.add_child(screen)
	await tree.process_frame
	_check.call(screen.layer == 128 and not screen._button.visible, "La pantalla tapa todo y no ofrece botones mientras instala")
	screen._dest = _install("inst")
	screen._base = "GLORP"
	screen.fail("Motivo de prueba")
	_check.call(screen._button.visible and screen._text.text.contains("Motivo de prueba") and screen._button.text.contains("anterior"), "El fallo se explica y ofrece volver")
	screen.queue_free()
	await tree.process_frame
	_check.call(AudioServer.is_bus_mute(0) == muted and tree.auto_accept_quit, "Fuera de una instalación no silencia ni impide cerrar")


# --- Ayudas ---

func _release(v: String, pad: int = 2000) -> Dictionary:
	var noise := PackedByteArray()
	noise.resize(pad)
	var rng := RandomNumberGenerator.new()
	rng.seed = v.to_int()
	for i: int in mini(pad, 50000):
		noise[i] = rng.randi() & 0xFF
	var exe: PackedByteArray = PackedByteArray([0x4D, 0x5A, 0x90, 0]) if _ext == ".exe" else PackedByteArray([0x7F, 0x45, 0x4C, 0x46])
	exe.append_array(v.to_utf8_buffer())
	exe.append_array(noise)
	var pck: PackedByteArray = ("GDPC" + v).to_utf8_buffer()
	pck.append_array(noise)
	return {
		"GLORP/" + _exe: exe,
		"GLORP/GLORP.pck": pck,
		"GLORP/GODOT_LICENSE.txt": ("lice" + v).to_utf8_buffer(),
		"GLORP/GODOT_COPYRIGHT.txt": ("copy" + v).to_utf8_buffer(),
	}


func _source() -> String:
	var dir: String = _root.path_join("nueva")
	UpdateInstaller._wipe(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var files: Dictionary = _release("2")
	for n: String in files:
		_write(dir.path_join(n.get_file()), files[n])
	return dir


func _install(folder: String, base: String = "GLORP") -> String:
	var dir: String = _root.path_join(folder)
	UpdateInstaller._wipe(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	var files: Dictionary = _release("1")
	for n: String in files:
		_write(dir.path_join(n.get_file().replace("GLORP", base)), files[n])
	_write(dir.path_join("notas.txt"), "del jugador".to_utf8_buffer())
	_write(dir.path_join("foto.png"), "ajeno".to_utf8_buffer())
	return dir


# Versión de .pck, ejecutable, licencia y copyright: "1111" o "2222" si no hay mezcla.
func _version(dir: String, base: String = "GLORP") -> String:
	var out: String = ""
	for n: String in [base + ".pck", base + _ext, "GODOT_LICENSE.txt", "GODOT_COPYRIGHT.txt"]:
		var data: PackedByteArray = FileAccess.get_file_as_bytes(dir.path_join(n)) if FileAccess.file_exists(dir.path_join(n)) else PackedByteArray()
		out += String.chr(data[4]) if data.size() > 4 else "-"
	return out


func _foreign_ok(dir: String) -> bool:
	return FileAccess.get_file_as_string(dir.path_join("notas.txt")) == "del jugador" and FileAccess.get_file_as_string(dir.path_join("foto.png")) == "ajeno"


func _leftovers(dir: String, suffix: String) -> int:
	var n: int = 0
	for f: String in DirAccess.get_files_at(dir):
		n += 1 if f.ends_with(suffix) else 0
	return n


# Otro proceso abre el archivo durante `ms`; vuelve cuando ya lo tiene.
func _hold(path: String, share: String, ms: int) -> int:
	var flag: String = _root.path_join("cogido")
	DirAccess.remove_absolute(flag) if FileAccess.file_exists(flag) else OK
	var pid: int = OS.create_process("powershell.exe", ["-NoProfile", "-Command",
		"$f=[IO.File]::Open('%s','Open','Read','%s'); [IO.File]::WriteAllText('%s','x'); Start-Sleep -Milliseconds %d; $f.Close()" % [path, share, flag, ms]])
	var limit: int = Time.get_ticks_msec() + 15000
	while not FileAccess.file_exists(flag) and Time.get_ticks_msec() < limit:
		OS.delay_msec(20)
	_check.call(FileAccess.file_exists(flag), "Otro programa tiene abierto " + path.get_file())
	return pid


func _wait(pid: int) -> void:
	while pid > 0 and OS.is_process_running(pid):
		OS.delay_msec(100)


func _write(path: String, data: PackedByteArray) -> void:
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(data)
	f.close()


func _zip(file: String, files: Dictionary) -> String:
	var path: String = _root.path_join(file)
	var zip := ZIPPacker.new()
	zip.open(path)
	for n: String in files:
		zip.start_file(n)
		zip.write_file(files[n])
		zip.close_file()
	zip.close()
	return path


func _targz(file: String, tar: PackedByteArray) -> String:
	var path: String = _root.path_join(file)
	_write(path, tar.compress(FileAccess.COMPRESSION_GZIP))
	return path


func _tar(files: Dictionary, pax: bool = false) -> PackedByteArray:
	var out := PackedByteArray()
	if pax:
		out.append_array(_entry("pax_global_header", "18 comment=abcdef\n".to_utf8_buffer(), "g"))
	for n: String in files:
		if pax:
			out.append_array(_entry("././@PaxHeader", "30 mtime=1700000000.123456789\n".to_utf8_buffer(), "x"))
			out.append_array(_entry("././@LongLink", n.to_utf8_buffer(), "L"))
		out.append_array(_entry(n, files[n]))
	out.resize(out.size() + 1024)
	return out


func _entry(name: String, data: PackedByteArray, type: String = "0", link: String = "", prefix: String = "") -> PackedByteArray:
	var h := PackedByteArray()
	h.resize(512)
	for field: Array in [[0, name], [100, "0000755"], [108, "0000000"], [116, "0000000"], [124, _oct(data.size(), 11)], [136, "00000000000"],
			[148, "        "], [156, type], [157, link], [257, "ustar"], [263, "00"], [345, prefix]]:
		var raw: PackedByteArray = str(field[1]).to_utf8_buffer()
		for i: int in raw.size():
			h[int(field[0]) + i] = raw[i]
	var sum: int = 0
	for b: int in h:
		sum += b
	var digits: PackedByteArray = _oct(sum, 6).to_ascii_buffer()
	for i: int in 6:
		h[148 + i] = digits[i]
	h[154] = 0
	h.append_array(data)
	h.resize(512 + ceili(data.size() / 512.0) * 512)
	return h


func _oct(value: int, width: int) -> String:
	var s: String = ""
	while s.length() < width:
		s = str(value & 7) + s
		value >>= 3
	return s


func _find_last(data: PackedByteArray, text: String) -> int:
	var raw: PackedByteArray = text.to_utf8_buffer()
	for i: int in range(data.size() - raw.size(), -1, -1):
		if data[i] == raw[0] and data.slice(i, i + raw.size()) == raw:
			return i
	return -1
