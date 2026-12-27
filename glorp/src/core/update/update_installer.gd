class_name UpdateInstaller
extends RefCounted
## Desempaqueta una versión descargada y sustituye los archivos del juego. Un programa no puede
## reemplazarse a sí mismo mientras corre: la copia nueva arranca desde la carpeta temporal con
## APPLY_ARG, espera a que la vieja se cierre, copia los archivos y abre el juego ya actualizado.

const APPLY_ARG: String = "--glorp-aplicar"
## Con este argumento arranca el juego recién actualizado.
const DONE_ARG: String = "--glorp-actualizado"
const STAGING: String = "user://actualizacion"

const NEW_SUFFIX: String = ".glorp-nuevo"
const OLD_SUFFIX: String = ".glorp-viejo"
const PCK: String = "GLORP.pck"
const EXES: Array[String] = ["GLORP.exe", "GLORP.x86_64"]
## Textos que se sustituyen. Cualquier otro .txt solo se añade: si ya existe, puede ser del jugador.
const OWN_TEXTS: Array[String] = ["GODOT_LICENSE.txt", "GODOT_COPYRIGHT.txt"]
const FOLDER: String = "GLORP/"
const MAX_FILE: int = 400 * 1024 * 1024
const MAX_TOTAL: int = 1024 * 1024 * 1024
const MAX_META: int = 1024 * 1024
const CHUNK: int = 1024 * 1024
const DAMAGED: String = "La descarga está dañada. Vuelve a descargarla."
const EXEC_MODE: int = 493 # rwxr-xr-x

enum Health { MISSING, BAD, GOOD, LOCKED }

## Solo para las pruebas: recibe el nombre de cada paso y devuelve "" (seguir), "fallo" o "corte"
## (como un apagón: se abandona sin deshacer nada).
static var probe: Callable


## Carpeta donde está instalado este juego.
static func install_dir() -> String:
	return OS.get_executable_path().get_base_dir()


## Se puede escribir en esa carpeta y no es el editor.
static func can_replace() -> bool:
	if not OS.has_feature("template") or not OS.has_feature("x86_64") or not (OS.get_name() in ["Windows", "Linux"]):
		return false
	var dir: String = install_dir()
	var base: String = _current_base()
	if _inside(dir, _absolute(STAGING)) or _target_problem(dir, base) != "":
		return false
	if exe_path(dir, base) != OS.get_executable_path():
		return false
	if OS.get_name() == "Windows":
		for path: String in [exe_path(dir, base), dir.path_join(base + ".pck")]:
			if FileAccess.get_read_only_attribute(path):
				return false
	var test: String = dir.path_join(".glorp-prueba-%d" % OS.get_process_id())
	var f: FileAccess = FileAccess.open(test, FileAccess.WRITE)
	if f == null:
		return false
	var wrote: bool = f.store_8(1)
	f.close()
	return DirAccess.remove_absolute(test) == OK and wrote


## Extrae un .zip o .tar.gz de la Release en `into` (se vacía antes). Devuelve "" o el motivo del fallo.
## Los archivos quedan sueltos en `into`. Si `archive` está dentro de `into`, se conserva.
static func unpack(archive: String, into: String) -> String:
	var dir: String = _absolute(into)
	if not _inside(dir, _absolute("user://")):
		return "La carpeta temporal no es válida."
	if not FileAccess.file_exists(archive):
		return "No encuentro el archivo descargado."
	if not _wipe(dir, _absolute(archive)):
		return "No se pudo vaciar la carpeta temporal."
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return "No se pudo crear la carpeta temporal."
	var problem: String = "El archivo descargado no es .zip ni .tar.gz."
	# Por el contenido: la descarga se guarda con otro nombre
	var head: PackedByteArray = FileAccess.open(archive, FileAccess.READ).get_buffer(2)
	if head == "PK".to_ascii_buffer():
		problem = _unzip(archive, dir)
	elif head == PackedByteArray([0x1F, 0x8B]):
		problem = _untar(archive, dir)
	if problem == "":
		problem = _source_problem(dir)
	if problem == "" and OS.get_name() == "Linux" \
			and FileAccess.set_unix_permissions(dir.path_join(_exe_name()), EXEC_MODE) != OK:
		problem = "No se pudo dar permiso de ejecución al juego nuevo."
	if problem != "":
		_wipe(dir, _absolute(archive))
	return problem


