class_name MagnetHook
extends SkillEntity
## Arpón Magnético: atrae al enemigo alcanzado, o al jugador si se clava en un muro o un jefe.
## Con maestría ensarta hasta max_catch enemigos antes de recoger.

enum State { FLY, REEL_ENEMY, REEL_PLAYER, RETURN }

const SPEED: float = 430.0
const REEL_SPEED: float = 330.0
const GRAB_RADIUS: float = 11.0
const STOP_DIST: float = 24.0
## Tras el primer enganche, el arpón solo sigue este tramo en busca de más.
const PIERCE_REACH: float = 56.0

var dir: Vector2 = Vector2.RIGHT
var reach: float = 170.0
var damage: float = 20.0
var stun: float = 0.6
var max_catch: int = 1

var _state: int = State.FLY
var _travel: float = 0.0
var _timer: float = 0.0
var _caught: Array[Node2D] = []


func _start() -> void:
	life = 2.0


func _step(delta: float) -> void:
	var player: Player = player_node()
	if player == null:
		queue_free()
		return
	_timer += delta
	match _state:
		State.FLY:
			_fly(player, delta)
		State.REEL_ENEMY:
			_reel(player)
		State.REEL_PLAYER:
			if _timer > 0.5 or player.global_position.distance_to(global_position) < STOP_DIST:
				queue_free()
		State.RETURN:
			global_position = global_position.move_toward(player.global_position, SPEED * 1.4 * delta)
			if global_position.distance_to(player.global_position) < 8.0:
				queue_free()


func _reel(player: Player) -> void:
	_caught = _caught.filter(func(e: Variant) -> bool: return SkillContext.is_alive(e))
	if _caught.is_empty():
		_set_state(State.RETURN)
		return
	global_position = _caught.back().global_position
	for e: Node2D in _caught.duplicate():
		var to_player: Vector2 = player.global_position - e.global_position
		if to_player.length() <= STOP_DIST or _timer > 0.7:
			drag(e, Vector2.ZERO)
			(e.get("status") as StatusEffects).apply_freeze(stun)
			VfxForge.play("spark", e.global_position + Vector2(0.0, -7.0), {"ramp": "tesla", "radius": 12.0})
			VfxForge.play("dust", e.global_position, {"ramp": "dust", "radius": 14.0, "amount": 6, "ground": true})
			_caught.erase(e)
		else:
			drag(e, to_player.normalized() * REEL_SPEED)
	if _caught.is_empty():
		queue_free()


func _set_state(s: int) -> void:
	_state = s
	_timer = 0.0


func _fly(player: Player, delta: float) -> void:
	var next: Vector2 = global_position + dir * SPEED * delta
	var free: Vector2 = player.last_walkable_between(global_position, next)
	var hit: Node2D = null
	for enemy: Node2D in enemies_around((global_position + next) * 0.5, GRAB_RADIUS):
		if _caught.has(enemy):
			continue
		if hit == null or enemy.global_position.distance_squared_to(global_position) < hit.global_position.distance_squared_to(global_position):
			hit = enemy
	if hit != null:
		SoundManager.play_sfx("sk_hook_catch", 0.08, -6.0)
		shake(1.8)
		VfxForge.play("cross", hit.global_position + Vector2(0.0, -7.0), {"ramp": "gold" if max_catch > 1 else "tesla", "radius": 10.0, "aim": dir})
		VfxForge.play("gears", hit.global_position, {"radius": 14.0, "amount": 3, "life": 0.4})
		strike_direct(hit, damage, GameEnums.DamageType.BIZARRE_TECH)
		if hit.is_in_group("boss"):
			if _caught.is_empty():
				_pull_player(player, hit.global_position + (player.global_position - hit.global_position).limit_length(30.0))
			else:
				_set_state(State.REEL_ENEMY)
			return
		if _caught.is_empty():
			reach = minf(reach, _travel + PIERCE_REACH)
		_caught.append(hit)
		if _caught.size() >= max_catch:
			_set_state(State.REEL_ENEMY)
			return
	if free.distance_to(next) > 1.0:
		VfxForge.play("spark", global_position + Vector2(0.0, -7.0), {"ramp": "forge", "radius": 11.0})
		VfxForge.play("rocks", global_position, {"radius": 14.0, "amount": 4, "life": 0.5})
		SoundManager.play_sfx("sk_hook_wall", 0.08, -7.0)
		if _caught.is_empty():
			_pull_player(player, global_position)
		else:
			_set_state(State.REEL_ENEMY)
		return
	_travel += SPEED * delta
	global_position = next
	if _travel >= reach:
		_set_state(State.RETURN if _caught.is_empty() else State.REEL_ENEMY)


