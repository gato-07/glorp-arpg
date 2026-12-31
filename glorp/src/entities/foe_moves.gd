class_name FoeMoves
extends RefCounted
## Comportamiento de los enemigos con estados propios que no caben en Enemy: Escarabajo de Vidrio
## (`glass_scarab`), Avispa de Ámbar (`amber_wasp`) y Tomo de Tinta (`ink_tome`). El reloj, el aviso y
## el estado son los de Enemy; aquí solo se decide el paso siguiente. Cada paso devuelve hacia dónde
## se mueve (en veces su velocidad).

const TYPES: Array[String] = ["glass_scarab", "amber_wasp", "ink_tome"]
## Vida, daño y experiencia: [a nivel 0, por nivel]. Con su recarga y sus pausas presionan por segundo
## lo mismo que los demás.
const STATS: Dictionary = {
	"glass_scarab": {"hp": [48.0, 16.0], "damage": [11.0, 3.8], "xp": [36, 9], "speed": 42.0, "aggro": 160.0, "rest": 1.5, "type": GameEnums.DamageType.PHYSICAL},
	"amber_wasp": {"hp": [27.0, 10.5], "damage": [8.0, 3.0], "xp": [30, 8], "speed": 74.0, "aggro": 170.0, "rest": 1.35, "type": GameEnums.DamageType.PHYSICAL},
	"ink_tome": {"hp": [38.0, 13.0], "damage": [9.0, 3.2], "xp": [34, 9], "speed": 34.0, "aggro": 165.0, "rest": 1.5, "type": GameEnums.DamageType.DARK_MAGIC},
}
const HOME: Dictionary = {"glass_scarab": "crawl", "amber_wasp": "hover", "ink_tome": "shut"}

## Escarabajo: aviso hecho bola, carrera en línea y rato volcado (más si se estampa contra un muro).
const ROLL_WINDUP: float = 0.62
const ROLL_LENGTH: float = 128.0
const ROLL_SPEED: float = 235.0
const ROLL_RANGE: float = 104.0
const ROLL_HALF: float = 9.0
const FLIP_TIME: float = 1.25
const FLIP_CRASH: float = 1.85
## Avispa: ronda en alto, marca el suelo, pica y se aleja antes de volver.
const WASP_HEIGHT: float = 15.0
const WASP_WINDUP: float = 0.52
const WASP_DIVE: float = 0.38
const WASP_RADIUS: float = 17.0
const WASP_RANGE: float = 122.0
const WASP_AWAY: float = 0.95
## Tomo: cerrado encaja poco; abierto lanza páginas y luego queda en blanco un momento.
const TOME_WINDUP: float = 0.58
const TOME_PAGES: int = 3
const TOME_FAN: float = 0.30
const TOME_OPEN: float = 1.15
const TOME_GLIDE: float = 0.85
const TOME_GLIDE_SPEED: float = 3.1
const TOME_RANGE: float = 145.0
const SHUT_MULT: float = 0.45
const PAGE_SPEED: float = 118.0


static func has(type: String) -> bool:
	return TYPES.has(type)


static func apply_stats(e: Enemy) -> void:
	var s: Dictionary = STATS[e.enemy_type]
	var lvl: float = float(e.enemy_level)
	e.max_hp = float(s["hp"][0]) + lvl * float(s["hp"][1])
	e.attack_damage = float(s["damage"][0]) + lvl * float(s["damage"][1])
	e.xp_reward = int(s["xp"][0]) + e.enemy_level * int(s["xp"][1])
	e.move_speed = float(s["speed"])
	e.attack_type = int(s["type"])
	e._aggro_range = float(s["aggro"])
	e._attack_cooldown = float(s["rest"])


static func step(e: Enemy, delta: float, dir: Vector2, dist: float, hunting: bool, prey: Node2D) -> Vector2:
	match e.enemy_type:
		"glass_scarab":
			return _scarab(e, delta, dir, dist, hunting)
		"amber_wasp":
			return _wasp(e, delta, dir, dist, hunting, prey)
	return _tome(e, dir, dist, hunting)


static func _face(e: Enemy, dir: Vector2) -> void:
	if absf(dir.x) > 0.1 and e._sprite != null:
		e._sprite.flip_h = dir.x < 0.0


# --- Escarabajo ---------------------------------------------------------------------------