## Arranca la copia extraída para que se instale sobre install_dir(). "" o el motivo del fallo.
static func launch(unpacked: String) -> String:
	if not can_replace():
		return "No se puede escribir en la carpeta del juego."
	var dir: String = _absolute(unpacked)
	var problem: String = _source_problem(dir)
	if problem != "":
		return problem
	var args: PackedStringArray = ["--", APPLY_ARG, install_dir(), _current_base()]
	if OS.create_process(dir.path_join(_exe_name()), args) <= 0:
		return "No se pudo abrir el instalador de la actualización."
	return ""


## Borra lo que dejó una actualización anterior (temporales y copias de seguridad).
static func cleanup() -> void:
	# La copia que está instalando vive en esa carpeta y aún necesita las copias de seguridad
	if not UpdateApplyScreen.wanted():
		_cleanup_pass(8)


static func _cleanup_pass(tries: int) -> void:
	var done: bool = _wipe(_absolute(STAGING), "", true)
	if OS.has_feature("template"):
		done = clean_target(install_dir(), _current_base()) and done
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	# La copia temporal tarda un instante en cerrarse; lo que resista queda para el próximo arranque
	if not done and tries > 1 and tree != null:
		tree.create_timer(1.0, true, false, true).timeout.connect(_cleanup_pass.bind(tries - 1))


## Quita de `dir` los restos de una instalación ya terminada. False si alguno se resiste.
static func clean_target(dir: String, base: String) -> bool:
	if _target_problem(dir, base) != "":
		return true
	var ok: bool = true
	# Primero los nuevos: que quede alguno junto a un .glorp-viejo significa "instalación a medias"
	for n: String in DirAccess.get_files_at(dir):
		if n.ends_with(".txt" + NEW_SUFFIX):
			ok = _remove(dir.path_join(n)) and ok
	for n: String in _own_names(dir, base):
		ok = _remove(dir.path_join(n + NEW_SUFFIX)) and ok
	if not ok:
		return false
	for n: String in _own_names(dir, base):
		var path: String = dir.path_join(n)
		if not FileAccess.file_exists(path + OLD_SUFFIX):
			continue
		if FileAccess.file_exists(path):
			ok = _remove(path + OLD_SUFFIX) and ok
		else:
			ok = _move(path + OLD_SUFFIX, path, 0.0) and ok
	return ok


## Ejecutable de una instalación con ese nombre base (en Linux puede no llevar extensión).
static func exe_path(dir: String, base: String) -> String:
	if OS.get_name() == "Windows":
		return dir.path_join(base + ".exe")
	var plain: String = dir.path_join(base)
	var full: String = plain + ".x86_64"
	if FileAccess.file_exists(plain) and not FileAccess.file_exists(full) and not FileAccess.file_exists(full + OLD_SUFFIX):
		return plain
	if FileAccess.file_exists(plain + OLD_SUFFIX) and not FileAccess.file_exists(full):
		return plain
	return full


## "" si en `dir` está instalado el juego con ese nombre base, entero.
static func _target_problem(dir: String, base: String) -> String:
	if not dir.is_absolute_path() or dir.contains("://") or dir.simplify_path() != dir or not DirAccess.dir_exists_absolute(dir):
		return "No encuentro la carpeta del juego."
	if base == "" or base.begins_with(".") or not base.is_valid_filename():
		return "El nombre del juego no es válido."
	for path: String in [exe_path(dir, base), dir.path_join(base + ".pck")]:
		if _health(path) != Health.GOOD:
			return "En la carpeta del juego falta «%s» o está dañado." % path.get_file()
	return ""


