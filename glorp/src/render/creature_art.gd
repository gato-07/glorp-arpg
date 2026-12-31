class_name CreatureArt
extends RefCounted
## Enemigos y jefes animados. Cada criatura es una función que dibuja un cuadro a partir de un
## diccionario de postura. Las posturas de los enemigos están aquí; las de los jefes, en BossMotion.

const SPRITES: Array[String] = [
	"spore_crawler", "void_acolyte", "coil_drone", "volt_leech", "bone_sentinel",
	"glass_scarab", "amber_wasp", "ink_tome",
	"boss_matriarch", "boss_colossus", "boss_seraph", "boss_archon", "boss_eel", "boss_bonewright",
	"boss_scorpion", "boss_queen", "boss_librarian",
]
## Piezas sueltas que también se piden por PixelArtFactory.get_sprite / get_animation_frames.
const EXTRAS: Array[String] = ["proj_gear", "boss_eel_segment"]
const ANIMS: Array[String] = ["idle", "walk", "attack", "cast", "hurt", "death"]
## Primer cuadro de descarga de attack y cast de un enemigo; los anteriores son el aviso.
const RELEASE_FRAME: int = 3
const ACTION_FRAMES: int = 7
const LOOP_FPS: Dictionary = {
	"spore_crawler": [7.0, 13.0], "void_acolyte": [7.0, 9.0], "coil_drone": [10.0, 14.0],
	"volt_leech": [8.0, 12.0], "bone_sentinel": [6.0, 7.0],
	"glass_scarab": [6.0, 12.0], "amber_wasp": [16.0, 18.0], "ink_tome": [6.0, 9.0],
	"boss_matriarch": [7.0, 10.0], "boss_colossus": [6.0, 8.0], "boss_seraph": [9.0, 11.0],
	"boss_archon": [8.0, 9.0], "boss_eel": [8.0, 11.0], "boss_bonewright": [8.0, 8.0],
	"boss_scorpion": [7.0, 12.0], "boss_queen": [9.0, 11.0], "boss_librarian": [6.0, 7.0],
}

# Cuadros dibujados en otro hilo, a la espera de que alguien los pida: "id:anim" -> Array[Image].
static var _ready_images: Dictionary = {}
static var _warmed: Dictionary = {}
const IDLE_JOBS: int = 6
static var _idles_warmed: bool = false
static var _tasks: Array[int] = []
static var _stop: bool = false
static var _lock: Mutex = Mutex.new()


static func has_sprite(sprite_id: String) -> bool:
	return SPRITES.has(sprite_id) or EXTRAS.has(sprite_id) or BossArtLate.PIECES.has(sprite_id) or FoeLooks.has_sprite(sprite_id)


static func loop_fps(sprite_id: String, walking: bool) -> float:
	return float((LOOP_FPS.get(sprite_id, [5.0, 8.0]) as Array)[1 if walking else 0])


## Cuadro de attack/cast de un enemigo. windup va de 0 a 1 durante el aviso; release, tras el golpe.
static func windup_frame(progress: float) -> int:
	return clampi(int(progress * float(RELEASE_FRAME)), 0, RELEASE_FRAME - 1)


static func release_frame(progress: float) -> int:
	return RELEASE_FRAME + clampi(int(progress * float(ACTION_FRAMES - RELEASE_FRAME)), 0, ACTION_FRAMES - RELEASE_FRAME - 1)


## Dibuja en segundo plano todas las animaciones de un jefe y de sus esbirros, para que ni la zona
## ni el combate den tirones. Llamarla varias veces no repite trabajo.
static func warm(boss_id: String, minions: Array[String] = []) -> void:
	if _warmed.has(boss_id) or not BossMotion.is_boss(boss_id):
		return
	_warmed[boss_id] = true
	var jobs: Array[PackedStringArray] = []
	for anim: String in BossMotion.all_anims(boss_id):
		jobs.append(PackedStringArray([boss_id, anim]))
	for minion: String in minions:
		if not _warmed.has(minion):
			_warmed[minion] = true
			for anim: String in anims_of(minion):
				jobs.append(PackedStringArray([minion, anim]))
	_start_job(jobs, "Arte de " + boss_id)


## Lo mismo con el reparto de una zona (y de sus cavernas, que comparten estilo). Primero las posturas
## que se ven al llegar. Se llama al empezar el viaje, con la cortina echada, y de nuevo al cargar.
static func warm_zone(zone_id: String) -> void:
	var ids: Array[String] = []
	for id: String in FoeLooks.looks_of(zone_id):
		if not _warmed.has(id):
			_warmed[id] = true
			ids.append(id)
	if ids.is_empty():
		return
	# Un hilo por criatura: se reparten el trabajo y llegan antes
	for id: String in ids:
		var jobs: Array[PackedStringArray] = []
		for anim: String in anims_of(id):
			jobs.append(PackedStringArray([id, anim]))
		_start_job(jobs, "Arte de " + id)