static func _scarab(e: Enemy, _delta: float, dir: Vector2, dist: float, hunting: bool) -> Vector2:
	match e._state:
		"wind":
			e._knockback = Vector2.ZERO # ya está plantado: el aviso no se mueve de sitio
			if e._state_time <= 0.0:
				e._jump_from = e.global_position
				e._enter("roll", ROLL_LENGTH / ROLL_SPEED)
		"roll":
			e._knockback = Vector2.ZERO
			var crash: bool = e.get_slide_collision_count() > 0 and _hit_wall(e)
			if crash or e._state_time <= 0.0:
				e._squash = Vector2(1.36, 0.66)
				if crash:
					SoundManager.play_sfx("foe_glass_scarab_crash", 0.14, -12.0)
				e._enter("open", FLIP_CRASH if crash else FLIP_TIME)
				return Vector2.ZERO
			return e._guard_dir * (ROLL_SPEED / e.move_speed)
		"open":
			if e._state_time <= 0.0:
				e._attack_timer = e._attack_cooldown
				e._enter("crawl", 0.0)
		_:
			_face(e, dir)
			if not hunting:
				return Vector2.ZERO
			if dist <= ROLL_RANGE and e._attack_timer <= 0.0 and e._clear_jump(e._target.global_position):
				e._guard_dir = dir
				e._windup_total = ROLL_WINDUP
				e._enter("wind", ROLL_WINDUP)
				# Solo avisa: el golpe lo da la bola al pasar
				e._tell(e.global_position, ROLL_HALF, ROLL_WINDUP, Color("#5fe6d8"), {"shape": "line", "dir": dir.angle(), "len": ROLL_LENGTH, "half": ROLL_HALF, "style": "glass", "guide": true}, 0.0)
				return Vector2.ZERO
			if dist > 78.0:
				return dir
			return (Vector2(-dir.y, dir.x) * e._orbit_sign - dir * (0.6 if dist < 50.0 else 0.0)).normalized() * 0.8
	return Vector2.ZERO


static func _hit_wall(e: Enemy) -> bool:
	for i: int in range(e.get_slide_collision_count()):
		if e.get_slide_collision(i).get_normal().dot(e._guard_dir) < -0.5:
			return true
	return false


## La bola hiere al pasar, una vez por carrera. Cada equipo lo juzga con su propio jugador.
static func contact(e: Enemy) -> void:
	if e._state != "roll":
		e._struck = false
		return
	var me: Node2D = Targets.local(e.get_tree())
	if e._struck or me == null or me.global_position.distance_to(e.global_position) > ROLL_HALF + 6.0:
		return
	e._struck = true
	HazardLayer.hurt(me, e.attack_damage, e.attack_type)


# --- Avispa -------------------------------------------------------------------------------

static func _wasp(e: Enemy, delta: float, dir: Vector2, dist: float, hunting: bool, prey: Node2D) -> Vector2:
	match e._state:
		"wind":
			e._height = move_toward(e._height, WASP_HEIGHT + 7.0, delta * 30.0)
			if e._state_time <= 0.0:
				e._jump_from = e.global_position
				e._enter("dive", WASP_DIVE)
		"dive":
			# Baja hasta la marca y sigue de largo un poco, remontando
			var u: float = 1.0 - e._state_time / WASP_DIVE
			e.velocity = (e._jump_to - e._jump_from) / WASP_DIVE
			e._height = lerpf(WASP_HEIGHT + 7.0, 1.0, u * u)
			e._knockback = Vector2.ZERO
			if e._state_time <= 0.0:
				e._squash = Vector2(1.24, 0.78)
				e._orbit_sign = -e._orbit_sign
				e._enter("away", WASP_AWAY)
			return e.velocity / e.move_speed
		"away":
			e._height = move_toward(e._height, WASP_HEIGHT, delta * 26.0)
			if e._state_time <= 0.0:
				e._attack_timer = e._attack_cooldown
				e._enter("hover", 0.0)
			# Los primeros instantes le cuesta remontar: es cuando se le pega
			if e._state_time > WASP_AWAY - 0.35:
				return -dir * 0.25
			_face(e, -dir)
			return (-dir + Vector2(-dir.y, dir.x) * e._orbit_sign * 0.7).normalized() * 1.25
		_:
			e._height = move_toward(e._height, WASP_HEIGHT + sin(e._anim_time * 4.0) * 1.5, delta * 30.0)
			_face(e, dir)
			if not hunting:
				return Vector2.ZERO
			if dist <= WASP_RANGE and e._attack_timer <= 0.0 and e._clear_jump(prey.global_position) and not _swarm_busy(e):
				e._jump_to = prey.global_position
				e._guard_dir = dir
				e._windup_total = WASP_WINDUP
				e._enter("wind", WASP_WINDUP)
				e._tell(e._jump_to, WASP_RADIUS, WASP_WINDUP + WASP_DIVE, Color("#ffb52e"), {"style": "bone"})
				return Vector2.ZERO
			var turn: Vector2 = Vector2(-dir.y, dir.x) * e._orbit_sign
			if dist > 112.0:
				return (dir + turn * 0.35).normalized()
			if dist < 72.0:
				return (-dir + turn * 0.6).normalized()
			return (turn + _apart(e) * 0.8).limit_length(1.0) * 0.85
	return Vector2.ZERO


