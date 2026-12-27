class_name HeroMotion
extends RefCounted
## Tablas de animación del héroe: poses, tiempos por frame y posición de las manos.

const ANIMS: Array[String] = ["idle", "walk", "dash", "attack", "attack_up", "thrust", "shoot", "slam", "cast", "raise", "channel", "rend", "signal", "iai", "heave", "hurt", "death", "sit", "eat"]
const ACTIONS: Array[String] = ["attack", "attack_up", "thrust", "shoot", "slam", "cast", "raise", "channel", "rend", "signal", "iai", "heave"]
## Gestos propios de cada tipo de arma (WeaponFamily). Se dibujan al empuñarla.
const WEAPON_ACTIONS: Array[String] = ["sweep", "stab", "pistol", "blast", "throw", "toss", "wand", "staff", "beam"]
## Los que también puede hacer la otra mano: "<acción>_off" es el mismo gesto con los brazos cambiados.
const OFF_ACTIONS: Array[String] = ["attack", "attack_up", "stab", "pistol", "throw", "toss", "wand", "beam"]
## Instante normalizado (0..1) en el que empieza el frame de contacto en todas las acciones.
const STRIKE_AT: float = 0.35
## "<acción>_run" combina el torso de la acción con las piernas del paso: por cada frame de la
## acción hay RUN_LEGS frames seguidos, uno por fase de la zancada.
const RUN_LEGS: int = 4

static var _poses: Dictionary = {}
static var _names: Array[String] = []


## Todas las animaciones, en un orden fijo: por la red viaja su posición en esta lista.
static func names() -> Array[String]:
	if _names.is_empty():
		_names.assign(ANIMS)
		var acts: Array[String] = WEAPON_ACTIONS.duplicate()
		for act: String in OFF_ACTIONS:
			acts.append(act + "_off")
		_names.append_array(acts)
		for act: String in ACTIONS + acts:
			_names.append(act + "_run")
	return _names


static func poses(anim: String) -> Array[HeroPose]:
	if not _poses.has(anim):
		_poses[anim] = _build(anim)
	var out: Array[HeroPose] = []
	out.assign(_poses[anim] as Array)
	return out


static func duration(anim: String) -> float:
	var t: float = 0.0
	for p: HeroPose in poses(anim):
		t += p.time
	return t


## Frame de una animación en bucle a los `time` segundos.
static func loop_frame(anim: String, time: float) -> int:
	return _frame_at(anim, fposmod(time, duration(anim)))


## Frame de una acción según su avance 0..1.
static func action_frame(anim: String, progress: float) -> int:
	return _frame_at(anim, clampf(progress, 0.0, 1.0) * duration(anim))


static func _frame_at(anim: String, t: float) -> int:
	var list: Array[HeroPose] = poses(anim)
	var acc: float = 0.0
	for i: int in range(list.size()):
		acc += list[i].time
		# Margen mínimo para que el borde exacto (p. ej. STRIKE_AT = 0.35) entre ya en el siguiente frame.
		if t + 1e-6 < acc:
			return i
	return list.size() - 1


## Índice del frame de contacto/impacto de una acción (-1 si la animación no tiene).
static func strike_frame(anim: String) -> int:
	var list: Array[HeroPose] = poses(anim)
	for i: int in range(list.size()):
		if list[i].strike:
			return i
	return -1


## Mano (delantera o trasera) respecto al origen del personaje, mirando a la derecha.
static func hand_offset(anim: String, frame: int, front: bool) -> Vector2:
	var list: Array[HeroPose] = poses(anim)
	var p: HeroPose = list[clampi(frame, 0, list.size() - 1)]
	var at: Vector2i = HeroPainter.shoulder(p, front) + (p.hand_front if front else p.hand_back)
	return Vector2(at.x - HeroArt.CX, at.y - HeroArt.GROUND + 1)


## Frame de "<acción>_run" para un frame de la acción y un frame del ciclo de paso (0..7).
static func run_frame(action_idx: int, walk_idx: int) -> int:
	return action_idx * RUN_LEGS + (walk_idx / 2) % RUN_LEGS