## Sustituye la instalación `dest` (ejecutable y .pck llamados `base`) por la extraída en `source`.
## Bloquea hasta `wait` segundos esperando a que se cierre el juego: llámalo desde un hilo.
## Devuelve "" o el motivo; en ese caso los archivos anteriores vuelven a estar en su sitio.
static func apply(source: String, dest: String, base: String, wait: float = 30.0, progress: Callable = Callable()) -> String:
	var problem: String = _source_problem(source)
	if problem != "":
		return problem
	if not dest.is_absolute_path() or dest.contains("://") or dest.simplify_path() != dest or not DirAccess.dir_exists_absolute(dest):
		return "No encuentro la carpeta del juego."
	if base == "" or base.begins_with(".") or not base.is_valid_filename():
		return "El nombre del juego no es válido."
	if source.simplify_path() == dest:
		return "El juego ya está en esa carpeta."
	var deadline: int = Time.get_ticks_msec() + int(wait * 1000.0)
	if not _wait_closed(dest, base, deadline):
		return "El juego sigue abierto. Cierra todas sus ventanas y vuelve a intentarlo."
	problem = _recover(dest, base)
	if problem == "":
		problem = _target_problem(dest, base)
	if problem != "":
		return problem

	# El .pck va primero: es el que Windows no deja mover mientras alguien lo usa
	var from: Array[String] = [PCK, _exe_name()]
	var names: Array[String] = [base + ".pck", exe_path(dest, base).get_file()]
	for n: String in DirAccess.get_files_at(source):
		if n.ends_with(".txt") and (n in OWN_TEXTS or not FileAccess.file_exists(dest.path_join(n))):
			from.append(n)
			names.append(n)

	problem = _copy_all(source, dest, from, names, progress)
	if problem == "corte":
		return problem
	if problem == "" and not _wait_closed(dest, base, deadline):
		problem = "El juego sigue abierto. Cierra todas sus ventanas y vuelve a intentarlo."
	if problem == "":
		problem = _swap(dest, names, deadline)
		if problem == "corte":
			return problem
	if problem != "":
		for n: String in names:
			_remove(dest.path_join(n + NEW_SUFFIX))
	return problem


# --- Sustitución ---

static func _copy_all(source: String, dest: String, from: Array[String], names: Array[String], progress: Callable) -> String:
	var total: int = 0
	for n: String in from:
		total += _size(source.path_join(n))
	var disk: DirAccess = DirAccess.open(dest)
	var free: int = disk.get_space_left() if disk != null else 0
	var bad: String = _step("espacio")
	if bad == "corte":
		return bad
	# 0 es "no se sabe": si de verdad no cabe, fallará la copia
	if bad != "" or (free > 0 and free < total + 16 * CHUNK):
		return "No hay espacio en el disco: hacen falta %d MB libres." % ceili(float(total) / 1048576.0 + 16.0)
	var done: int = 0
	for i: int in names.size():
		var a: String = source.path_join(from[i])
		var b: String = dest.path_join(names[i] + NEW_SUFFIX)
		var hash_a: String = _copy(a, b, progress, done, total)
		bad = _step("copia:" + from[i])
		if bad == "corte":
			return bad
		if hash_a == "" or bad != "":
			return "No se pudo copiar «%s» a la carpeta del juego." % names[i]
		var same: bool = _size(a) == _size(b) and FileAccess.get_sha256(b) == hash_a
		bad = _step("verifica:" + from[i])
		if bad == "corte":
			return bad
		if not same or bad != "":
			return "«%s» no se copió bien." % names[i]
		if OS.get_name() == "Linux" and i == 1 and FileAccess.set_unix_permissions(b, EXEC_MODE) != OK:
			return "No se pudo dar permiso de ejecución al juego nuevo."
		done += _size(a)
	return ""


static func _swap(dest: String, names: Array[String], deadline: int) -> String:
	var saved: Array[String] = []
	var placed: Array[String] = []
	var problem: String = ""
	for n: String in names:
		var path: String = dest.path_join(n)
		if FileAccess.file_exists(path):
			var bad: String = _step("viejo:" + n)
			if bad == "corte":
				return bad
			var left: float = maxf(float(deadline - Time.get_ticks_msec()) / 1000.0, 2.0)
			if bad != "" or not _move(path, path + OLD_SUFFIX, left):
				problem = "Otro programa está usando «%s»." % n
				break
			saved.append(n)
		var bad_new: String = _step("nuevo:" + n)
		if bad_new == "corte":
			return bad_new
		if bad_new != "" or not _move(path + NEW_SUFFIX, path, 5.0):
			problem = "No se pudo poner en su sitio «%s»." % n
			break
		placed.append(n)
	if problem == "":
		var bad_end: String = _step("final")
		if bad_end == "corte":
			return bad_end
		if bad_end != "" or _target_problem(dest, names[0].get_basename()) != "":
			problem = "Los archivos nuevos no quedaron bien."
	if problem == "":
		return ""
	var stuck: String = ""
	for i: int in range(names.size() - 1, -1, -1):
		var path: String = dest.path_join(names[i])
		if names[i] in saved:
			if not _restore(path):
				stuck += "\nCambia el nombre de «%s» a «%s» para recuperar el juego." % [names[i] + OLD_SUFFIX, names[i]]
		elif names[i] in placed:
			_remove(path, 5.0)
	return problem + stuck


