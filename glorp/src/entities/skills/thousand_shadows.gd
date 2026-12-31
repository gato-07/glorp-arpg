class_name ThousandShadows
extends SkillEntity
## Danza de las Mil Sombras: encadena tajos moviendo al jugador entre enemigos y lo devuelve al inicio.
## Con maestría (hungry) cada muerte añade tajos.

const HOP: float = 0.11
const JADE: Color = Color("#48E59B")
const VIOLET: Color = Color("#B46BFF")
const EXTRA_PER_KILL: int = 2
const EXTRA_MAX: int = 6

var cuts: int = 6
var radius: float = 115.0
var damage: float = 14.0
var hungry: bool = false

var _wait: float = 0.0
var _last_id: int = 0
var _home: Vector2 = Vector2.ZERO
var _extra: int = 0
var _done: float = -1.0


func _start() -> void:
	life = 6.0
	_home = global_position
	z_index = -1


func _step(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var player: Player = player_node()
	if player == null or cuts < 0:
		if _done < 0.0:
			_done = elapsed
			_encore()
		if elapsed - _done > 0.28:
			queue_free()
		return
	var target: Node2D = _pick() if cuts > 0 else null
	if target == null:
		cuts = -1
		player.force_move(_home, 0.12, 0.0, Callable())
		_wait = 0.12
		return
	cuts -= 1
	_wait = HOP
	_last_id = target.get_instance_id()
	var ramp: String = "gold" if _extra > 0 and cuts % 2 == 0 else ("jade" if cuts % 2 == 0 else "violet")
	NinjaSkills.shade(player, player.global_position, ramp, {"life": 0.36})
	var side: Vector2 = Vector2.from_angle(randf() * TAU)
	var spot: Vector2 = player.last_walkable_between(target.global_position, target.global_position + side * 16.0)
	var at: Vector2 = target.global_position + Vector2(0.0, -7.0)
	player.force_move(spot, HOP * 0.7, 0.0, Callable())
	strike_direct(target, damage, GameEnums.DamageType.PHYSICAL)
	if cuts % 3 == 0:
		VfxForge.play("cross", at, {"ramp": ramp, "radius": 14.0, "aim": side, "life": 0.28})
	else:
		VfxForge.play("slash", at, {"ramp": ramp, "radius": 18.0 + 3.0 * float(cuts % 2), "aim": side, "life": 0.22, "gold": _extra > 0})
	if hungry and not SkillContext.is_alive(target) and _extra < EXTRA_MAX:
		_extra += EXTRA_PER_KILL
		cuts += EXTRA_PER_KILL
		VfxForge.play("spark", at, {"ramp": "gold", "radius": 14.0})
	SoundManager.play_sfx("sk_thousand_cut", 0.12, -8.0)
	shake(1.4)


# Remate visual al volver: el héroe envaina y las sombras se cierran sobre él.
func _encore() -> void:
	var player: Player = player_node()
	if player == null:
		return
	player.play_skill_pose("attack_up", 0.30, Vector2(0.84, 1.18), true, Vector2.UP)
	SoundManager.play_sfx("sk_thousand_end", 0.03, -5.0)
	VfxForge.play("sigil", _home, {"ramp": "gold" if _extra > 0 else "jade", "radius": 26.0, "life": 0.4, "ground": true})
	VfxForge.play("smoke", _home + Vector2(0.0, -6.0), {"ramp": "violet", "radius": 16.0, "amount": 7, "life": 0.4})


## Enemigo al azar del área, distinto del último si hay más de uno. Los que no se ven se ignoran.
func _pick() -> Node2D:
	var player: Player = player_node()
	var pool: Array[Node2D] = enemies_around(_home, radius).filter(func(e: Node2D) -> bool:
		return player.last_walkable_between(_home, e.global_position).distance_to(e.global_position) < 10.0)
	if pool.is_empty():
		return null
	var others: Array[Node2D] = pool.filter(func(e: Node2D) -> bool: return e.get_instance_id() != _last_id)
	return (pool if others.is_empty() else others).pick_random() as Node2D


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var open: float = minf(1.0, float(frame) / 4.0)
	if _done >= 0.0:
		open = maxf(0.0, 1.0 - (elapsed - _done) / 0.28)
	var r: float = radius * open
	# Penumbra tramada en vez de un disco liso
	draw_texture_rect(VfxForge.veil(int(radius)), Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(0.07, 0.02, 0.16, 0.55))
	var edge: Array = VfxForge.RAMPS["gold" if _extra > 0 else "violet"]
	VfxForge.ring(self, Vector2.ZERO, r, 2.0, Color(edge[1] as Color, 0.7), 4, frame, 1.0)
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0 + float(frame) * 0.10
		VfxForge.line(self, Vector2(cos(a), sin(a)) * r, Vector2(cos(a + 0.12), sin(a + 0.12)) * r * 0.90, 2.0, edge[2] as Color)