static func _build(anim: String) -> Array[HeroPose]:
	if anim.ends_with("_run"):
		return _with_legs(anim.trim_suffix("_run"))
	if anim.ends_with("_off"):
		return _with_other_arm(anim.trim_suffix("_off"))
	match anim:
		"idle":
			return _idle()
		"walk":
			return _walk()
		"sit":
			return _sit()
		"eat":
			return _eat()
	var rows: Array = []
	match anim:
		"dash":
			rows = [
				{"time": 0.05, "body": 3, "lean": 3, "head": Vector2i(1, 0), "foot_back": Vector2i(-5, 2), "foot_front": Vector2i(3, 1), "hand_back": Vector2i(-5, 3), "hand_front": Vector2i(-3, 5), "sway": -7.0, "lift": 4.0, "hair": -3, "wind": true},
				{"time": 0.05, "body": 3, "lean": 4, "head": Vector2i(1, 0), "foot_back": Vector2i(-6, 3), "foot_front": Vector2i(4, 2), "hand_back": Vector2i(-6, 2), "hand_front": Vector2i(-4, 4), "sway": -8.0, "lift": 6.0, "hair": -4, "wind": true},
				{"time": 0.05, "body": 2, "lean": 4, "head": Vector2i(1, 0), "foot_back": Vector2i(-5, 3), "foot_front": Vector2i(5, 1), "hand_back": Vector2i(-5, 1), "hand_front": Vector2i(-3, 4), "sway": -8.0, "lift": 7.0, "hair": -4, "wind": true},
				{"time": 0.06, "body": 3, "lean": 2, "foot_back": Vector2i(-4, 1), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-4, 3), "hand_front": Vector2i(1, 4), "sway": -5.0, "lift": 3.0, "hair": -2, "wind": true},
			]
		"attack":
			# Anticipación (0.00..0.35): carga atrás y eleva el hombro; contacto al 0.35; recuperación pesada.
			rows = [
				{"time": 0.16, "body": 1, "lean": -2, "head": Vector2i(-1, 0), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(0, 0), "hand_back": Vector2i(1, 3), "hand_front": Vector2i(-5, -2), "sway": 3.0, "hair": 2},
				{"time": 0.19, "body": -1, "lean": -2, "head": Vector2i(-1, -1), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 1), "hand_back": Vector2i(-1, 2), "hand_front": Vector2i(-6, -5), "sway": 4.5, "lift": 2.0, "hair": 3},
				{"time": 0.16, "strike": true, "body": 3, "lean": 3, "head": Vector2i(2, 1), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-6, 0), "hand_front": Vector2i(6, 3), "sway": -6.5, "lift": 4.5, "hair": -3, "wind": true},
				{"time": 0.22, "body": 3, "lean": 3, "head": Vector2i(1, 1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-5, 2), "hand_front": Vector2i(5, 6), "sway": -3.5, "lift": 2.5, "hair": -2},
				{"time": 0.15, "body": 2, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(3, 6), "sway": 1.5, "lift": 0.5, "hair": 1},
				{"time": 0.12, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "sway": 1.0},
			]
		"attack_up":
			# Anticipación (0.00..0.35): se agazapa bajo para arrancar el tajo ascendente; contacto al 0.35.
			rows = [
				{"time": 0.15, "body": 3, "lean": -1, "head": Vector2i(0, 1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(2, 3), "hand_front": Vector2i(-3, 6), "sway": 2.0, "hair": 1},
				{"time": 0.20, "body": 4, "lean": 1, "head": Vector2i(1, 1), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-1, 4), "hand_front": Vector2i(-1, 7), "sway": 3.5, "lift": 1.0, "hair": 2},
				{"time": 0.16, "strike": true, "body": -1, "lean": 3, "head": Vector2i(1, -1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(5, 1), "hand_back": Vector2i(-5, 3), "hand_front": Vector2i(6, -5), "sway": -6.0, "lift": 5.0, "hair": -3, "wind": true},
				{"time": 0.22, "body": -2, "lean": 1, "head": Vector2i(0, -1), "foot_back": Vector2i(-3, 1), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-6, 4), "hand_front": Vector2i(5, -6), "sway": -3.0, "lift": 4.0, "hair": -2},
				{"time": 0.15, "body": 1, "lean": 0, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-4, 4), "hand_front": Vector2i(4, -1), "sway": 2.0, "lift": 1.0, "hair": 1},
				{"time": 0.12, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_front": Vector2i(3, 3), "sway": 1.0},
			]
		"thrust":
			# Anticipación (0.00..0.35): carga el peso en el pie trasero; estocada seca al 0.35.
			rows = [
				{"time": 0.15, "body": 2, "lean": -2, "head": Vector2i(-1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(2, 3), "hand_front": Vector2i(-5, 3), "sway": 2.5, "hair": 2},
				{"time": 0.20, "body": 3, "lean": -3, "head": Vector2i(-1, 1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(1, 1), "hand_back": Vector2i(3, 2), "hand_front": Vector2i(-6, 2), "sway": 4.0, "lift": 1.5, "hair": 3},
				{"time": 0.17, "strike": true, "body": 2, "lean": 4, "head": Vector2i(2, 0), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(6, 0), "hand_back": Vector2i(-6, 0), "hand_front": Vector2i(5, 1), "sway": -7.5, "lift": 4.0, "hair": -4, "wind": true},
				{"time": 0.21, "body": 2, "lean": 4, "head": Vector2i(1, 0), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(6, 0), "hand_back": Vector2i(-5, 2), "hand_front": Vector2i(5, 2), "sway": -3.5, "lift": 2.0, "hair": -2},
				{"time": 0.15, "body": 1, "lean": 1, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-3, 3), "hand_front": Vector2i(3, 4), "sway": 2.0, "hair": 1},
				{"time": 0.12, "sway": 1.0},
			]
		"shoot":
			# Anticipación (0.00..0.35): afianza postura y apunta; retroceso seco al 0.35; recuperación firme.
			rows = [
				{"time": 0.16, "body": 1, "lean": 1, "head": Vector2i(1, 0), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(3, 3), "hand_front": Vector2i(5, 1), "sway": -1.0},
				{"time": 0.19, "body": 2, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(4, 2), "hand_front": Vector2i(6, 1), "sway": -2.0, "hair": -1},
				{"time": 0.17, "strike": true, "body": 1, "lean": -3, "head": Vector2i(-2, -1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(2, 1), "hand_back": Vector2i(1, 1), "hand_front": Vector2i(2, -3), "sway": 5.5, "lift": 3.0, "hair": 3},
				{"time": 0.21, "body": 2, "lean": -2, "head": Vector2i(-1, 0), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(2, 2), "hand_front": Vector2i(3, -1), "sway": 3.0, "lift": 1.5, "hair": 2},
				{"time": 0.15, "body": 1, "lean": 0, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(1, 4), "hand_front": Vector2i(4, 2), "sway": -1.0},
				{"time": 0.12, "sway": -0.5},
			]
		"slam":
			# Anticipación (0.00..0.35): flexión y salto corto con ambos pies en el aire; caída y golpe al 0.35.
			rows = [
				{"time": 0.14, "body": 3, "lean": -1, "head": Vector2i(0, 1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(2, 0), "hand_front": Vector2i(-2, -4), "sway": 2.0, "lift": -1.0, "hair": 1},
				{"time": 0.21, "body": -3, "lean": -1, "head": Vector2i(0, -1), "foot_back": Vector2i(-2, 4), "foot_front": Vector2i(2, 4), "hand_back": Vector2i(-3, -6), "hand_front": Vector2i(2, -7), "sway": 1.5, "lift": 5.0, "hair": 2},
				{"time": 0.18, "strike": true, "body": 4, "lean": 3, "head": Vector2i(2, 2), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(6, 7), "hand_front": Vector2i(5, 7), "sway": -5.5, "lift": 6.5, "hair": -3, "wind": true},
				{"time": 0.21, "body": 4, "lean": 2, "head": Vector2i(1, 1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(5, 7), "hand_front": Vector2i(4, 7), "sway": -2.0, "lift": 2.5, "hair": -1},
				{"time": 0.14, "body": 2, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(2, 5), "hand_front": Vector2i(2, 5), "sway": 1.5, "hair": 1},
				{"time": 0.12, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "sway": 0.5},
			]
		"sweep":
			# Barrido a dos manos: gira todo el cuerpo atrás, y el peso del arma lo arrastra al pasar.
			rows = [
				{"time": 0.14, "body": 2, "lean": -2, "head": Vector2i(0, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(1, 3), "hand_front": Vector2i(-6, 2), "sway": 4.0, "hair": 2},
				{"time": 0.21, "body": 3, "lean": -3, "head": Vector2i(-1, 0), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(2, 1), "hand_back": Vector2i(-1, 1), "hand_front": Vector2i(-7, 0), "sway": 6.0, "lift": 2.0, "hair": 3},
				{"time": 0.17, "strike": true, "body": 3, "lean": 3, "head": Vector2i(1, 1), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(6, 0), "hand_back": Vector2i(8, 3), "hand_front": Vector2i(5, 2), "sway": -8.0, "lift": 5.0, "hair": -4, "wind": true},
				{"time": 0.22, "body": 4, "lean": 4, "head": Vector2i(2, 1), "foot_back": Vector2i(-5, 1), "foot_front": Vector2i(6, 0), "hand_back": Vector2i(8, 5), "hand_front": Vector2i(2, 5), "sway": -6.0, "lift": 4.0, "hair": -3, "wind": true},
				{"time": 0.15, "body": 3, "lean": 2, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(5, 6), "hand_front": Vector2i(1, 6), "sway": 3.0, "lift": 1.0, "hair": 2},
				{"time": 0.11, "body": 1, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(1, 5), "hand_front": Vector2i(1, 5), "sway": 1.0},
			]
		"stab":
			# Puñalada corta: se encoge, pica y recoge el brazo enseguida.
			rows = [
				{"time": 0.17, "body": 2, "lean": 0, "head": Vector2i(1, 0), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(4, 1), "hand_front": Vector2i(-3, 4), "sway": 1.0, "hair": 1},
				{"time": 0.18, "body": 3, "lean": -1, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(1, 1), "hand_back": Vector2i(4, 0), "hand_front": Vector2i(-4, 3), "sway": 2.0, "hair": 1},
				{"time": 0.12, "strike": true, "body": 1, "lean": 4, "head": Vector2i(1, 0), "foot_back": Vector2i(-4, 1), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-3, 3), "hand_front": Vector2i(7, 0), "sway": -5.0, "lift": 2.0, "hair": -3, "wind": true},
				{"time": 0.18, "body": 2, "lean": 1, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(2, 2), "hand_front": Vector2i(0, 3), "sway": -1.0, "hair": -1},
				{"time": 0.2, "body": 1, "lean": 0, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(2, 3), "hand_front": Vector2i(1, 4), "sway": 1.0},
				{"time": 0.15, "foot_back": Vector2i(-1, 0), "sway": 0.5},
			]
		"pistol":
			# Pistola: de perfil y con un solo brazo; la otra mano atrás y el cañón salta.
			rows = [
				{"time": 0.15, "body": 0, "lean": -1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-3, 3), "hand_front": Vector2i(2, 3), "sway": 0.5},
				{"time": 0.2, "body": 0, "lean": -1, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-4, 2), "hand_front": Vector2i(6, -1), "sway": 0.0},
				{"time": 0.12, "strike": true, "body": 0, "lean": -2, "head": Vector2i(0, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-5, 2), "hand_front": Vector2i(5, -5), "sway": 2.5, "lift": 1.0, "hair": 1},
				{"time": 0.2, "body": 0, "lean": -2, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-4, 3), "hand_front": Vector2i(5, -3), "sway": 1.0},
				{"time": 0.18, "body": 0, "lean": -1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(5, 1), "sway": -0.5},
				{"time": 0.15, "hand_front": Vector2i(3, 4), "sway": 0.0},
			]
		"blast":
			# Escopeta o cañón a la cadera: el disparo levanta al tirador y lo echa atrás.
			rows = [
				{"time": 0.15, "body": 3, "lean": 1, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(6, 5), "hand_front": Vector2i(1, 5), "sway": -1.0},
				{"time": 0.2, "body": 4, "lean": 3, "head": Vector2i(1, 0), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(8, 4), "hand_front": Vector2i(2, 4), "sway": -2.0, "hair": -1},
				{"time": 0.16, "strike": true, "body": -1, "lean": -4, "head": Vector2i(-2, -1), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(1, 3), "hand_back": Vector2i(6, 1), "hand_front": Vector2i(-2, 1), "sway": 8.0, "lift": 6.0, "hair": 4, "wind": true},
				{"time": 0.2, "body": 2, "lean": -4, "head": Vector2i(-1, 0), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(0, 1), "hand_back": Vector2i(5, 3), "hand_front": Vector2i(-2, 3), "sway": 5.0, "lift": 3.0, "hair": 3},
				{"time": 0.17, "body": 3, "lean": -1, "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(5, 5), "hand_front": Vector2i(0, 5), "sway": -2.0},
				{"time": 0.12, "body": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(2, 5), "hand_front": Vector2i(1, 5), "sway": -0.5},
			]
		"throw":
			# Lanzamiento por encima del hombro: el brazo sube, y acaba cruzado y bajo.
			rows = [
				{"time": 0.15, "body": 1, "lean": -1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(4, 2), "hand_front": Vector2i(-3, -2), "sway": 1.5, "hair": 1},
				{"time": 0.2, "body": 0, "lean": -3, "head": Vector2i(0, -1), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 3), "hand_back": Vector2i(6, 0), "hand_front": Vector2i(-5, -7), "sway": 4.0, "lift": 2.0, "hair": 2},
				{"time": 0.12, "strike": true, "body": 2, "lean": 3, "head": Vector2i(1, 0), "foot_back": Vector2i(-5, 1), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-4, 3), "hand_front": Vector2i(7, -2), "sway": -6.0, "lift": 3.0, "hair": -3, "wind": true},
				{"time": 0.2, "body": 3, "lean": 4, "head": Vector2i(1, 1), "foot_back": Vector2i(-5, 2), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-5, 2), "hand_front": Vector2i(3, 7), "sway": -3.0, "lift": 2.0, "hair": -2},
				{"time": 0.2, "body": 2, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(0, 6), "sway": 1.5, "hair": 1},
				{"time": 0.13, "foot_back": Vector2i(-1, 0), "sway": 0.5},
			]
		"toss":
			# Búmeran: se enrosca de lado, lo suelta en abanico y aguarda con el brazo abierto.
			rows = [
				{"time": 0.15, "body": 2, "lean": -1, "head": Vector2i(1, 0), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-3, 3), "hand_front": Vector2i(-6, 4), "sway": 3.0, "hair": 1},
				{"time": 0.2, "body": 3, "lean": -3, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-5, 1), "hand_front": Vector2i(-8, 2), "sway": 5.5, "lift": 1.0, "hair": 2},
				{"time": 0.14, "strike": true, "body": 1, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-6, 1), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-6, -1), "hand_front": Vector2i(8, 1), "sway": -8.0, "lift": 5.0, "hair": -3, "wind": true},
				{"time": 0.24, "body": 0, "lean": 1, "head": Vector2i(1, -1), "foot_back": Vector2i(-4, 2), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-6, 1), "hand_front": Vector2i(7, -3), "sway": -3.0, "lift": 3.0, "hair": -1},
				{"time": 0.15, "body": 0, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-4, 3), "hand_front": Vector2i(6, -1), "sway": 1.0},
				{"time": 0.12, "hand_front": Vector2i(4, 3), "sway": 0.5},
			]
		"wand":
			# Varita, orbe o grimorio: la alza junto a la cara y la baja de un toque seco.
			rows = [
				{"time": 0.16, "body": 0, "lean": 0, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(2, -2), "sway": 0.5, "charge": 1},
				{"time": 0.19, "body": -1, "lean": -1, "head": Vector2i(0, -1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-4, 3), "hand_front": Vector2i(1, -6), "sway": 1.5, "lift": 1.0, "hair": 1, "charge": 2},
				{"time": 0.14, "strike": true, "body": 1, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-5, 1), "hand_front": Vector2i(7, 0), "sway": -4.0, "lift": 2.5, "hair": -2},
				{"time": 0.21, "body": 1, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-4, 2), "hand_front": Vector2i(6, 2), "sway": -1.5, "lift": 1.0, "hair": -1},
				{"time": 0.18, "body": 0, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(4, 3), "sway": 1.0},
				{"time": 0.12, "sway": 0.5},
			]
		"staff":
			# Bastón a dos manos: lo levanta en vertical y descarga todo el cuerpo hacia delante.
			rows = [
				{"time": 0.15, "body": 1, "lean": -1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(6, 3), "hand_front": Vector2i(0, 1), "sway": 1.5, "charge": 1},
				{"time": 0.2, "body": -2, "lean": -2, "head": Vector2i(0, -1), "foot_back": Vector2i(-2, 1), "foot_front": Vector2i(2, 1), "hand_back": Vector2i(7, -2), "hand_front": Vector2i(0, -6), "sway": 3.5, "lift": 3.0, "hair": 2, "charge": 3, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.17, "strike": true, "body": 3, "lean": 3, "head": Vector2i(1, 0), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(8, 3), "hand_front": Vector2i(5, 0), "sway": -6.5, "lift": 6.0, "hair": -3, "wind": true, "charge": 3},
				{"time": 0.22, "body": 2, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(8, 3), "hand_front": Vector2i(5, 1), "sway": -4.0, "lift": 4.0, "hair": -2, "charge": 1},
				{"time": 0.14, "body": 1, "lean": 0, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(5, 4), "hand_front": Vector2i(3, 3), "sway": 1.5, "lift": 1.0},
				{"time": 0.12, "body": 0, "hand_back": Vector2i(1, 4), "sway": 0.5},
			]
		"beam":
			# Rayo: planta los pies, sujeta el arma con las dos manos y aguanta el empuje.
			rows = [
				{"time": 0.16, "body": 2, "lean": 0, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(6, 3), "hand_front": Vector2i(1, 3), "sway": 1.0, "charge": 1},
				{"time": 0.19, "body": 3, "lean": -1, "head": Vector2i(0, 1), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(6, 2), "hand_front": Vector2i(0, 2), "sway": 2.0, "charge": 2},
				{"time": 0.18, "strike": true, "body": 3, "lean": -2, "head": Vector2i(0, 0), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(9, 1), "hand_front": Vector2i(6, 0), "sway": 6.0, "lift": 6.0, "hair": 3, "wind": true},
				{"time": 0.24, "body": 4, "lean": -2, "head": Vector2i(0, 1), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(9, 1), "hand_front": Vector2i(5, 1), "sway": 7.0, "lift": 7.0, "hair": 4, "wind": true},
				{"time": 0.12, "body": 2, "lean": -1, "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(6, 3), "hand_front": Vector2i(3, 3), "sway": 2.0, "lift": 2.0, "hair": 1},
				{"time": 0.11, "body": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(1, 5), "sway": 0.5},
			]
		"cast":
			# Anticipación (0.00..0.35): recoge energía con ojos cerrados; estallido hacia fuera al 0.35.
			rows = [
				{"time": 0.16, "body": 2, "lean": -1, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "head": Vector2i(0, 1), "hand_back": Vector2i(4, 4), "hand_front": Vector2i(-3, 4), "sway": 1.5, "charge": 1, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.19, "body": 3, "lean": -2, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "head": Vector2i(-1, 1), "hand_back": Vector2i(3, 1), "hand_front": Vector2i(-2, 1), "sway": 3.0, "lift": 2.0, "charge": 2, "hair": 2, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.18, "strike": true, "body": -2, "lean": 2, "head": Vector2i(1, -1), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-5, -6), "hand_front": Vector2i(6, -6), "sway": -5.5, "lift": 6.0, "charge": 3, "hair": -3, "wind": true},
				{"time": 0.21, "body": -1, "lean": 1, "head": Vector2i(0, -1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-5, -4), "hand_front": Vector2i(6, -3), "sway": -2.0, "lift": 4.0, "charge": 3, "hair": -1},
				{"time": 0.14, "body": 1, "lean": 0, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-3, 2), "hand_front": Vector2i(4, 2), "sway": 2.0, "lift": 1.5, "charge": 1, "hair": 1},
				{"time": 0.12, "body": 0, "hand_back": Vector2i(-2, 4), "hand_front": Vector2i(2, 4), "sway": 1.0},
			]
		"hurt":
			rows = [
				{"time": 0.08, "body": 1, "lean": -2, "head": Vector2i(-1, 0), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 2), "hand_back": Vector2i(-4, 1), "hand_front": Vector2i(5, 0), "sway": 3.0, "lift": 2.0, "hair": 3, "eyes": HeroPose.Eyes.PAIN},
				{"time": 0.08, "body": 2, "lean": -1, "head": Vector2i(0, 1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-1, 4), "hand_front": Vector2i(-2, 4), "sway": 2.0, "hair": 1, "eyes": HeroPose.Eyes.PAIN},
				{"time": 0.06, "body": 1, "foot_back": Vector2i(-1, 0), "hand_front": Vector2i(1, 5), "sway": -1.0},
			]
		"death":
			rows = [
				{"time": 0.12, "body": 1, "lean": -2, "head": Vector2i(-1, -1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 2), "hand_back": Vector2i(-5, -1), "hand_front": Vector2i(5, -2), "sway": 3.0, "lift": 3.0, "hair": 3, "eyes": HeroPose.Eyes.PAIN},
				{"time": 0.14, "body": 2, "lean": -1, "head": Vector2i(0, 1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(2, 4), "hand_front": Vector2i(-3, 3), "sway": 1.0, "hair": 1, "eyes": HeroPose.Eyes.PAIN},
				{"time": 0.14, "body": 5, "kneel": true, "head": Vector2i(1, 1), "hand_back": Vector2i(1, 5), "hand_front": Vector2i(-1, 5), "sway": -1.0, "lift": 5.0, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.16, "body": 6, "lean": 1, "kneel": true, "head": Vector2i(1, 2), "hand_back": Vector2i(-2, 5), "hand_front": Vector2i(2, 5), "sway": 1.0, "lift": 6.0, "hair": 1, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.08, "turn": 1, "drop": 3, "hand_back": Vector2i(-4, 1), "hand_front": Vector2i(4, 1), "sway": 2.0, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.08, "turn": 1, "drop": 0, "hand_back": Vector2i(-3, 3), "hand_front": Vector2i(4, 2), "sway": -2.0, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.07, "turn": 1, "drop": 1, "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(3, 3), "sway": 1.0, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.40, "turn": 1, "drop": 0, "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(3, 4), "eyes": HeroPose.Eyes.SHUT},
			]
	if rows.is_empty():
		rows = _ultimate(anim)
	var out: Array[HeroPose] = []
	for r: Dictionary in rows:
		out.append(HeroPose.make(r))
	return out


# --- Gestos de las habilidades culminantes (HABILIDADES) ----------------------------
# Como en las demás acciones, el frame de contacto empieza al 35 % del gesto.
static func _ultimate(anim: String) -> Array:
	match anim:
		"raise":
			# Campana del Alba: recoge la cuerda del suelo y tira de ella con los dos brazos al cielo.
			return [
				{"time": 0.15, "body": 4, "lean": 2, "head": Vector2i(1, 2), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(4, 7), "hand_front": Vector2i(3, 7), "sway": -1.0, "charge": 1, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.20, "body": 0, "lean": 0, "head": Vector2i(0, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(3, -1), "hand_front": Vector2i(1, -1), "sway": 1.0, "lift": 2.0, "charge": 2, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.24, "strike": true, "body": -3, "lean": -1, "head": Vector2i(-1, -1), "foot_back": Vector2i(-3, 1), "foot_front": Vector2i(3, 1), "hand_back": Vector2i(-1, -9), "hand_front": Vector2i(2, -9), "sway": 4.0, "lift": 7.0, "charge": 3, "hair": 2, "wind": true},
				{"time": 0.20, "body": -2, "lean": -1, "head": Vector2i(-1, -1), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-4, -8), "hand_front": Vector2i(5, -8), "sway": -3.0, "lift": 5.0, "charge": 3, "hair": -1, "wind": true},
				{"time": 0.12, "body": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-4, 0), "hand_front": Vector2i(4, 0), "sway": 1.0, "lift": 1.0},
				{"time": 0.09, "sway": 0.5},
			]
		"channel":
			# Rayo Prismático: junta las palmas y las empuja al frente, clavando el pie de atrás.
			return [
				{"time": 0.15, "body": 2, "lean": -2, "head": Vector2i(-1, 1), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(1, 3), "hand_front": Vector2i(-4, 3), "sway": 2.0, "charge": 2, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.20, "body": 3, "lean": -3, "head": Vector2i(-1, 1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(0, 2), "hand_front": Vector2i(-6, 2), "sway": 4.0, "lift": 1.0, "charge": 3, "hair": 2, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.22, "strike": true, "body": 2, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(8, 0), "hand_front": Vector2i(6, -1), "sway": 6.0, "lift": 6.0, "charge": 3, "hair": 4, "wind": true},
				{"time": 0.22, "body": 3, "lean": 1, "head": Vector2i(0, 0), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(8, 1), "hand_front": Vector2i(6, 0), "sway": 7.0, "lift": 7.0, "charge": 3, "hair": 3, "wind": true},
				{"time": 0.12, "body": 1, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(2, 3), "hand_front": Vector2i(4, 3), "sway": 2.0, "lift": 1.0},
				{"time": 0.09, "sway": 0.5},
			]
		"rend":
			# Fauces del Abismo: abre los brazos de par en par y cierra las garras de golpe.
			return [
				{"time": 0.15, "body": 1, "lean": 1, "head": Vector2i(0, 1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(3, 3), "hand_front": Vector2i(-1, 3), "sway": 1.0, "charge": 1},
				{"time": 0.20, "body": -2, "lean": -2, "head": Vector2i(-1, -1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-7, -5), "hand_front": Vector2i(7, -6), "sway": 3.0, "lift": 6.0, "charge": 3, "hair": 2, "wind": true},
				{"time": 0.20, "strike": true, "body": 4, "lean": 3, "head": Vector2i(2, 1), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(7, 3), "hand_front": Vector2i(4, 5), "sway": -5.0, "lift": 4.0, "charge": 2, "hair": -3, "wind": true},
				{"time": 0.22, "body": 4, "lean": 3, "head": Vector2i(1, 1), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(6, 4), "hand_front": Vector2i(3, 6), "sway": -2.0, "lift": 2.0, "charge": 1, "hair": -1},
				{"time": 0.13, "body": 1, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-1, 4), "hand_front": Vector2i(2, 5), "sway": 1.0},
				{"time": 0.10, "sway": 0.5},
			]
		"signal":
			# Expreso de Chatarra: alza el brazo de guardagujas y lo baja señalando la vía.
			return [
				{"time": 0.15, "body": 1, "lean": -1, "head": Vector2i(0, 0), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-2, 4), "hand_front": Vector2i(1, -2), "sway": 1.0},
				{"time": 0.20, "body": -2, "lean": -1, "head": Vector2i(-1, -1), "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 1), "hand_back": Vector2i(-2, 3), "hand_front": Vector2i(0, -10), "sway": 2.0, "lift": 1.0, "hair": 1},
				{"time": 0.20, "strike": true, "body": 2, "lean": 3, "head": Vector2i(2, 0), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-5, 2), "hand_front": Vector2i(7, -1), "sway": -6.0, "lift": 4.0, "hair": -3, "wind": true},
				{"time": 0.24, "body": 2, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-4, 3), "hand_front": Vector2i(7, 0), "sway": -7.0, "lift": 5.0, "hair": -4, "wind": true},
				{"time": 0.12, "body": 1, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-2, 4), "hand_front": Vector2i(4, 3), "sway": 1.0},
				{"time": 0.09, "sway": 0.5},
			]
		"iai":
			# Corte Único: agazapado con la mano en la vaina, un solo tajo y quieto con el brazo tendido.
			return [
				{"time": 0.15, "body": 4, "lean": 1, "head": Vector2i(1, 1), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(0, 5), "hand_front": Vector2i(-7, 5), "sway": 0.0, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.20, "body": 5, "lean": 2, "head": Vector2i(1, 2), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-1, 5), "hand_front": Vector2i(-8, 5), "sway": -0.5, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.14, "strike": true, "body": 4, "lean": 5, "head": Vector2i(2, 0), "foot_back": Vector2i(-8, 0), "foot_front": Vector2i(7, 0), "hand_back": Vector2i(-8, 2), "hand_front": Vector2i(8, -3), "sway": -8.0, "lift": 7.0, "hair": -4, "wind": true},
				{"time": 0.30, "body": 4, "lean": 5, "head": Vector2i(1, 1), "foot_back": Vector2i(-8, 0), "foot_front": Vector2i(7, 0), "hand_back": Vector2i(-8, 3), "hand_front": Vector2i(8, -4), "sway": -2.0, "lift": 2.0, "hair": -1, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.12, "body": 2, "lean": 1, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-2, 4), "hand_front": Vector2i(-3, 5), "sway": 1.0},
				{"time": 0.09, "sway": 0.5},
			]
		"heave":
			# Montaña a Cuestas: hunde las manos en el suelo, sube la mole sobre la cabeza y la lanza.
			return [
				{"time": 0.15, "body": 6, "lean": 2, "head": Vector2i(1, 2), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(6, 8), "hand_front": Vector2i(3, 8), "sway": -1.0, "eyes": HeroPose.Eyes.PAIN},
				{"time": 0.20, "body": 0, "lean": -2, "head": Vector2i(-1, 1), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(2, -8), "hand_front": Vector2i(-2, -8), "sway": 3.0, "lift": 1.0, "hair": 1, "eyes": HeroPose.Eyes.PAIN},
				{"time": 0.18, "strike": true, "body": 2, "lean": 5, "head": Vector2i(2, 1), "foot_back": Vector2i(-7, 1), "foot_front": Vector2i(6, 0), "hand_back": Vector2i(6, -4), "hand_front": Vector2i(8, -3), "sway": -7.0, "lift": 5.0, "hair": -3, "wind": true},
				{"time": 0.24, "body": 4, "lean": 5, "head": Vector2i(2, 1), "foot_back": Vector2i(-6, 0), "foot_front": Vector2i(6, 0), "hand_back": Vector2i(5, 5), "hand_front": Vector2i(6, 4), "sway": -3.0, "lift": 3.0, "hair": -2},
				{"time": 0.13, "body": 2, "lean": 1, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-1, 5), "hand_front": Vector2i(2, 5), "sway": 1.0},
				{"time": 0.10, "sway": 0.5},
			]
	return []


