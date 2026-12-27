class_name HeroMotion
extends RefCounted
## Tablas de animación del héroe: poses, tiempos por frame y posición de las manos.

const ANIMS: Array[String] = ["idle", "walk", "dash", "attack", "attack_up", "thrust", "shoot", "slam", "cast", "hurt", "death", "sit", "eat"]
const ACTIONS: Array[String] = ["attack", "attack_up", "thrust", "shoot", "slam", "cast"]
## "<acción>_run" combina el torso de la acción con las piernas del paso: por cada frame de la
## acción hay RUN_LEGS frames seguidos, uno por fase de la zancada.
const RUN_LEGS: int = 4

static var _poses: Dictionary = {}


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
	for i: int in range(list.size()):
		t -= list[i].time
		if t < 0.0:
			return i
	return list.size() - 1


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
			rows = [
				{"time": 0.10, "body": 1, "lean": -1, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-1, 4), "hand_front": Vector2i(-1, -4), "sway": 1.5, "hair": 1},
				{"time": 0.14, "body": 1, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(3, 1), "hand_back": Vector2i(-3, 3), "hand_front": Vector2i(4, -3), "sway": -2.0, "lift": 1.0, "hair": -1},
				{"time": 0.24, "body": 2, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-5, 1), "hand_front": Vector2i(6, 2), "sway": -4.0, "lift": 2.0, "hair": -2},
				{"time": 0.24, "body": 2, "lean": 2, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-4, 2), "hand_front": Vector2i(4, 5), "sway": -1.0, "lift": 1.0, "hair": -1},
				{"time": 0.16, "body": 1, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-3, 4), "hand_front": Vector2i(2, 6), "sway": 2.0, "hair": 1},
				{"time": 0.12, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "sway": 1.0},
			]
		"attack_up":
			rows = [
				{"time": 0.08, "body": 2, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(1, 3), "hand_front": Vector2i(-2, 6), "sway": 1.0, "hair": 1},
				{"time": 0.10, "body": 2, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-2, 4), "hand_front": Vector2i(4, 5), "sway": -2.0, "lift": 1.0, "hair": -1},
				{"time": 0.12, "body": 1, "lean": 2, "head": Vector2i(1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(-4, 3), "hand_front": Vector2i(6, 0), "sway": -4.0, "lift": 2.0, "hair": -2},
				{"time": 0.32, "body": -1, "lean": 1, "foot_back": Vector2i(-3, 1), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(-5, 3), "hand_front": Vector2i(5, -5), "sway": -2.0, "lift": 3.0, "hair": -1},
				{"time": 0.22, "body": 0, "lean": 0, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(-4, 4), "hand_front": Vector2i(4, -3), "sway": 2.0, "lift": 1.0, "hair": 1},
				{"time": 0.16, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_front": Vector2i(3, 2), "sway": 1.0},
			]
		"thrust":
			rows = [
				{"time": 0.12, "body": 1, "lean": -1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(1, 3), "hand_front": Vector2i(-4, 3), "sway": 1.0, "hair": 1},
				{"time": 0.30, "body": 2, "lean": 3, "head": Vector2i(1, 0), "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-5, 1), "hand_front": Vector2i(6, 1), "sway": -5.0, "lift": 2.0, "hair": -3},
				{"time": 0.26, "body": 2, "lean": 3, "foot_back": Vector2i(-5, 0), "foot_front": Vector2i(5, 0), "hand_back": Vector2i(-4, 2), "hand_front": Vector2i(5, 2), "sway": -2.0, "lift": 1.0, "hair": -1},
				{"time": 0.18, "body": 1, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_front": Vector2i(2, 4), "sway": 2.0, "hair": 1},
				{"time": 0.14, "sway": 1.0},
			]
		"shoot":
			rows = [
				{"time": 0.08, "body": 1, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(3, 3), "hand_front": Vector2i(4, 1)},
				{"time": 0.20, "body": 1, "lean": -2, "head": Vector2i(-1, 0), "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(2, 2), "hand_front": Vector2i(2, -1), "sway": 3.0, "hair": 2},
				{"time": 0.26, "body": 1, "lean": -1, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(2, 3), "hand_front": Vector2i(3, 0), "sway": 2.0, "hair": 1},
				{"time": 0.26, "body": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(1, 4), "hand_front": Vector2i(4, 2), "sway": -1.0},
				{"time": 0.14, "sway": -1.0},
			]
		"slam":
			rows = [
				{"time": 0.16, "body": -2, "lean": -1, "foot_back": Vector2i(-1, 1), "foot_front": Vector2i(1, 1), "hand_back": Vector2i(3, -6), "hand_front": Vector2i(-1, -7), "sway": 1.0, "lift": -1.0, "hair": 1},
				{"time": 0.12, "body": 0, "lean": 1, "foot_back": Vector2i(-2, 0), "foot_front": Vector2i(2, 0), "hand_back": Vector2i(5, 0), "hand_front": Vector2i(4, -2), "sway": 1.0, "lift": 4.0, "hair": 1},
				{"time": 0.32, "body": 4, "lean": 2, "head": Vector2i(1, 1), "foot_back": Vector2i(-4, 0), "foot_front": Vector2i(4, 0), "hand_back": Vector2i(6, 6), "hand_front": Vector2i(4, 6), "sway": -3.0, "lift": 5.0, "hair": -1},
				{"time": 0.24, "body": 3, "lean": 1, "foot_back": Vector2i(-3, 0), "foot_front": Vector2i(3, 0), "hand_back": Vector2i(4, 6), "hand_front": Vector2i(3, 6), "sway": -1.0, "lift": 1.0},
				{"time": 0.16, "body": 1, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "sway": 1.0},
			]
		"cast":
			rows = [
				{"time": 0.12, "body": 2, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "head": Vector2i(0, 1), "hand_back": Vector2i(3, 4), "hand_front": Vector2i(-2, 4), "sway": 0.0, "charge": 1, "eyes": HeroPose.Eyes.SHUT},
				{"time": 0.16, "body": 0, "hand_back": Vector2i(-3, 0), "hand_front": Vector2i(3, 0), "sway": -1.0, "lift": 1.0, "charge": 2, "hair": -1},
				{"time": 0.28, "body": -1, "head": Vector2i(0, -1), "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-4, -5), "hand_front": Vector2i(4, -5), "sway": -2.0, "lift": 4.0, "charge": 3, "hair": -2},
				{"time": 0.24, "body": 0, "foot_back": Vector2i(-1, 0), "foot_front": Vector2i(1, 0), "hand_back": Vector2i(-4, -3), "hand_front": Vector2i(5, -2), "sway": 2.0, "lift": 3.0, "charge": 2, "hair": 1},
				{"time": 0.20, "body": 1, "hand_back": Vector2i(-3, 3), "hand_front": Vector2i(3, 3), "sway": 1.0, "lift": 1.0, "hair": 1},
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
	var out: Array[HeroPose] = []
	for r: Dictionary in rows:
		out.append(HeroPose.make(r))
	return out


static func _with_legs(action: String) -> Array[HeroPose]:
	var steps: Array[HeroPose] = poses("walk")
	var out: Array[HeroPose] = []
	for top: HeroPose in poses(action):
		for i: int in range(RUN_LEGS):
			var step: HeroPose = steps[i * 2]
			out.append(HeroPose.make({
				"time": top.time / float(RUN_LEGS), "body": clampi(top.body + step.body, -1, 2), "lean": top.lean, "head": top.head,
				"foot_front": step.foot_front, "foot_back": step.foot_back,
				"hand_front": top.hand_front, "hand_back": top.hand_back,
				"sway": top.sway - 2.0, "lift": top.lift, "hair": top.hair - 1, "eyes": top.eyes, "charge": top.charge,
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