# Devuelve el .glorp-viejo a su sitio. Si no se deja mover, lo copia.
static func _restore(path: String) -> bool:
	var old: String = path + OLD_SUFFIX
	if _remove(path, 10.0) and _move(old, path, 10.0):
		return true
	if not FileAccess.file_exists(old):
		return false
	var sum: String = _copy(old, path)
	if sum == "" or FileAccess.get_sha256(path) != sum:
		return false
	if OS.get_name() == "Linux" and not path.ends_with(".pck") and not path.ends_with(".txt"):
		FileAccess.set_unix_permissions(path, EXEC_MODE)
	return true


# Arregla lo que dejó un corte. Un .glorp-viejo solo se borra si el archivo bueno está.
static func _recover(dest: String, base: String) -> String:
	var names: Array[String] = _own_names(dest, base)
	var any_new: bool = false
	var any_old: bool = false
	for n: String in names:
		any_new = any_new or FileAccess.file_exists(dest.path_join(n + NEW_SUFFIX))
		any_old = any_old or FileAccess.file_exists(dest.path_join(n + OLD_SUFFIX))
	# Con nuevos sin colocar y viejos apartados puede haber mezcla de versiones: se vuelve a la vieja entera
	var halfway: bool = any_new and any_old
	for n: String in names:
		var path: String = dest.path_join(n)
		if not FileAccess.file_exists(path + OLD_SUFFIX):
			continue
		var now: Health = _health(path)
		var ok: bool = false
		if _health(path + OLD_SUFFIX) == Health.GOOD and (halfway or now != Health.GOOD):
			ok = _restore(path)
			if ok:
				ok = _remove(path + OLD_SUFFIX, 2.0)
		elif now == Health.GOOD:
			ok = _remove(path + OLD_SUFFIX, 5.0)
		if not ok:
			return "Quedó a medias una actualización anterior y no se pudo recuperar «%s»." % n
	for n: String in names:
		if not _remove(dest.path_join(n + NEW_SUFFIX), 5.0):
			return "No se pudo quitar «%s»." % (n + NEW_SUFFIX)
	return ""


# Copia y devuelve el sha256 de lo leído, o "" si falla.
static func _copy(from: String, to: String, progress: Callable = Callable(), done: int = 0, total: int = 0) -> String:
	var a: FileAccess = FileAccess.open(from, FileAccess.READ)
	if a == null:
		return ""
	var b: FileAccess = FileAccess.open(to, FileAccess.WRITE)
	if b == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var left: int = a.get_length()
	while left > 0:
		var part: PackedByteArray = a.get_buffer(mini(left, CHUNK))
		if part.is_empty() or not b.store_buffer(part):
			return ""
		ctx.update(part)
		left -= part.size()
		done += part.size()
		if progress.is_valid() and total > 0:
			progress.call(float(done) / float(total))
	b.flush()
	var failed: bool = b.get_error() != OK
	b.close()
	return "" if failed else ctx.finish().hex_encode()


# Espera a que nadie ejecute el juego ni tenga cerrados a la lectura sus archivos.
static func _wait_closed(dest: String, base: String, deadline: int) -> bool:
	while true:
		var exe: String = exe_path(dest, base)
		if not _running(exe) and _health(dest.path_join(base + ".pck")) != Health.LOCKED:
			return true
		if Time.get_ticks_msec() >= deadline:
			return false
		OS.delay_msec(100)
	return false


