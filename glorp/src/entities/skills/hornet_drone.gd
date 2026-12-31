class_name HornetDrone
extends SkillEntity
## Dron Avispón. Con maestría (interceptor) derriba proyectiles enemigos cerca del jugador.

const FIRE_RANGE: float = 150.0
const FIRE_INTERVAL: float = 0.70
const SHIELD_INTERVAL: float = 3.0
const GUARD_RANGE: float = 64.0
const GUARD_INTERVAL: float = 2.0
const HEIGHT: float = 26.0
const ENTER_TIME: float = 0.45

var damage: float = 10.0
var shield_per_pulse: float = 6.0
var interceptor: bool = false

var _fire_cd: float = 0.3
var _shield_cd: float = SHIELD_INTERVAL
var _guard_cd: float = 0.3
var _flip: bool = false
var _kick: float = 0.0
var _muzzle_dir: Vector2 = Vector2.RIGHT
var _beam_to: Vector2 = Vector2.INF
var _beam_time: float = 0.0
var _extended: float = 0.0


func _start() -> void:
	add_to_group("hornet_drones")


func extend_life(seconds: float, cap: float) -> void:
	var extra: float = minf(seconds, cap - _extended)
	_extended += extra
	life += extra


func _ghost_step(delta: float) -> void:
	_kick = maxf(0.0, _kick - delta)
	_beam_time = maxf(0.0, _beam_time - delta)


func _step(delta: float) -> void:
	var player: Player = player_node()
	if player == null:
		return
	var goal: Vector2 = player.global_position + Vector2(cos(elapsed * 1.8) * 22.0, sin(elapsed * 1.8) * 10.0 - 2.0)
	global_position = global_position.lerp(goal, clampf(delta * 6.0, 0.0, 1.0))
	_kick = maxf(0.0, _kick - delta)
	_beam_time = maxf(0.0, _beam_time - delta)

	_shield_cd -= delta
	if _shield_cd <= 0.0:
		_shield_cd += SHIELD_INTERVAL
		GameState.add_shield(shield_per_pulse)
		VfxForge.play("plates", player.global_position, {"follow": player, "amount": 6, "life": 0.4, "gold": interceptor})

	if interceptor:
		_guard_cd -= delta
		if _guard_cd <= 0.0:
			_guard_cd = GUARD_INTERVAL if _intercept(player) else 0.08

	_fire_cd -= delta * PlayerPassives.overclock_rate() * FieldBattery.rate_for(get_tree(), global_position)
	if _fire_cd > 0.0:
		return
	var target: Node2D = SkillContext.nearest_enemy(get_tree(), global_position, FIRE_RANGE)
	if target == null:
		_fire_cd = 0.1
		return
	_fire_cd = FIRE_INTERVAL
	var muzzle: Vector2 = global_position + Vector2(0.0, -20.0)
	var dir: Vector2 = (target.global_position + Vector2(0.0, -6.0) - muzzle).normalized()
	_flip = dir.x < 0.0
	_muzzle_dir = dir
	_kick = 0.14
	var stats: ComputedStats = GameState.computed_stats
	var crit: bool = randf() < stats.crit_chance
	var proj: Projectile = player.spawn_projectile(muzzle, dir, 230.0, damage * (stats.crit_multiplier if crit else 1.0), GameEnums.DamageType.BIZARRE_TECH, "proj_tech", 0.9, false, crit, 0.0)
	if proj != null:
		proj.hit_source = PlayerPassives.SRC_INDIRECT
	SoundManager.play_sfx("sk_drone_shot", 0.12, -12.0)


## Derriba el proyectil enemigo más cercano al jugador. True si había alguno.
func _intercept(player: Player) -> bool:
	var wr: Node = world()
	if wr == null:
		return false
	var best: Projectile = null
	for n: Node in (wr.call("get_effects_layer") as Node).get_children():
		var proj: Projectile = n as Projectile
		if proj == null or proj.is_from_player() or proj.is_queued_for_deletion():
			continue
		var d: float = proj.global_position.distance_to(player.global_position)
		if d <= GUARD_RANGE and (best == null or d < best.global_position.distance_to(player.global_position)):
			best = proj
	if best == null:
		return false
	_beam_to = best.global_position
	_beam_time = 0.16
	VfxForge.play("spark", _beam_to, {"ramp": "gold", "radius": 11.0, "amount": 7})
	SoundManager.play_sfx("sk_drone_intercept", 0.10, -10.0)
	best.queue_free()
	return true


func _finish() -> void:
	VfxForge.play("smoke", global_position + Vector2(0.0, -14.0), {"ramp": "smoke", "radius": 12.0, "amount": 5, "life": 0.45})
	EngineerSkills.scrap_blast(global_position, get_tree())


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var left: float = life - elapsed
	# Entra en picado desde arriba y, al acabarse la batería, cae a trompicones
	var enter: float = 1.0 - minf(1.0, elapsed / ENTER_TIME)
	var height: float = HEIGHT + 70.0 * enter * enter + sin(elapsed * 5.0) * 1.5
	var wobble: float = 0.0
	if left < 0.6:
		height *= maxf(0.15, left / 0.6)
		wobble = 2.0 if frame % 2 == 0 else -2.0
	VfxForge.shadow(self, Vector2.ZERO, 5.0 - 2.0 * enter)
	var body := Vector2(wobble + 24.0 * enter * (1.0 if _flip else -1.0), -roundf(height)).round()
	if _kick > 0.0:
		body -= (_muzzle_dir * 2.0).round()
	# Alas: dos fotogramas de batido con estela
	var up: bool = frame % 2 == 0
	var glass := Color(0.75, 1.0, 1.0, 0.8)
	for s: float in [-1.0, 1.0]:
		var root: Vector2 = body + Vector2(s * 4.0, 2.0)
		VfxForge.line(self, root, root + Vector2(s * 7.0, -5.0 if up else 1.0), 2.0, glass)
		VfxForge.line(self, root + Vector2(0.0, 1.0), root + Vector2(s * 6.0, -1.0 if up else 4.0), 1.0, Color(glass, 0.4))
	var t: Texture2D = SkillSprites.get_sprite("drone")
	draw_set_transform(body, 0.0, Vector2(-1.0 if _flip else 1.0, 1.0))
	draw_texture(t, Vector2(-6.0, 0.0))
	if interceptor:
		VfxForge.px(self, Vector2(1.0, 3.0), 4.0, 2.0, Color("#ff5a4a") if frame % 10 < 7 else Color("#ffd25a"))
		VfxForge.line(self, Vector2(-3.0, -1.0), Vector2(-5.0, -5.0), 1.0, Color("#ffd25a"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Tobera
	VfxForge.px(self, body + Vector2(-1.0, 9.0), 2.0, 2.0 + float(frame % 3), Color("#ff9f43"))
	if enter > 0.0 or left < 0.6:
		VfxForge.puff(self, body + Vector2(0.0, 13.0 if enter > 0.0 else -4.0), 7.0, VfxForge.RAMPS["smoke"], fposmod(elapsed * 4.0, 1.0), frame)
	if _kick > 0.07:
		VfxForge.star(self, body + Vector2(0.0, 5.0) + _muzzle_dir * 9.0, 5.0, VfxForge.RAMPS["tesla"])
	if _beam_time > 0.0:
		VfxForge.line(self, body + Vector2(0.0, 4.0), to_local(_beam_to), 3.0, Color("#ff9f43"))
		VfxForge.line(self, body + Vector2(0.0, 4.0), to_local(_beam_to), 1.0, Color("#fff0b8"))
