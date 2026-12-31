class_name BossMotion
extends RefCounted
## Coreografía de los jefes: qué postura toca en cada cuadro de cada animación.
## Un ataque se divide en tres tramos [aviso, sostén, golpe]: el aviso se reproduce mientras el
## jefe carga, el sostén se repite hasta que estallan los peligros del suelo y el golpe arranca
## justo en ese momento. Cada canal es una pista [cuadro, valor, cuadro, valor...] interpolada.

const SUFFIX_P2: String = "@2"
const SHARED: Array[String] = ["idle", "walk", "sleep", "wake", "hurt", "stagger", "phase", "death"]
## attack y cast existen para quien no conoce los patrones (códice, pruebas): un gesto de cada tipo.
const ALIAS: Dictionary = {
	"boss_matriarch": ["lunge", "pustules"], "boss_colossus": ["leap", "magma_fan"],
	"boss_seraph": ["prism", "star"], "boss_archon": ["void_fan", "rings"],
	"boss_eel": ["tail", "flood"], "boss_bonewright": ["hands", "raise"],
	"boss_scorpion": ["lance", "shards"], "boss_queen": ["swarm", "honey"], "boss_librarian": ["redact", "pages"],
}

const _UP := Vector2(0.0, -1.0)

static var _attacks: Dictionary = {
	"boss_matriarch": {
		# Se agacha y suelta la espiral girando el sombrero como una peonza
		"spiral": {"seg": [4, 0, 8], "sink": [0, 0.3, 3, 1.0, 4, 0.0, 11, 0.0], "charge": [0, 0.3, 3, 1.0, 4, 0.0, 11, 0.0], "burst": [3, 0.0, 4, 1.0, 9, 0.7, 11, 0.0], "rise": [3, 0.0, 5, 4.0, 9, 3.0, 11, 0.0], "spin": [3, 0.0, 4, 0.15, 10, 1.35, 11, 0.0], "gape": [0, 0.1, 4, 0.7, 11, 0.0]},
		# Se encabrita, infla los sacos y los vomita; al estallar, baja las patas de golpe
		"pustules": {"seg": [4, 4, 5], "rear": [0, 0.2, 3, 1.0, 7, 1.0, 8, 0.0, 12, 0.0], "sac": [0, 0.2, 2, 1.0, 4, 0.3, 5, 1.0, 6, 0.6, 7, 1.0, 8, 0.0], "gape": [0, 0.0, 3, 1.0, 7, 0.8, 8, 0.3, 12, 0.0], "charge": [0, 0.2, 3, 0.8, 7, 1.0, 8, 0.0], "burst": [7, 0.0, 8, 1.0, 12, 0.0], "sink": [7, 0.0, 8, 0.9, 12, 0.0], "lean": [0, 0.0, 3, -3.0, 7, -3.0, 8, 3.0, 12, 0.0]},
		"lunge": {"seg": [5, 0, 7], "sink": [0, 0.3, 4, 1.2, 5, 0.1, 8, 0.8, 11, 0.0], "lean": [0, -1.0, 4, -7.0, 5, 2.0, 11, 0.0], "charge": [0, 0.2, 4, 1.0, 5, 0.2, 11, 0.0], "dash": [4, 0.0, 5, 1.0, 7, 1.0, 9, 0.2, 11, 0.0], "gape": [0, 0.0, 4, 0.5, 5, 1.0, 8, 0.6, 11, 0.0], "burst": [4, 0.0, 5, 1.0, 9, 0.0]},
	},
	"boss_colossus": {
		# Tres paladas de magma con el puño: atrás, adelante, atrás, adelante...
		"magma_fan": {"seg": [4, 0, 9], "fist": [0, 0.2, 3, 1.0, 12, 0.0], "l": [0, Vector2(-5, 8), 3, Vector2(-9, -8), 4, Vector2(33, 0), 5, Vector2(28, 7), 6, Vector2(-7, -6), 7, Vector2(33, 0), 8, Vector2(28, 7), 9, Vector2(-7, -6), 10, Vector2(34, 1), 12, Vector2(-3, 10)], "lean": [0, 0.0, 3, -4.0, 4, 4.0, 6, -2.0, 7, 4.0, 9, -2.0, 10, 5.0, 12, 0.0], "charge": [0, 0.3, 3, 1.0, 4, 0.2, 6, 0.8, 7, 0.2, 9, 0.8, 10, 0.2, 12, 0.0], "burst": [3, 0.0, 4, 1.0, 6, 0.2, 7, 1.0, 9, 0.2, 10, 1.0, 12, 0.0], "sink": [0, 0.1, 3, 0.4, 12, 0.0]},
		# Se agacha con el martillo atrás, salta (tramo de sostén = vuelo) y lo hunde al caer
		"leap": {"seg": [5, 6, 7], "sink": [0, 0.2, 4, 1.3, 5, 0.0, 10, 0.0, 11, 1.5, 14, 1.0, 17, 0.0], "tuck": [4, 0.0, 6, 1.0, 9, 1.0, 11, 0.0], "charge": [0, 0.2, 4, 1.0, 10, 1.0, 11, 0.2, 17, 0.0], "burst": [10, 0.0, 11, 1.0, 14, 0.3, 17, 0.0], "slam": [10, 0.0, 11, 1.0, 12, 0.8, 14, 0.0], "r": [0, Vector2(4, 8), 4, Vector2(-8, -2), 6, Vector2(-6, -13), 9, Vector2(-7, -14), 11, Vector2(6, 15), 14, Vector2(6, 13), 17, Vector2(4, 10)], "ra": [0, 1.2, 4, -2.7, 9, -2.2, 10, -1.2, 11, 0.95, 14, 0.95, 17, 1.45], "l": [0, Vector2(-3, 10), 4, Vector2(-6, 8), 6, Vector2(12, -12), 9, Vector2(10, -13), 11, Vector2(-8, 12), 17, Vector2(-3, 10)], "head": [4, 0.0, 11, 3.0, 17, 0.0]},
		# Alza el martillo a dos manos y lo planta: el suelo se abre en cruz
		"cross": {"seg": [5, 4, 6], "r": [0, Vector2(2, 6), 4, Vector2(-10, -14), 5, Vector2(-8, 16), 8, Vector2(-8, 16), 9, Vector2(-8, 13), 14, Vector2(4, 10)], "ra": [0, 0.6, 4, -1.57, 5, 1.57, 9, 1.57, 14, 1.45], "l": [0, Vector2(0, 8), 4, Vector2(14, -13), 5, Vector2(14, 13), 9, Vector2(12, 12), 14, Vector2(-3, 10)], "sink": [0, 0.0, 4, 0.0, 5, 1.2, 8, 1.0, 9, 1.4, 14, 0.0], "charge": [0, 0.2, 4, 1.0, 8, 1.0, 9, 0.0], "burst": [4, 0.0, 5, 0.6, 8, 0.6, 9, 1.0, 14, 0.0], "slam": [4, 0.0, 5, 0.8, 7, 0.1, 8, 0.0, 9, 0.9, 12, 0.0], "rise": [2, 0.0, 4, 3.0, 5, 0.0]},
	},
	"boss_seraph": {
		# Cinco estocadas al aire, una por prisma
		"prism": {"seg": [4, 0, 11], "r": [0, Vector2(0, 5), 3, Vector2(-9, 2), 4, Vector2(9, 1), 5, Vector2(-5, 2), 6, Vector2(9, 0), 7, Vector2(-5, 2), 8, Vector2(9, 1), 9, Vector2(-5, 2), 10, Vector2(9, 0), 11, Vector2(-5, 1), 12, Vector2(10, 1), 14, Vector2(2, 5)], "ra": [0, -0.5, 3, -0.05, 12, 0.0, 14, -0.8], "lean": [0, 0.0, 3, -4.0, 4, 3.0, 5, 0.0, 6, 3.0, 7, 0.0, 8, 3.0, 9, 0.0, 10, 3.0, 11, 0.0, 12, 5.0, 14, 0.0], "charge": [0, 0.4, 3, 1.0, 14, 0.2], "burst": [3, 0.0, 4, 1.0, 5, 0.2, 6, 1.0, 7, 0.2, 8, 1.0, 9, 0.2, 10, 1.0, 11, 0.2, 12, 1.0, 14, 0.0], "flap": [0, 0.0, 3, 1.2, 4, -0.8, 14, 0.0], "drag": [3, 0.0, 4, 1.0, 12, 1.0, 14, 0.0]},
		# Lanza en alto, alas de par en par, y la estrella sale en dos oleadas
		"star": {"seg": [4, 0, 8], "r": [0, Vector2(2, 2), 3, Vector2(1, -8), 8, Vector2(1, -10), 11, Vector2(2, 5)], "l": [0, Vector2(-2, 5), 3, Vector2(-5, -8), 8, Vector2(-7, -7), 11, Vector2(-2, 6)], "ra": [0, -1.0, 3, -1.57, 8, -1.57, 11, -0.82], "spread": [0, 0.2, 3, 0.7, 4, 1.0, 5, 0.8, 7, 1.0, 11, 0.0], "charge": [0, 0.4, 3, 1.0, 4, 0.4, 6, 1.0, 7, 0.4, 11, 0.0], "burst": [3, 0.0, 4, 1.0, 6, 0.3, 7, 1.0, 11, 0.0], "rise": [0, 0.0, 4, 5.0, 8, 4.0, 11, 0.0], "aura": [0, 0.4, 4, 1.4, 11, 0.0]},
		# Se envuelve en las alas, desaparece, reaparece señalando y clava la lanza
		"blink": {"seg": [5, 4, 6], "fold": [0, 0.3, 4, 1.0, 5, 0.5, 6, 0.0], "charge": [0, 0.3, 4, 1.0, 8, 1.0, 9, 0.0], "r": [0, Vector2(2, 5), 5, Vector2(1, -7), 8, Vector2(0, -9), 9, Vector2(7, 9), 14, Vector2(2, 5)], "ra": [0, -0.82, 5, -1.2, 8, -1.45, 9, 0.9, 11, 0.8, 14, -0.82], "spread": [5, 0.4, 8, 0.9, 9, 0.0], "flap": [8, 0.6, 9, -1.4, 14, 0.0], "burst": [8, 0.0, 9, 1.0, 14, 0.0], "sink": [8, -0.5, 9, 0.8, 14, 0.0], "l": [0, Vector2(-2, 6), 8, Vector2(-7, -4), 9, Vector2(-4, 7), 14, Vector2(-2, 6)]},
	},
	"boss_archon": {
		# Zarpazo que rasga el abanico de Vacío
		"void_fan": {"seg": [4, 0, 7], "r": [0, Vector2(-2, -5), 3, Vector2(-8, -20), 4, Vector2(6, 4), 5, Vector2(7, 6), 10, Vector2(0, 0)], "l": [3, Vector2(-3, -4), 4, Vector2(-5, 3), 10, Vector2(0, 0)], "lean": [0, 0.0, 3, -4.0, 4, 5.0, 10, 0.0], "claw": [3, 0.0, 4, 0.7, 5, 1.0, 7, 0.4, 8, 0.0], "charge": [0, 0.3, 3, 1.0, 4, 0.0], "burst": [3, 0.0, 4, 1.0, 10, 0.0], "drag": [3, -0.4, 4, 1.0, 10, 0.0], "grip": [3, -0.5, 4, 1.0, 10, 0.0]},
		# Alza ambas manos y cierra los puños cuando saltan los anillos
		"rings": {"seg": [4, 4, 5], "r": [0, Vector2(0, -4), 3, Vector2(1, -18), 7, Vector2(1, -20), 8, Vector2(-7, -3), 12, Vector2(0, 0)], "l": [0, Vector2(0, -4), 3, Vector2(-1, -18), 7, Vector2(-1, -20), 8, Vector2(7, -3), 12, Vector2(0, 0)], "charge": [0, 0.3, 3, 1.0, 7, 1.0, 8, 0.0], "burst": [7, 0.0, 8, 1.0, 12, 0.0], "spin": [0, 0.0, 7, 1.6, 12, 1.6], "rise": [0, 0.0, 3, 3.0, 7, 4.0, 8, -1.0, 12, 0.0], "core": [0, 0.0, 7, 0.5, 8, 0.0], "grip": [7, 0.0, 8, 1.2, 12, 0.0]},
		# Se repliega sobre el reloj, que crece y revienta en un pulso
		"pulse": {"seg": [6, 0, 7], "r": [0, Vector2(-3, -2), 5, Vector2(-11, -1), 6, Vector2(12, -10), 8, Vector2(9, -6), 12, Vector2(0, 0)], "l": [0, Vector2(3, -2), 5, Vector2(11, -1), 6, Vector2(-12, -10), 8, Vector2(-9, -6), 12, Vector2(0, 0)], "core": [0, 0.2, 5, 1.4, 6, 2.0, 8, 0.6, 12, 0.0], "charge": [0, 0.3, 5, 1.0, 6, 0.0], "burst": [5, 0.0, 6, 1.0, 12, 0.0], "sink": [0, 0.2, 5, 1.0, 6, -0.6, 12, 0.0], "spin": [0, 0.0, 5, 2.4, 12, 3.0], "lift": [5, 0.0, 6, 1.6, 9, 0.6, 12, 0.0]},
	},
	"boss_eel": {
		# Aviso: se arquea y se zambulle. Sostén: aleta bajo el agua. Golpe: revienta la superficie
		"dive": {"seg": [6, 4, 9], "sub": [0, 0.0, 2, -0.12, 3, 0.3, 5, 1.0, 9, 1.0, 10, 0.25, 11, -0.18, 13, -0.05, 18, 0.0], "head": [0, Vector2(0, 0), 2, Vector2(4, -7), 4, Vector2(16, 22), 5, Vector2(18, 30), 10, Vector2(-12, -8), 11, Vector2(-8, -9), 13, Vector2(6, 2), 18, Vector2(0, 0)], "tilt": [0, 0.0, 2, 0.3, 4, 1.2, 5, 1.3, 10, -1.1, 12, -0.8, 14, 0.2, 18, 0.0], "jaw": [0, 0.0, 9, 0.2, 10, 1.0, 13, 1.0, 18, 0.1], "charge": [0, 0.3, 5, 0.6, 9, 1.0, 11, 1.0, 18, 0.0], "burst": [9, 0.0, 10, 1.0, 13, 0.7, 18, 0.0]},
		# Recoge el cuerpo con la cola en alto y barre
		"tail": {"seg": [5, 4, 6], "tail": [0, 0.3, 3, 0.9, 8, 0.9, 9, 1.75, 11, 1.6, 14, 0.0], "tail_a": [0, -1.7, 4, -2.1, 8, -2.25, 9, 0.35, 10, 0.75, 12, 0.4, 14, -1.4], "head": [0, Vector2(0, 0), 4, Vector2(-9, 10), 8, Vector2(-10, 11), 9, Vector2(7, 4), 14, Vector2(0, 0)], "coil": [0, 0.0, 4, 1.0, 8, 1.0, 9, -0.6, 14, 0.0], "lean": [0, 0.0, 4, -5.0, 8, -5.0, 9, 5.0, 14, 0.0], "jaw": [8, 0.1, 9, 0.8, 14, 0.0], "charge": [0, 0.1, 8, 0.4, 9, 0.0], "burst": [8, 0.0, 9, 0.5, 14, 0.0]},
		# Se yergue y se carga de cola a cabeza; al soltarla hunde el morro en el agua
		"flood": {"seg": [4, 4, 6], "head": [0, Vector2(0, 0), 3, Vector2(-5, -9), 7, Vector2(-6, -10), 8, Vector2(9, 24), 10, Vector2(8, 20), 13, Vector2(0, 0)], "tilt": [0, 0.0, 3, -0.9, 7, -1.0, 8, 1.1, 10, 0.9, 13, 0.0], "jaw": [0, 0.2, 3, 0.8, 7, 1.0, 8, 0.6, 13, 0.0], "charge": [0, 0.4, 3, 1.0, 7, 1.0, 8, 0.4, 13, 0.0], "burst": [7, 0.0, 8, 1.0, 13, 0.0]},
		# Echa la cabeza atrás y escupe el rayo, que va saltando
		"chain": {"seg": [4, 4, 7], "head": [0, Vector2(0, 0), 3, Vector2(-13, 3), 7, Vector2(-14, 4), 8, Vector2(10, 2), 11, Vector2(8, 3), 14, Vector2(0, 0)], "tilt": [0, 0.0, 3, -0.35, 8, 0.12, 14, 0.0], "coil": [0, 0.0, 7, 1.0, 8, -0.6, 14, 0.0], "jaw": [0, 0.1, 3, 0.7, 7, 0.9, 8, 1.2, 11, 1.1, 14, 0.0], "charge": [0, 0.4, 7, 1.0, 11, 0.8, 14, 0.0], "burst": [7, 0.0, 8, 1.0, 11, 1.0, 14, 0.0]},
	},
	"boss_bonewright": {
		# Planta la aguja en vertical; el sostén marca el compás y el golpe la pone a girar
		"hands": {"seg": [5, 4, 8], "r": [0, Vector2(4, 8), 4, Vector2(-6, -12), 8, Vector2(-6, -13), 9, Vector2(-6, 6), 13, Vector2(-6, 4), 16, Vector2(6, 15)], "ra": [0, -1.4, 4, -1.57, 8, -1.57, 9, 1.45, 13, 1.5, 16, -1.32], "l": [0, Vector2(-4, 12), 4, Vector2(8, -9), 8, Vector2(8, -10), 9, Vector2(12, 8), 13, Vector2(12, 6), 16, Vector2(-4, 17)], "beat": [0, 0.0, 4, 1.0, 5, 1.0, 6, -1.0, 7, 1.0, 8, -1.0, 9, 1.0, 11, -1.0, 13, 1.0, 16, 0.0], "charge": [0, 0.2, 4, 0.8, 8, 1.0, 13, 0.7, 16, 0.0], "burst": [8, 0.0, 9, 1.0, 16, 0.0], "sink": [4, -0.3, 8, -0.3, 9, 0.9, 13, 0.6, 16, 0.0], "minute": [0, 0.0, 16, 12.56]},
		# Saca un engranaje del pecho y lo lanza a ras de suelo
		"gears": {"seg": [5, 0, 8], "gl": [0, 0.4, 3, 1.0, 4, 1.0, 5, 0.0, 6, 0.0, 7, 1.0, 8, 0.0, 12, 0.0], "l": [0, Vector2(6, 9), 2, Vector2(8, 7), 4, Vector2(-10, -6), 5, Vector2(38, 5), 6, Vector2(10, 8), 7, Vector2(-9, -4), 8, Vector2(39, 6), 10, Vector2(26, 12), 12, Vector2(-4, 17)], "lean": [0, 0.0, 4, -4.0, 5, 5.0, 7, -3.0, 8, 6.0, 12, 0.0], "open": [0, 0.6, 2, 1.0, 4, 0.2, 5, 0.0, 6, 0.8, 7, 0.0], "beat": [0, 0.0, 4, -1.0, 5, 1.0, 7, -1.0, 8, 1.0, 12, 0.0], "burst": [4, 0.0, 5, 0.7, 7, 0.2, 8, 0.8, 12, 0.0], "charge": [0, 0.2, 4, 0.7, 12, 0.0], "spin": [0, 0.0, 12, 3.0]},
		# Da cuerda al aire con ambas manos y los huesos se levantan
		"raise": {"seg": [5, 4, 5], "r": [0, Vector2(6, 15), 2, Vector2(10, 18), 4, Vector2(9, -8), 8, Vector2(9, -12), 9, Vector2(12, 2), 13, Vector2(6, 15)], "ra": [0, -1.32, 2, -0.7, 4, -1.9, 8, -2.0, 9, -0.9, 13, -1.32], "l": [0, Vector2(-4, 17), 2, Vector2(-9, 18), 4, Vector2(-9, -8), 8, Vector2(-9, -12), 9, Vector2(-12, 2), 13, Vector2(-4, 17)], "open": [0, 0.0, 4, 1.0, 8, 1.0, 13, 0.0], "charge": [0, 0.2, 4, 1.0, 8, 1.0, 9, 0.0], "burst": [8, 0.0, 9, 1.0, 13, 0.0], "jaw": [0, 0.0, 4, 0.8, 8, 0.8, 13, 0.0], "beat": [0, 0.0, 4, 1.0, 5, -1.0, 6, 1.0, 7, -1.0, 8, 1.0, 13, 0.0], "minute": [0, 0.0, 13, -9.0], "nod": [2, 0.8, 4, -0.8, 13, 0.0]},
		# Tres campanadas: cada una descarga un aro del suelo
		"toll": {"seg": [5, 6, 6], "r": [0, Vector2(6, 12), 4, Vector2(6, -14), 5, Vector2(4, 2), 7, Vector2(6, -12), 8, Vector2(4, 2), 10, Vector2(6, -15), 11, Vector2(6, 14), 13, Vector2(6, 13), 16, Vector2(6, 15)], "ra": [0, -1.2, 4, -2.2, 5, 0.2, 7, -2.0, 8, 0.2, 10, -2.3, 11, 0.7, 13, 0.6, 16, -1.32], "sweep": [10, 0.0, 11, 0.8, 12, 1.0, 13, 0.0], "charge": [0, 0.2, 4, 0.8, 10, 1.0, 11, 0.2, 16, 0.0], "burst": [4, 0.0, 5, 0.6, 7, 0.0, 8, 0.6, 10, 0.0, 11, 1.0, 16, 0.0], "beat": [4, -1.0, 5, 1.0, 7, -1.0, 8, 1.0, 10, -1.0, 11, 1.0, 16, 0.0], "open": [0, 0.0, 10, 1.0, 11, 1.4, 16, 0.0], "lean": [10, -3.0, 11, 4.0, 16, 0.0]},
	},
}