static func _running(exe: String) -> bool:
	if not FileAccess.file_exists(exe):
		return false
	if OS.get_name() == "Windows":
		# Un ejecutable en marcha no se deja abrir para escribir (abrirlo así no lo cambia)
		return FileAccess.open(exe, FileAccess.READ_WRITE) == null
	var root: DirAccess = DirAccess.open("/proc")
	if root == null:
		return false
	for pid: String in root.get_directories():
		if pid.is_valid_int() and root.read_link("/proc/%s/exe" % pid) == exe:
			return true
	return false


# --- Archivos ---

static func _exe_name() -> String:
	return EXES[0] if OS.get_name() == "Windows" else EXES[1]


static func _current_base() -> String:
	var file: String = OS.get_executable_path().get_file()
	return file.get_basename() if file.get_extension().to_lower() in ["exe", "x86_64"] else file


static func _own_names(dir: String, base: String) -> Array[String]:
	var out: Array[String] = [base + ".pck", exe_path(dir, base).get_file()]
	out.append_array(OWN_TEXTS)
	return out


static func _source_problem(dir: String) -> String:
	for n: String in [_exe_name(), PCK]:
		if _health(dir.path_join(n)) != Health.GOOD:
			return "A la versión descargada le falta «%s» o está dañado." % n
	return ""


static func _health(path: String) -> Health:
	if not FileAccess.file_exists(path):
		return Health.MISSING
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return Health.LOCKED
	var file: String = path.get_file().trim_suffix(OLD_SUFFIX).trim_suffix(NEW_SUFFIX)
	if file.ends_with(".txt"):
		return Health.GOOD
	var head: PackedByteArray = f.get_buffer(4)
	var magic: PackedByteArray = [0x7F, 0x45, 0x4C, 0x46]
	if file.ends_with(".pck"):
		magic = "GDPC".to_ascii_buffer()
	elif file.to_lower().ends_with(".exe"):
		magic = "MZ".to_ascii_buffer()
	return Health.GOOD if f.get_length() > 4 and head.slice(0, magic.size()) == magic else Health.BAD


static func _size(path: String) -> int:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	return f.get_length() if f != null else -1


# Nunca pisa el destino: el rename de Godot borra lo que haya allí antes de saber si podrá mover.
static func _move(from: String, to: String, wait: float) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(wait * 1000.0)
	if not FileAccess.file_exists(from) or FileAccess.file_exists(to) or DirAccess.dir_exists_absolute(to):
		return false
	while DirAccess.rename_absolute(from, to) != OK:
		if Time.get_ticks_msec() >= deadline:
			return false
		OS.delay_msec(100)
	return true


static func _remove(path: String, wait: float = 0.0) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(wait * 1000.0)
	while FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
		if Time.get_ticks_msec() >= deadline:
			return false
		OS.delay_msec(100)
	return true


static func _absolute(path: String) -> String:
	return ProjectSettings.globalize_path(path).simplify_path()


# `path` está por debajo de `root` (o es la misma carpeta, salvo que root sea user://).
static func _inside(path: String, root: String) -> bool:
	if path == root:
		return root != _absolute("user://")
	return path.begins_with(root.trim_suffix("/") + "/")


# Vacía una carpeta de user:// sin seguir enlaces, dejando `keep`.
static func _wipe(dir: String, keep: String = "", remove_self: bool = false) -> bool:
	if not _inside(dir, _absolute("user://")):
		return false
	var parent: DirAccess = DirAccess.open(dir.get_base_dir())
	if parent == null or not DirAccess.dir_exists_absolute(dir):
		return true
	if parent.is_link(dir):
		return remove_self and DirAccess.remove_absolute(dir) == OK
	var d: DirAccess = DirAccess.open(dir)
	if d == null:
		return false
	d.include_hidden = true
	var ok: bool = true
	for f: String in d.get_files():
		if dir.path_join(f) != keep:
			ok = DirAccess.remove_absolute(dir.path_join(f)) == OK and ok
	for s: String in d.get_directories():
		if not _inside(keep, dir.path_join(s)):
			ok = _wipe(dir.path_join(s), "", true) and ok
	d = null
	if remove_self and ok:
		ok = DirAccess.remove_absolute(dir) == OK
	return ok