## Reposo de cada criatura del códice, repartido en unos pocos hilos: su lista las enseña todas a la vez.
static func warm_idles(ids: Array[String]) -> void:
	if _idles_warmed:
		return
	_idles_warmed = true
	for part: int in range(IDLE_JOBS):
		var jobs: Array[PackedStringArray] = []
		for i: int in range(part, ids.size(), IDLE_JOBS):
			jobs.append(PackedStringArray([ids[i], "idle"]))
		_start_job(jobs, "Reposo del códice")


## Corta los dibujos a medias y espera a sus hilos: cerrar el juego con ellos en marcha lo hacía caer.
static func finish() -> void:
	_stop = true
	for task: int in _tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()
	_stop = false
	# Lo que quedó sin dibujar se vuelve a pedir; lo ya hecho no se repite
	_warmed.clear()
	_idles_warmed = false


static func _start_job(jobs: Array[PackedStringArray], title: String) -> void:
	for i: int in range(_tasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_tasks[i]):
			WorkerThreadPool.wait_for_task_completion(_tasks[i])
			_tasks.remove_at(i)
	_tasks.append(WorkerThreadPool.add_task(_warm_job.bind(jobs), false, title))


static func _warm_job(jobs: Array[PackedStringArray]) -> void:
	for job: PackedStringArray in jobs:
		if _stop:
			return
		var key: String = job[0] + ":" + job[1]
		_lock.lock()
		var done: bool = _ready_images.has(key)
		_lock.unlock()
		if done:
			continue
		var images: Array[Image] = _build(job[0], job[1])
		_lock.lock()
		if not _ready_images.has(key):
			_ready_images[key] = images
		_lock.unlock()


## Todas las animaciones que usa una criatura en juego.
static func anims_of(id: String) -> Array[String]:
	if BossMotion.is_boss(id):
		return BossMotion.all_anims(id)
	var out: Array[String] = ["idle", "walk", "cast" if id.begins_with("void_acolyte") else "attack", "hurt", "death"]
	if id.begins_with("volt_leech"):
		out.append_array(["swim", "open"] as Array[String])
	elif id.begins_with("bone_sentinel"):
		out.append_array(["open", "block"] as Array[String])
	elif id.begins_with("glass_scarab"):
		out.append_array(["roll", "open"] as Array[String])
	elif id.begins_with("ink_tome"):
		out.append_array(["glide", "open", "block"] as Array[String])
	return out


static func is_warm(boss_id: String, anim_name: String) -> bool:
	_lock.lock()
	var ok: bool = _ready_images.has(boss_id + ":" + anim_name)
	_lock.unlock()
	return ok


static func build_animation(sprite_id: String, anim_name: String) -> Array[Image]:
	var key: String = sprite_id + ":" + anim_name
	_lock.lock()
	var cached: Variant = _ready_images.get(key)
	if cached != null:
		# PixelArtFactory guarda las texturas: las imágenes ya no hacen falta (queda la marca)
		_ready_images[key] = []
	_lock.unlock()
	if cached != null and not (cached as Array).is_empty():
		var out: Array[Image] = []
		out.assign(cached as Array)
		return out
	return _build(sprite_id, anim_name)


static func _build(sprite_id: String, anim_name: String) -> Array[Image]:
	var out: Array[Image] = []
	match sprite_id:
		"proj_gear":
			return [BossArtDeep.gear_sprite()] as Array[Image]
		"proj_glass", "proj_sting", "proj_page", "boss_wall_glass", "boss_wall_shelf":
			return BossArtLate.piece(sprite_id)
		"boss_eel_segment":
			# De la cabeza a la cola; el último lleva la aleta
			for i: int in range(5):
				out.append(BossArtDeep.eel_segment(float(i) / 4.0, anim_name.ends_with(BossMotion.SUFFIX_P2), i == 4))
			return out
	if FoeLooks.is_shot(sprite_id):
		return [FoeLooks.draw(sprite_id, {})] as Array[Image]
	if BossMotion.is_boss(sprite_id):
		for p: Dictionary in BossMotion.poses(sprite_id, anim_name):
			out.append(_draw(sprite_id, p))
		if anim_name == "death":
			# Al final el cuerpo se vence y se deshace
			for s: Vector3 in [Vector3(1.05, 0.88, 0.0), Vector3(1.10, 0.74, 0.18), Vector3(1.14, 0.62, 0.42), Vector3(1.18, 0.54, 0.70)]:
				var last: Image = PixelBrush.squashed(out[13], s.x, s.y)
				PixelBrush.dissolve(last, s.z)
				out.append(last)
		return out
	if anim_name == "death":
		return _death(sprite_id)
	for p: Dictionary in _poses(sprite_id, anim_name):
		out.append(_draw(sprite_id, p))
	return out