static func _with_other_arm(action: String) -> Array[HeroPose]:
	var out: Array[HeroPose] = []
	for p: HeroPose in poses(action):
		var q: HeroPose = HeroPose.new()
		for prop: Dictionary in p.get_property_list():
			if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				q.set(prop["name"], p.get(prop["name"]))
		# El hombro trasero queda más atrás: el brazo que golpea se estira un poco más
		q.hand_back = p.hand_front + Vector2i(2 if p.strike else 0, 0)
		q.hand_front = p.hand_back
		out.append(q)
	return out


static func _with_legs(action: String) -> Array[HeroPose]:
	var steps: Array[HeroPose] = poses("walk")
	var out: Array[HeroPose] = []
	for top: HeroPose in poses(action):
		for i: int in range(RUN_LEGS):
			var step: HeroPose = steps[i * 2]
			var airborne: bool = top.foot_front.y >= 3 and top.foot_back.y >= 3
			out.append(HeroPose.make({
				"time": top.time / float(RUN_LEGS),
				"body": top.body if airborne else clampi(top.body + step.body, -2, 4),
				"lean": top.lean, "head": top.head,
				"foot_front": top.foot_front if airborne else step.foot_front,
				"foot_back": top.foot_back if airborne else step.foot_back,
				"hand_front": top.hand_front, "hand_back": top.hand_back,
				"sway": top.sway - 2.0, "lift": top.lift, "hair": top.hair - 1,
				"eyes": top.eyes, "charge": top.charge, "wind": top.wind, "strike": top.strike,
			}))
	return out


