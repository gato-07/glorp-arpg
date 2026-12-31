class_name LateBrain
extends BossBrain
## Lo que comparten los tres últimos jefes: actos de varios golpes (el jefe se planta hasta que
## acaban y no empieza otro ataque encima), muros con tope y disparos de BossShot.

const MAX_WALLS: int = 6

var _act_left: float = 0.0


## Empieza un acto de esa duración: el gesto se sostiene y nada lo interrumpe.
func begin_act(duration: float) -> void:
	_act_left = duration
	boss.set_busy(true)
	boss.hold_gesture(duration)


func tick(delta: float, player: Node2D) -> void:
	if _act_left > 0.0:
		_act_left -= delta
		act_step(delta, player)
		if _act_left <= 0.0:
			boss.set_busy(false)
			boss.release_now()


## Cada paso mientras dura el acto.
func act_step(_delta: float, _player: Node2D) -> void:
	pass


func later(delay: float, kind: String, extra: Dictionary = {}) -> void:
	var act: Dictionary = {"delay": delay, "kind": kind}
	act.merge(extra)
	boss._queued_actions.append(act)


func helpers_alive() -> int:
	return boss._minions.filter(func(n: Variant) -> bool: return is_instance_valid(n) and not (n as Node).is_queued_for_deletion()).size()


## Refuerzos hasta el tope, a los lados del jefe.
func call_help(enemy_type: String, count: int, cap: int) -> void:
	var side: Vector2 = boss.aim_at(boss.get_player()).orthogonal()
	for i: int in range(mini(count, cap - helpers_alive())):
		boss.summon(enemy_type, side * (46.0 if i % 2 == 0 else -46.0))


func shot(kind: String, dir: Vector2, speed: float, dmg: float, bounces: int = 2) -> void:
	var wr: WorldRoot = boss._get_world_root() as WorldRoot
	if wr != null:
		var tuned: float = Projectile.tuned_speed_for(speed, false, "proj_gear")
		wr.spawn_boss_shot(kind, boss.global_position + dir * 14.0, dir * tuned, dmg, float(BossShot.KINDS[kind]["life"]) * speed / tuned, bounces)


## Muros en pie o ya anunciados, como tramos [desde, hasta].
func walls() -> Array:
	var out: Array = []
	for list: Array[Dictionary] in [boss._layer.zones, boss._layer.warnings]:
		for h: Dictionary in list:
			if h.has("solid"):
				var a: Vector2 = h["pos"] as Vector2
				out.append([a, a + Vector2.from_angle(float(h["dir"])) * float(h["len"])])
	return out


func _open(at: Vector2) -> bool:
	var z: ZoneData = boss._zone()
	if z == null:
		return true
	var t: Vector2i = z.world_to_tile(at)
	return z.is_walkable(t.x, t.y)


## Muro centrado en un punto. Se recorta a lo pisable; si no cabe o ya hay demasiados, no sale.
func wall(kind: String, center: Vector2, angle: float, length: float, fuse: float, dmg: float, linger: float, color: Color, half: float = 9.0) -> bool:
	if walls().size() >= MAX_WALLS or not _open(center):
		return false
	var d := Vector2.from_angle(angle)
	var ends: Array[float] = [0.0, 0.0]
	for k: int in range(2):
		var s: float = -1.0 if k == 0 else 1.0
		while ends[k] < length * 0.5 and _open(center + d * s * (ends[k] + 4.0)):
			ends[k] += 4.0
	var total: float = ends[0] + ends[1]
	if total < 20.0:
		return false
	boss._add_hazard(center - d * ends[0], total * 0.5, fuse, dmg, GameEnums.DamageType.PHYSICAL, color, {
		"shape": "line", "dir": angle, "len": total, "half": half, "solid": kind, "linger": linger, "tick_damage": 0.0, "shake": 2.0})
	return true


## Tramo recto que hiere.
func band(from: Vector2, dir: Vector2, length: float, half: float, fuse: float, dmg: float, dmg_type: int, color: Color, extra: Dictionary = {}) -> void:
	var full: Dictionary = {"shape": "line", "dir": dir.angle(), "len": length, "half": half}
	full.merge(extra, true)
	boss._add_hazard(from, length * 0.5, fuse, dmg, dmg_type, color, full)