static func _draw(id: String, p: Dictionary) -> Image:
	if FoeLooks.has_look(id):
		return FoeLooks.draw(id, p)
	if FoeLooks.NATIVE.has(id) and FoeLooks.has_look(FoeLooks.look_in(id, "")):
		return FoeLooks.draw(FoeLooks.look_in(id, ""), p)
	match id:
		"spore_crawler":
			return MinionArt.crawler(p)
		"void_acolyte":
			return MinionArt.acolyte(p)
		"coil_drone":
			return MinionArt.drone(p)
		"volt_leech":
			return MinionArt.leech(p)
		"bone_sentinel":
			return MinionArt.sentinel(p)
		"boss_matriarch":
			return BossArt.matriarch(p)
		"boss_colossus":
			return BossArt.colossus(p)
		"boss_seraph":
			return BossArt.seraph(p)
		"boss_eel":
			return BossArtDeep.eel(p)
		"boss_bonewright":
			return BossArtDeep.bonewright(p)
		"boss_scorpion":
			return BossArtLate.scorpion(p)
		"boss_queen":
			return BossArtLate.queen(p)
		"boss_librarian":
			return BossArtLate.librarian(p)
	return BossArt.archon(p)


static func _poses(id: String, anim: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match anim:
		"walk":
			for i: int in range(8):
				out.append({"t": float(i) / 8.0, "move": 1.0})
		"swim":
			for i: int in range(8):
				out.append({"t": float(i) / 8.0, "move": 1.0, "sub": 1.0})
		"roll":
			for i: int in range(8):
				out.append({"t": float(i) / 8.0, "roll": 1.0})
		"glide":
			for i: int in range(8):
				out.append({"t": float(i) / 8.0, "move": 1.0, "sub": 1.0})
		"hurt":
			out.append({"t": 0.1, "hurt": 1.0, "lean": -2.0, "eyes": 2})
			out.append({"t": 0.2, "hurt": 0.5, "lean": -1.0, "eyes": 2})
		"open":
			# Centinela desequilibrado / sanguijuela varada: el momento de pegarle
			for i: int in range(8):
				out.append({"t": float(i) / 8.0, "open": 1.0, "flop": 1.0, "lean": sin(float(i) * TAU / 8.0) * 1.2})
		"block":
			out.append({"t": 0.1, "block": 1.0, "lean": -2.0})
			out.append({"t": 0.2, "block": 0.5, "lean": -1.0})
		"attack", "cast":
			var key: String = "aim" if anim == "cast" else "hit"
			# Tres cuadros de aviso (encoge) y cuatro de descarga (golpe, sostén, vuelta, reposo)
			for i: int in range(ACTION_FRAMES):
				var p: Dictionary = {
					"t": float(i) / 7.0, key: i + 1,
					"wind": [0.45, 0.85, 1.0, 0.0, 0.0, 0.0, 0.0][i],
					"strike": [0.0, 0.0, 0.0, 1.0, 0.8, 0.45, 0.12][i],
				}
				if id.begins_with("volt_leech"):
					# Descarga = salto: sube, planea, cae y se estampa. La altura la pone el juego
					p["rise"] = [0.0, 0.0, 0.0, 6.0, 6.0, 6.0, 0.0][i]
					p["arc"] = [0.0, 0.0, 0.0, -1.0, 0.0, 1.0, 0.0][i]
					p["flop"] = 1.0 if i == 6 else 0.0
					p["strike"] = [0.0, 0.0, 0.0, 0.7, 0.8, 1.0, 1.0][i]
				out.append(p)
		_:
			for i: int in range(8):
				out.append({"t": float(i) / 8.0, "eyes": 1 if i == 6 else 0})
	if id.begins_with("ink_tome"):
		# Cerrado salvo cuando ataca o se queda en blanco
		for i: int in range(out.size()):
			if anim in ["attack", "open"]:
				out[i]["shut"] = 0.45 if anim == "attack" and i in [0, 6] else 0.0
			else:
				out[i]["shut"] = 1.0
	return out


static func _death(id: String) -> Array[Image]:
	var out: Array[Image] = []
	out.append(_draw(id, {"t": 0.1, "hurt": 1.0, "lean": -2.0, "eyes": 2, "dying": 1.0}))
	var limp: Image = _draw(id, {"t": 0.6, "hurt": 0.6, "lean": 1.0, "eyes": 2, "dying": 1.0, "open": 1.0, "flop": 1.0})
	for s: Vector2 in [Vector2(1.10, 0.78), Vector2(1.22, 0.52), Vector2(1.16, 0.60), Vector2(1.26, 0.44)]:
		out.append(PixelBrush.squashed(limp, s.x, s.y))
	for a: float in [0.35, 0.70]:
		var fade: Image = out[4].duplicate() as Image
		PixelBrush.dissolve(fade, a)
		out.append(fade)
	return out