# La cabeza, las manos y la capa siguen al torso con un frame de retraso: eso da el peso.
static func _idle() -> Array[HeroPose]:
	var chest: Array[int] = [0, 0, 0, 1, 1, 1, 1, 0, 0, 0]
	var skull: Array[int] = [0, 0, 0, 0, 1, 1, 1, 1, 0, 0]
	var arms: Array[int] = [0, 0, 1, 1, 1, 1, 1, 1, 0, 0]
	var cape: Array[float] = [0.0, 0.7, 1.0, 0.6, 0.0, -0.6, -1.0, -0.8, -0.4, 0.0]
	var times: Array[float] = [0.22, 0.18, 0.16, 0.16, 0.24, 0.20, 0.16, 0.16, 0.09, 0.22]
	var out: Array[HeroPose] = []
	for i: int in range(times.size()):
		out.append(HeroPose.make({
			"time": times[i], "body": chest[i], "head": Vector2i(0, skull[i] - chest[i]),
			"hand_back": Vector2i(-2, 5 + arms[i] - chest[i]), "hand_front": Vector2i(2, 5 + arms[i] - chest[i]),
			"sway": cape[i], "hair": 1 if i in [2, 3] else 0,
			"eyes": HeroPose.Eyes.SHUT if i == 8 else HeroPose.Eyes.OPEN,
		}))
	return out