func _pull_player(player: Player, to: Vector2) -> void:
	_set_state(State.REEL_PLAYER)
	var dest: Vector2 = player.last_walkable_towards(to, true)
	player.force_move(dest, player.global_position.distance_to(dest) / 420.0, 0.0, Callable())
	VfxForge.play("dust", player.global_position, {"ramp": "dust", "radius": 16.0, "amount": 7, "ground": true})


func _draw() -> void:
	var player: Node2D = owner_node()
	if player == null:
		return
	var from: Vector2 = to_local(player.global_position) + Vector2(0.0, -8.0)
	var head := Vector2(0.0, -8.0)
	var n: int = maxi(2, int(from.distance_to(head) / 5.0))
	var side: Vector2 = (head - from).normalized().orthogonal()
	var taut: bool = _state != State.FLY
	# Cadena: eslabones de canto y de frente alternos; floja al volar, tensa y electrificada al recoger
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var slack: float = 0.0 if taut else sin(t * 12.0 - elapsed * 40.0) * 3.0 * sin(t * PI)
		var p: Vector2 = from.lerp(head, t) + side * slack
		if i % 2 == 0:
			VfxForge.px(self, p - Vector2(2.0, 2.0), 5.0, 5.0, VfxForge.INK)
			VfxForge.px(self, p - Vector2(1.0, 1.0), 3.0, 3.0, Color("#a9b4c4"))
			VfxForge.px(self, p, 1.0, 1.0, VfxForge.INK)
		else:
			VfxForge.px(self, p - Vector2(1.0, 1.0), 3.0, 3.0, VfxForge.INK)
			VfxForge.px(self, p, 1.0, 1.0, Color("#6d7789"))
	var frame: int = int(elapsed * VfxForge.FPS)
	if taut:
		VfxForge.bolt(self, from, head, VfxForge.RAMPS["tesla"], frame, 1.0, 0.9)
	# Cabeza: garra abierta en vuelo, cerrada al agarrar
	var metal: Color = Color("#ffd25a") if max_catch > 1 else Color("#d5dde8")
	var fwd: Vector2 = dir
	var ort: Vector2 = dir.orthogonal()
	var gape: float = 7.0 if _state == State.FLY else 3.0
	VfxForge.line(self, head - fwd * 6.0, head, 6.0, VfxForge.INK)
	VfxForge.line(self, head - fwd * 5.0, head - fwd, 4.0, Color("#C8372D"))
	for s: float in [-1.0, 1.0]:
		var elbow: Vector2 = head + fwd * 4.0 + ort * s * gape
		var tip: Vector2 = head + fwd * 10.0 + ort * s * (gape - 4.0)
		VfxForge.line(self, head + ort * s * 2.0, elbow, 4.0, VfxForge.INK)
		VfxForge.line(self, elbow, tip, 4.0, VfxForge.INK)
		VfxForge.line(self, head + ort * s * 2.0, elbow, 2.0, metal)
		VfxForge.line(self, elbow, tip, 2.0, metal)
	if max_catch > 1:
		VfxForge.line(self, head + fwd * 4.0, head + fwd * 14.0, 2.0, Color("#fff8d6"))
	if _state == State.FLY:
		for k: int in range(3):
			VfxForge.px(self, head - fwd * (10.0 + 5.0 * float(k)) + ort * (float((frame + k) % 3) - 1.0) * 4.0, 3.0 - float(k), 1.0, Color(VfxForge.RAMPS["tesla"][1] as Color, 0.7))