static func _static_init() -> void:
	_attacks.merge(BossMotionLate.ATTACKS)


static func is_boss(id: String) -> bool:
	return _attacks.has(id)


static func patterns(id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign((_attacks.get(id, {}) as Dictionary).keys())
	return out


## Cuadros de aviso, sostén y golpe de un ataque.
static func segments(id: String, anim: String) -> Array:
	var spec: Dictionary = (_attacks.get(id, {}) as Dictionary).get(anim, {}) as Dictionary
	return spec.get("seg", [3, 0, 4]) as Array


## Todas las animaciones, en el orden en que conviene tenerlas listas.
static func all_anims(id: String) -> Array[String]:
	var out: Array[String] = ["sleep", "wake", "idle", "walk", "hurt"]
	out.append_array(patterns(id))
	out.append_array(["stagger", "phase", "idle" + SUFFIX_P2, "walk" + SUFFIX_P2, "hurt" + SUFFIX_P2, "stagger" + SUFFIX_P2] as Array[String])
	for a: String in patterns(id):
		out.append(a + SUFFIX_P2)
	out.append("death")
	return out


static func _track(keys: Array, frame: int) -> Variant:
	var f: float = float(frame)
	if f <= float(keys[0]):
		return keys[1]
	for i: int in range(2, keys.size(), 2):
		var f1: float = float(keys[i])
		if f <= f1:
			var f0: float = float(keys[i - 2])
			return lerp(keys[i - 1], keys[i + 1], (f - f0) / maxf(0.001, f1 - f0))
	return keys[keys.size() - 1]


static func _sample(n: int, spec: Dictionary, base: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in range(n):
		var p: Dictionary = base.duplicate()
		p["t"] = float(i) / 8.0
		for ch: String in spec:
			if ch != "seg":
				p[ch] = _track(spec[ch] as Array, i)
		out.append(p)
	return out


static func poses(id: String, anim_name: String) -> Array[Dictionary]:
	var base: Dictionary = {}
	var anim: String = anim_name
	if anim.ends_with(SUFFIX_P2):
		anim = anim.trim_suffix(SUFFIX_P2)
		base["p2"] = 1
	var attacks: Dictionary = _attacks[id] as Dictionary
	if anim == "attack" or anim == "cast":
		# Sin el sostén: aviso y golpe seguidos
		var alias: String = str((ALIAS[id] as Array)[0 if anim == "attack" else 1])
		var seg: Array = segments(id, alias)
		var all: Array[Dictionary] = poses(id, alias + (SUFFIX_P2 if base.has("p2") else ""))
		return all.slice(0, int(seg[0])) + all.slice(int(seg[0]) + int(seg[1])) as Array[Dictionary]
	if anim == "attack_hold" or anim == "cast_hold":
		var alias: String = str((ALIAS[id] as Array)[0 if anim == "attack_hold" else 1])
		var seg: Array = segments(id, alias)
		if int(seg[1]) < 2:
			return _sample(2, {"charge": [0, 0.8, 1, 1.0]}, base)
		return poses(id, alias).slice(int(seg[0]), int(seg[0]) + int(seg[1]))
	if attacks.has(anim):
		var spec: Dictionary = attacks[anim] as Dictionary
		var seg: Array = spec["seg"] as Array
		return _sample(int(seg[0]) + int(seg[1]) + int(seg[2]), spec, base)
	match anim:
		"walk":
			base["move"] = 1.0
			return _sample(8, {}, base)
		"sleep":
			base["sleep"] = 1.0
			return _sample(8, {}, base)
		"wake":
			return _sample(12, _wake(id), base)
		"hurt":
			base["eyes"] = 2
			return _sample(3, {"hurt": [0, 1.0, 2, 0.35], "lean": [0, -5.5, 1, -3.5, 2, -1.0], "sink": [0, 0.35, 2, 0.0]}, base)
		"stagger":
			base["eyes"] = 2
			return _sample(8, {"sink": [0, 0.35, 2, 1.25, 5, 1.05, 7, 0.4], "lean": [0, -6.5, 2, -3.0, 4, 2.5, 6, -1.5, 7, 0.0], "hurt": [0, 1.0, 2, 0.55, 7, 0.2], "limp": [0, 0.0, 2, 0.42, 5, 0.36, 7, 0.0], "head": [0, Vector2(-4, 3) if id == "boss_eel" else -4.0, 7, Vector2.ZERO if id == "boss_eel" else 0.0]}, base)
		"phase":
			# Se dobla, se rompe (cuadro 6) y ruge ya con el aspecto nuevo
			var out: Array[Dictionary] = _sample(14, _phase(id), base)
			for i: int in range(14):
				if i >= 6:
					out[i]["p2"] = 1
				else:
					out[i]["eyes"] = 2
			return out
		"death":
			base["p2"] = 1
			base["eyes"] = 2
			return _sample(14, {"hurt": [0, 1.0, 1, 0.35, 3, 1.0, 5, 0.25, 7, 1.0, 9, 0.25, 13, 0.0], "lean": [0, -7.5, 3, 6.0, 5, -5.0, 7, 4.0, 9, -2.5, 13, 0.0], "sink": [0, 0.4, 6, 0.8, 10, 1.2, 13, 1.3], "limp": [0, 0.0, 4, 0.25, 8, 0.72, 10, 1.0], "burst": [0, 0.95, 1, 0.0, 3, 0.95, 4, 0.0, 7, 0.85, 8, 0.0, 11, 0.9, 12, 0.0]}, base)
	return _sample(8, {}, base)


static func _wake(id: String) -> Dictionary:
	var d: Dictionary = {"sleep": [0, 1.0, 2, 0.95, 5, 0.0], "charge": [2, 0.0, 6, 1.0, 7, 0.0], "burst": [6, 0.0, 7, 1.0, 11, 0.0], "sink": [2, 0.0, 6, 0.5, 7, -0.4, 11, 0.0]}
	match id:
		"boss_matriarch":
			d.merge({"rear": [6, 0.0, 7, 0.9, 9, 0.8, 11, 0.0], "gape": [6, 0.0, 7, 1.0, 9, 1.0, 11, 0.0], "sac": [4, 0.0, 6, 1.0, 7, 0.2]})
		"boss_colossus":
			d.merge({"r": [0, Vector2(4, 12), 6, Vector2(4, 12), 7, Vector2(6, -12), 9, Vector2(6, -13), 11, Vector2(4, 10)], "ra": [0, 1.45, 6, 1.45, 7, -1.3, 9, -1.2, 11, 1.45], "l": [0, Vector2(-3, 12), 6, Vector2(-3, 12), 7, Vector2(-7, -10), 9, Vector2(-7, -11), 11, Vector2(-3, 10)]})
		"boss_seraph":
			d.merge({"spread": [5, 0.0, 7, 1.0, 9, 0.9, 11, 0.0], "aura": [5, 0.0, 7, 1.5, 11, 0.0], "rise": [5, 0.0, 7, 5.0, 11, 0.0]})
		"boss_archon":
			d.merge({"r": [5, Vector2.ZERO, 7, Vector2(4, -18), 9, Vector2(4, -18), 11, Vector2.ZERO], "l": [5, Vector2.ZERO, 7, Vector2(-4, -18), 9, Vector2(-4, -18), 11, Vector2.ZERO], "core": [4, 0.0, 7, 1.0, 11, 0.0], "lift": [6, 0.0, 7, 1.4, 11, 0.0]})
		"boss_eel":
			d.merge({"head": [2, Vector2.ZERO, 6, Vector2(-4, 6), 7, Vector2(-7, -9), 9, Vector2(-6, -9), 11, Vector2.ZERO], "tilt": [6, 0.2, 7, -0.8, 9, -0.7, 11, 0.0], "jaw": [6, 0.0, 7, 1.1, 9, 1.1, 11, 0.0]})
		"boss_bonewright":
			d.merge({"nod": [0, 1.0, 5, 0.0, 6, 0.8, 7, -0.8, 11, 0.0], "r": [5, Vector2(6, 15), 7, Vector2(10, -8), 9, Vector2(10, -8), 11, Vector2(6, 15)], "ra": [5, -1.32, 7, -1.0, 11, -1.32], "l": [5, Vector2(-4, 17), 7, Vector2(-12, -4), 9, Vector2(-12, -4), 11, Vector2(-4, 17)], "jaw": [6, 0.0, 7, 1.0, 9, 1.0, 11, 0.0], "open": [6, 0.0, 7, 1.0, 11, 0.0], "minute": [0, 0.0, 4, 0.0, 11, 12.56]})
	d.merge(BossMotionLate.WAKE.get(id, {}) as Dictionary, true)
	return d


static func _phase(id: String) -> Dictionary:
	var d: Dictionary = {"hurt": [0, 1.0, 5, 0.4, 6, 0.0], "sink": [0, 0.3, 4, 1.3, 5, 1.4, 6, -0.4, 9, -0.2, 13, 0.0], "lean": [0, -4.0, 2, 3.0, 3, -3.0, 4, 2.0, 5, -2.0, 6, 0.0], "charge": [0, 0.2, 5, 1.0, 6, 0.3, 13, 0.0], "burst": [5, 0.0, 6, 1.0, 9, 0.7, 13, 0.0]}
	match id:
		"boss_matriarch":
			d.merge({"rear": [5, 0.0, 6, 1.0, 9, 0.8, 13, 0.0], "gape": [5, 0.2, 6, 1.0, 9, 1.0, 13, 0.0], "sac": [0, 0.3, 5, 1.0, 6, 0.0]})
		"boss_colossus":
			d.merge({"r": [0, Vector2(2, 12), 5, Vector2(-2, 13), 6, Vector2(9, -10), 10, Vector2(8, -10), 13, Vector2(4, 10)], "ra": [0, 1.45, 5, 1.6, 6, -0.9, 10, -0.8, 13, 1.45], "l": [0, Vector2(4, 8), 5, Vector2(8, 8), 6, Vector2(-10, -9), 10, Vector2(-9, -9), 13, Vector2(-3, 10)]})
		"boss_seraph":
			d.merge({"fold": [0, 0.2, 4, 1.0, 5, 1.0, 6, 0.0], "spread": [5, 0.0, 6, 1.0, 10, 1.0, 13, 0.0], "aura": [5, 0.0, 6, 1.6, 13, 0.0], "rise": [5, 0.0, 6, 5.0, 13, 0.0]})
		"boss_archon":
			d.merge({"r": [0, Vector2(-4, -3), 5, Vector2(-10, -4), 6, Vector2(8, -14), 10, Vector2(7, -13), 13, Vector2.ZERO], "l": [0, Vector2(4, -3), 5, Vector2(10, -4), 6, Vector2(-8, -14), 10, Vector2(-7, -13), 13, Vector2.ZERO], "core": [0, 0.2, 5, 1.8, 6, 2.0, 10, 0.4, 13, 0.0], "lift": [5, 0.0, 6, 1.8, 13, 0.0]})
		"boss_eel":
			d.merge({"head": [0, Vector2(-4, 6), 5, Vector2(4, 20), 6, Vector2(-8, -9), 10, Vector2(-7, -9), 13, Vector2.ZERO], "tilt": [0, 0.3, 5, 0.9, 6, -0.9, 10, -0.8, 13, 0.0], "jaw": [5, 0.1, 6, 1.2, 10, 1.1, 13, 0.0]})
		"boss_bonewright":
			d.merge({"nod": [0, 0.6, 5, 1.4, 6, -0.8, 13, 0.0], "open": [0, 0.2, 5, 1.2, 6, 1.6, 13, 0.0], "l": [0, Vector2(8, 10), 5, Vector2(10, 9), 6, Vector2(-14, -6), 10, Vector2(-13, -5), 13, Vector2(-4, 17)], "r": [0, Vector2(4, 16), 5, Vector2(2, 17), 6, Vector2(12, -8), 10, Vector2(11, -7), 13, Vector2(6, 15)], "ra": [0, -1.4, 5, -1.7, 6, -0.9, 13, -1.32], "jaw": [5, 0.2, 6, 1.0, 10, 1.0, 13, 0.0], "minute": [0, 0.0, 5, -4.0, 13, 20.0]})
	d.merge(BossMotionLate.PHASE.get(id, {}) as Dictionary, true)
	return d