# Ciclo de 8: contacto, recepción, paso, impulso, y lo mismo con el otro pie.
static func _walk() -> Array[HeroPose]:
	var stride: Array[int] = [3, 2, 0, -2, -3, -2, 0, 2]
	var raise: Array[int] = [0, 0, 0, 0, 1, 3, 3, 2]
	var body: Array[int] = [0, 1, 0, -1, 0, 1, 0, -1]
	var out: Array[HeroPose] = []
	for i: int in range(8):
		var j: int = (i + 4) % 8
		out.append(HeroPose.make({
			"time": 0.075 if body[i] == 1 else 0.09,
			"body": body[i], "lean": 1, "head": Vector2i(0, 1 if body[i] == -1 else 0),
			"foot_front": Vector2i(stride[i], raise[i]), "foot_back": Vector2i(stride[j], raise[j]),
			"hand_front": Vector2i(1 - stride[i], 5 - (1 if absi(stride[i]) == 3 else 0)),
			"hand_back": Vector2i(-1 - stride[j], 5 - (1 if absi(stride[j]) == 3 else 0)),
			"sway": -3.0 + sin(TAU * float(i) / 4.0) * 1.2, "lift": 1.0 if body[i] == 1 else 0.0,
			"hair": -1 if body[i] != 1 else -2,
		}))
	return out


