class_name SeismicFissure
extends SkillEntity
## Grieta Sísmica: erupciones que avanzan en línea. Cada enemigo solo sufre una.
## Con maestría (forks) se abre en dos ramas al llegar al final.

const STEP_PX: float = 22.0
const STEP_TIME: float = 0.055
const HIT_RADIUS: float = 19.0
const GLOW_TIME: float = 1.1
const FORK_LENGTH: float = 70.0
const FORK_ANGLE: float = 0.70

var dir: Vector2 = Vector2.RIGHT
var length: float = 150.0
var damage: float = 24.0
var stun: float = 0.5
var forks: bool = false
## Las erupciones en plano, para la red: x, y, instante, x e y anteriores, rama.
var net_steps: PackedFloat32Array:
	get:
		var flat := PackedFloat32Array()
		for s: Dictionary in _steps:
			flat.append_array([s["p"].x, s["p"].y, s["t"], s["from"].x, s["from"].y, 1.0 if s["fork"] else 0.0])
		return flat
	set(flat):
		_steps.clear()
		for i: int in range(0, flat.size() - 5, 6):
			_steps.append({"p": Vector2(flat[i], flat[i + 1]), "t": flat[i + 2], "from": Vector2(flat[i + 3], flat[i + 4]), "fork": flat[i + 5] > 0.5})

## Erupciones: {p: desplazamiento, t: instante, from: punto anterior, fork: bool}
var _steps: Array[Dictionary] = []
var _done: int = 0
var _hit: Dictionary = {}


func _start() -> void:
	z_index = -1
	var count: int = maxi(1, int(length / STEP_PX))
	var tip: Vector2 = _add_branch(Vector2.ZERO, dir, count, 0.0, false)
	var last: float = float(count) * STEP_TIME
	if forks:
		for s: float in [-1.0, 1.0]:
			var d: Vector2 = dir.rotated(FORK_ANGLE * s)
			var from: Vector2 = global_position + tip
			var reach: float = FORK_LENGTH
			var player: Player = player_node()
			if player != null:
				reach = player.last_walkable_between(from, from + d * FORK_LENGTH).distance_to(from)
			_add_branch(tip, d, int(reach / STEP_PX), last, true)
		last += FORK_LENGTH / STEP_PX * STEP_TIME
		_steps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["t"]) < float(b["t"]))
	life = last + GLOW_TIME


## La grieta se enciende según avanza y se enfría entera.
func light_shape() -> Array:
	var tip := Vector2.ZERO
	for s: Dictionary in _steps:
		if float(s["t"]) <= elapsed and not s["fork"]:
			tip = s["p"]
	return [Vector2(0.0, 6.0), tip, clampf((life - elapsed) / 0.8, 0.0, 1.0)]


func _add_branch(from: Vector2, d: Vector2, count: int, start: float, fork: bool) -> Vector2:
	var prev: Vector2 = from
	for i: int in range(count):
		var p: Vector2 = from + d * STEP_PX * (float(i) + 0.8) + d.orthogonal() * (3.5 if i % 2 == 0 else -3.5)
		_steps.append({"p": p, "t": start + float(i) * STEP_TIME, "from": prev, "fork": fork})
		prev = p
	return prev


func _step(_delta: float) -> void:
	while _done < _steps.size() and elapsed >= float(_steps[_done]["t"]):
		var here: Vector2 = global_position + (_steps[_done]["p"] as Vector2)
		Scenery.area(here, HIT_RADIUS)
		for enemy: Node2D in enemies_around(here, HIT_RADIUS):
			var id: int = enemy.get_instance_id()
			if _hit.has(id):
				continue
			_hit[id] = true
			(enemy.get("status") as StatusEffects).apply_freeze(stun)
			VfxForge.play("spark", enemy.global_position + Vector2(0.0, -7.0), {"ramp": "ember", "radius": 12.0, "amount": 6})
			var dealt: float = strike_direct(enemy, damage, GameEnums.DamageType.PHYSICAL)
			if player_node() != null:
				player_node().apply_leech(dealt * GameState.computed_stats.life_leech)
		if _done % 2 == 0:
			VfxForge.play("rocks", here, {"radius": 18.0, "amount": 4, "life": 0.6, "gold": bool(_steps[_done]["fork"])})
			SoundManager.play_sfx("sk_fissure_step", 0.14, -9.0)
		else:
			VfxForge.play("dust", here, {"ramp": "dust", "radius": 16.0, "amount": 6, "life": 0.36})
		shake(1.8)
		_done += 1


func _ghost_step(_delta: float) -> void:
	while _done < _steps.size() and elapsed >= float(_steps[_done]["t"]):
		_done += 1


func _draw() -> void:
	var fade: float = clampf((life - elapsed) / 0.6, 0.0, 1.0)
	for i: int in range(_done):
		var s: Dictionary = _steps[i]
		var ramp: Array = VfxForge.RAMPS["gold" if bool(s["fork"]) else "ember"]
		var cool: float = clampf(1.0 - (elapsed - float(s["t"])) / GLOW_TIME, 0.0, 1.0)
		VfxForge.line(self, s["from"] as Vector2, s["p"] as Vector2, 8.0, Color(VfxForge.INK, 0.9 * fade))
		VfxForge.line(self, s["from"] as Vector2, s["p"] as Vector2, 4.0, Color((ramp[0] as Color).lerp(ramp[1] as Color, cool), fade))
		VfxForge.line(self, s["from"] as Vector2, s["p"] as Vector2, 1.0, Color(ramp[2] as Color, fade * cool))
		var side: Vector2 = ((s["p"] as Vector2) - (s["from"] as Vector2)).orthogonal().normalized()
		VfxForge.crack(self, s["p"] as Vector2, (s["p"] as Vector2) + side * (13.0 if i % 2 == 0 else -13.0), i * 7, 3.0, Color(ramp[1] as Color, cool), fade)
	# Cuñas de roca: suben de golpe, aguantan y se hunden a escalones
	for i: int in range(_done):
		var age: float = elapsed - float(_steps[i]["t"])
		var rise: float = clampf(age / 0.09, 0.0, 1.0) * clampf((0.62 - age) / 0.22, 0.0, 1.0)
		if rise <= 0.0:
			continue
		var p: Vector2 = _steps[i]["p"] as Vector2
		var hot: Color = Color("#ff9f43") if bool(_steps[i]["fork"]) else Color.TRANSPARENT
		VfxForge.slab(self, p + Vector2(-8.0, 0.0), 13.0 * rise, 8.0, -1.0, hot)
		VfxForge.slab(self, p + Vector2(8.0, 1.0), 11.0 * rise, 8.0, 1.0, hot)
		VfxForge.slab(self, p + Vector2(0.0, 3.0), 23.0 * rise, 10.0, 1.0 if i % 2 == 0 else -1.0, hot)