static func _step(id: String) -> String:
	return str(probe.call(id)) if probe.is_valid() else ""


# --- Lectura de los paquetes ---

# "" si la entrada es un archivo que esperamos; `seen` evita repetidos.
static func _entry_problem(path: String, size: int, seen: Dictionary) -> String:
	var file: String = path.trim_prefix(FOLDER)
	var known: bool = file == PCK or file in EXES
	if not known and file.ends_with(".txt"):
		var stem: String = file.trim_suffix(".txt")
		known = stem.is_valid_ascii_identifier() or stem.replace("-", "_").is_valid_ascii_identifier()
	if not path.begins_with(FOLDER) or not known:
		return "La descarga trae un archivo inesperado: «%s»." % path.left(60)
	if seen.has(file.to_lower()) or size < 0:
		return DAMAGED
	if size > MAX_FILE:
		return "«%s» es demasiado grande." % file
	seen[file.to_lower()] = size
	return ""


static func _unzip(archive: String, into: String) -> String:
	var sizes: Dictionary = {}
	var problem: String = _read_zip_index(archive, sizes)
	if problem != "":
		return problem
	var zip := ZIPReader.new()
	if zip.open(archive) != OK:
		return DAMAGED
	for n: String in zip.get_files():
		if n == FOLDER:
			continue
		var file: String = n.trim_prefix(FOLDER)
		if not sizes.has(file.to_lower()):
			problem = DAMAGED
			break
		var data: PackedByteArray = zip.read_file(n)
		if data.size() != int(sizes[file.to_lower()]):
			problem = DAMAGED
			break
		var out: FileAccess = FileAccess.open(into.path_join(file), FileAccess.WRITE)
		if out == null or not out.store_buffer(data):
			problem = "No se pudo escribir «%s». ¿Queda espacio en el disco?" % file
			break
		out.close()
	zip.close()
	return problem


# ZIPReader no dice tamaños ni enlaces: se miran en el índice antes de reservar memoria para nada.
static func _read_zip_index(archive: String, sizes: Dictionary) -> String:
	var f: FileAccess = FileAccess.open(archive, FileAccess.READ)
	if f == null or f.get_length() < 22:
		return DAMAGED
	var span: int = mini(f.get_length(), 65557)
	f.seek(f.get_length() - span)
	var tail: PackedByteArray = f.get_buffer(span)
	var end: int = tail.size() - 22
	while end >= 0 and tail.decode_u32(end) != 0x06054B50:
		end -= 1
	if end < 0:
		return DAMAGED
	var count: int = tail.decode_u16(end + 10)
	var index_size: int = tail.decode_u32(end + 12)
	var index_at: int = tail.decode_u32(end + 16)
	if index_size > MAX_META or index_at + index_size > f.get_length():
		return DAMAGED
	f.seek(index_at)
	var index: PackedByteArray = f.get_buffer(index_size)
	var at: int = 0
	var total: int = 0
	for _i: int in count:
		if at + 46 > index.size() or index.decode_u32(at) != 0x02014B50:
			return DAMAGED
		var size: int = index.decode_u32(at + 24)
		var name_len: int = index.decode_u16(at + 28)
		var kind: int = (index.decode_u32(at + 38) >> 16) & 0xF000
		if at + 46 + name_len > index.size() or index.decode_u16(at + 8) & 1:
			return DAMAGED
		var path: String = index.slice(at + 46, at + 46 + name_len).get_string_from_utf8()
		at += 46 + name_len + index.decode_u16(at + 30) + index.decode_u16(at + 32)
		if path == FOLDER and size == 0:
			continue
		if kind != 0 and kind != 0x8000:
			return "La descarga trae un enlace o una carpeta: «%s»." % path.left(60)
		var problem: String = _entry_problem(path, size, sizes)
		if problem != "":
			return problem
		total += size
	return "" if total <= MAX_TOTAL else "La descarga es demasiado grande."