## En un enjambre pican por turnos: como mucho dos a la vez.
static func _swarm_busy(e: Enemy) -> bool:
	var busy: int = 0
	for n: Node in e.get_tree().get_nodes_in_group("enemies"):
		var other: Enemy = n as Enemy
		if other != null and other != e and other.enemy_type == "amber_wasp" and other._state in ["wind", "dive"] and other.global_position.distance_squared_to(e.global_position) < 40000.0:
			busy += 1
	return busy >= 2


# Para no volar una encima de otra.
static func _apart(e: Enemy) -> Vector2:
	var out := Vector2.ZERO
	for n: Node in e.get_tree().get_nodes_in_group("enemies"):
		var other: Enemy = n as Enemy
		if other == null or other == e or other.enemy_type != "amber_wasp":
			continue
		var off: Vector2 = e.global_position - other.global_position
		if off.length_squared() < 676.0 and off.length_squared() > 0.01:
			out += off.normalized()
	return out.limit_length(1.0)


# --- Tomo ---------------------------------------------------------------------------------

static func _tome(e: Enemy, dir: Vector2, dist: float, hunting: bool) -> Vector2:
	match e._state:
		"wind":
			if e._state_time <= 0.0:
				_pages(e)
				e._squash = Vector2(1.2, 0.82)
				e._recoil = -e._guard_dir * 3.0
				e._enter("strike", 0.26)
		"strike":
			if e._state_time <= 0.0:
				e._enter("open", TOME_OPEN)
		"open":
			if e._state_time <= 0.0:
				e._attack_timer = e._attack_cooldown
				_dip(e, dir)
		"glide":
			if e._state_time <= 0.0:
				e._squash = Vector2(0.8, 1.22)
				e._enter("shut", 0.0)
				return Vector2.ZERO
			return e._guard_dir * TOME_GLIDE_SPEED
		_:
			_face(e, dir)
			if not hunting:
				return Vector2.ZERO
			if dist <= TOME_RANGE and e._attack_timer <= 0.0:
				e._guard_dir = dir
				e._windup_total = TOME_WINDUP
				e._enter("wind", TOME_WINDUP)
				return Vector2.ZERO
			if dist < 44.0 and e._attack_timer < e._attack_cooldown * 0.5:
				_dip(e, dir)
				return Vector2.ZERO
			if dist > 112.0:
				return dir
			return -dir * 0.7 if dist < 70.0 else Vector2(-dir.y, dir.x) * e._orbit_sign * 0.6
	return Vector2.ZERO


# Se hunde en su charco y rodea al jugador; busca el lado que esté libre.
static func _dip(e: Enemy, dir: Vector2) -> void:
	e._orbit_sign = -e._orbit_sign
	for turn: float in [1.75, -1.75, 2.6, -2.6, 0.9]:
		var way: Vector2 = dir.rotated(turn * e._orbit_sign)
		if e._clear_jump(e.global_position + way * TOME_GLIDE_SPEED * e.move_speed * TOME_GLIDE):
			e._guard_dir = way
			break
	e._enter("glide", TOME_GLIDE)


static func _pages(e: Enemy) -> void:
	var wr: WorldRoot = e.get_tree().get_first_node_in_group("world_root") as WorldRoot
	if wr == null:
		return
	for i: int in range(TOME_PAGES):
		var turn: float = (float(i) - float(TOME_PAGES - 1) * 0.5) * TOME_FAN
		wr.spawn_foe_projectile(e.global_position + Vector2(0.0, -8.0), e._guard_dir.rotated(turn), PAGE_SPEED, e.attack_damage, e.attack_type, "proj_void", 1.7)


## Lo que encaja de un golpe directo: el tomo cerrado resiste, y todos sufren más cuando se descubren.
static func guard_mult(e: Enemy, source: int) -> float:
	if e._state == "open":
		return Enemy.OPEN_MULT
	if e.enemy_type == "ink_tome" and e._state in ["shut", "glide"] and source == PlayerPassives.SRC_DIRECT:
		return SHUT_MULT
	return 1.0


## [animación, cuadro] de un estado propio; vacío si vale el reparto común.
static func frame_of(e: Enemy, moving: bool) -> Array:
	match e._state:
		"roll":
			return ["roll", int(e._anim_time * 20.0) % 8]
		"dive":
			return ["act", 3 + mini(1, int((1.0 - e._state_time / WASP_DIVE) * 2.0))]
		"away":
			return ["act", 5] if e._state_time > WASP_AWAY - 0.35 else ["walk", int(e._anim_time * 16.0) % 8]
		"glide":
			return ["glide", int(e._anim_time * 12.0) % 8]
		"hover":
			if e._hurt_timer <= 0.0:
				return ["walk" if moving else "idle", int(e._anim_time * CreatureArt.loop_fps(e.enemy_type, moving)) % 8]
	return []