# Sentado en taburete bajo: respiración tranquila y parpadeo ocasional.
static func _sit() -> Array[HeroPose]:
	var rows: Array = [
		{"time": 0.42, "sit": true, "body": 2, "lean": 0, "head": Vector2i(0, 0), "hand_back": Vector2i(1, 5), "hand_front": Vector2i(2, 5), "sway": -1.2},
		{"time": 0.34, "sit": true, "body": 3, "lean": 0, "head": Vector2i(0, -1), "hand_back": Vector2i(1, 4), "hand_front": Vector2i(2, 4), "sway": -1.5},
		{"time": 0.14, "sit": true, "body": 3, "lean": 0, "head": Vector2i(0, 0), "hand_back": Vector2i(1, 5), "hand_front": Vector2i(2, 5), "sway": -1.3, "eyes": HeroPose.Eyes.SHUT},
		{"time": 0.36, "sit": true, "body": 2, "lean": 0, "head": Vector2i(0, 0), "hand_back": Vector2i(1, 5), "hand_front": Vector2i(2, 5), "sway": -1.0, "hair": 1},
	]
	var out: Array[HeroPose] = []
	for r: Dictionary in rows:
		out.append(HeroPose.make(r))
	return out


# Sentado, comiendo con ganas: mano al plato, bocado a la boca y masticado rítmico.
static func _eat() -> Array[HeroPose]:
	var rows: Array = [
		{"time": 0.11, "sit": true, "body": 3, "lean": 2, "head": Vector2i(1, 1), "hand_back": Vector2i(2, 5), "hand_front": Vector2i(6, 4), "sway": -2.0},
		{"time": 0.10, "sit": true, "body": 3, "lean": 2, "head": Vector2i(1, 0), "hand_back": Vector2i(2, 5), "hand_front": Vector2i(5, 1), "sway": -1.6},
		{"time": 0.11, "sit": true, "body": 2, "lean": 1, "head": Vector2i(0, -1), "hand_back": Vector2i(1, 5), "hand_front": Vector2i(0, -2), "sway": -1.0},
		{"time": 0.12, "sit": true, "body": 2, "lean": 1, "head": Vector2i(1, 0), "hand_back": Vector2i(1, 5), "hand_front": Vector2i(-1, -1), "sway": -0.8, "eyes": HeroPose.Eyes.SHUT},
		{"time": 0.10, "sit": true, "body": 2, "lean": 0, "head": Vector2i(0, 1), "hand_back": Vector2i(2, 5), "hand_front": Vector2i(2, 3), "sway": -1.2, "eyes": HeroPose.Eyes.SHUT},
		{"time": 0.10, "sit": true, "body": 1, "lean": 0, "head": Vector2i(0, 0), "hand_back": Vector2i(2, 4), "hand_front": Vector2i(4, 4), "sway": -1.5, "hair": 1},
		{"time": 0.11, "sit": true, "body": 2, "lean": 1, "head": Vector2i(0, 1), "hand_back": Vector2i(2, 5), "hand_front": Vector2i(5, 4), "sway": -1.6, "eyes": HeroPose.Eyes.SHUT},
		{"time": 0.10, "sit": true, "body": 3, "lean": 2, "head": Vector2i(1, 0), "hand_back": Vector2i(2, 5), "hand_front": Vector2i(6, 3), "sway": -2.0},
	]
	var out: Array[HeroPose] = []
	for r: Dictionary in rows:
		out.append(HeroPose.make(r))
	return out