static func _untar(archive: String, into: String) -> String:
	var f: FileAccess = FileAccess.open(archive, FileAccess.READ)
	if f == null or f.get_length() < 20 or f.get_buffer(2) != PackedByteArray([0x1F, 0x8B]):
		return DAMAGED
	f.seek(0)
	var gz := StreamPeerGZIP.new()
	if gz.start_decompression(false, CHUNK) != OK:
		return DAMAGED
	var tar := _Untar.new(into)
	var total: int = 0
	while f.get_position() < f.get_length() and not tar.ended:
		var part: PackedByteArray = f.get_buffer(CHUNK >> 2)
		if part.is_empty():
			return DAMAGED
		var at: int = 0
		while at < part.size() and not tar.ended:
			var sent: Array = gz.put_partial_data(part.slice(at))
			if int(sent[0]) != OK:
				return DAMAGED
			at += int(sent[1])
			var ready: int = gz.get_available_bytes()
			if ready == 0 and int(sent[1]) == 0:
				return DAMAGED
			if ready > 0:
				total += ready
				if total > MAX_TOTAL:
					return "La descarga es demasiado grande."
				var got: Array = gz.get_partial_data(ready)
				tar.feed(got[1] as PackedByteArray)
				if tar.problem != "":
					return tar.problem
	return "" if tar.ended else DAMAGED


## Lector de tar (ustar) por trozos: el ejecutable no pasa entero por la memoria.
class _Untar:
	extends RefCounted

	var problem: String = ""
	var ended: bool = false

	var _into: String
	var _head: PackedByteArray = PackedByteArray()
	var _out: FileAccess
	var _left: int = 0
	var _pad: int = 0
	var _seen: Dictionary = {}

	func _init(into: String) -> void:
		_into = into

	func feed(data: PackedByteArray) -> void:
		var at: int = 0
		while at < data.size() and not ended and problem == "":
			if _left > 0:
				var n: int = mini(_left, data.size() - at)
				if _out != null and not _out.store_buffer(data.slice(at, at + n)):
					problem = "No se pudo escribir la versión nueva. ¿Queda espacio en el disco?"
				at += n
				_left -= n
				if _left == 0:
					_out = null
			elif _pad > 0:
				var n: int = mini(_pad, data.size() - at)
				at += n
				_pad -= n
			else:
				var n: int = mini(512 - _head.size(), data.size() - at)
				_head.append_array(data.slice(at, at + n))
				at += n
				if _head.size() == 512:
					_entry()
					_head.clear()

	func _entry() -> void:
		if _head.count(0) == 512:
			ended = true
			return
		var sum: int = 8 * 32
		for i: int in 512:
			if i < 148 or i >= 156:
				sum += _head[i]
		var size: int = _octal(124, 12)
		if sum != _octal(148, 8) or size < 0:
			problem = UpdateInstaller.DAMAGED
			return
		_left = size
		_pad = (512 - size % 512) % 512
		var type: String = String.chr(_head[156]) if _head[156] != 0 else "0"
		if type in ["x", "g", "L", "K"]:
			# Metadatos pax o GNU: nada de lo que dicen cambia un nombre de los que aceptamos
			if size > UpdateInstaller.MAX_META:
				problem = UpdateInstaller.DAMAGED
			return
		var path: String = _text(0, 100)
		if _text(257, 5) == "ustar" and _head[262] == 0 and _head[345] != 0:
			path = _text(345, 155) + "/" + path
		if type == "5" and size == 0 and path.trim_suffix("/") + "/" == UpdateInstaller.FOLDER:
			return
		if type != "0":
			problem = "La descarga trae un enlace o una carpeta: «%s»." % path.left(60)
			return
		problem = UpdateInstaller._entry_problem(path, size, _seen)
		if problem != "":
			return
		_out = FileAccess.open(_into.path_join(path.get_file()), FileAccess.WRITE)
		if _out == null:
			problem = "No se pudo escribir «%s»." % path.get_file()
		elif size == 0:
			_out = null

	func _text(at: int, length: int) -> String:
		var raw: PackedByteArray = _head.slice(at, at + length)
		var end: int = raw.find(0)
		return (raw if end < 0 else raw.slice(0, end)).get_string_from_utf8()

	func _octal(at: int, length: int) -> int:
		var digits: String = _text(at, length).strip_edges()
		var value: int = 0
		for c: String in digits:
			if c < "0" or c > "7":
				return -1
			value = value * 8 + c.to_int()
		return value if digits != "" else -1
