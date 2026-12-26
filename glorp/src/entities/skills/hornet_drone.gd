class_name HornetDrone
extends SkillEntity

const FIRE_RANGE: float = 150.0
const FIRE_INTERVAL: float = 0.70
const SHIELD_INTERVAL: float = 3.0

var damage: float = 10.0
var shield_per_pulse: float = 6.0

var _fire_cd: float = 0.3
var _shield_cd: float = SHIELD_INTERVAL
var _flip: bool = false


func _start() -> void:
	add_to_group("hornet_drones")


func _step(delta: float) -> void:
	var player: Player = player_node()
	if player == null:
		return
	var goal: Vector2 = player.global_position + Vector2(cos(elapsed * 1.8) * 22.0, sin(elapsed * 1.8) * 10.0 - 2.0)
	global_position = global_position.lerp(goal, clampf(delta * 6.0, 0.0, 1.0))

	_shield_cd -= delta
	if _shield_cd <= 0.0:
		_shield_cd += SHIELD_INTERVAL
		GameState.add_shield(shield_per_pulse)
		burst(player.global_position + Vector2(0.0, -7.0), Color("#42F5E6"), 14.0)

	_fire_cd -= delta * PlayerPassives.overclock_rate()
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
	var stats: ComputedStats = GameState.computed_stats
	var crit: bool = randf() < stats.crit_chance
	var proj: Projectile = player.spawn_projectile(muzzle, dir, 230.0, damage * (stats.crit_multiplier if crit else 1.0), GameEnums.DamageType.BIZARRE_TECH, "proj_tech", 0.9, false, crit, 0.0)
	if proj != null:
		proj.hit_source = PlayerPassives.SRC_INDIRECT
	SoundManager.play_sfx("shoot", 0.18, -14.0)


func _finish() -> void:
	burst(global_position + Vector2(0.0, -20.0), Color("#FF9F43"), 14.0)


func _draw() -> void:
	draw_shadow(4.5)
	var y: float = -26.0 + sin(elapsed * 5.0) * 1.5
	var wing: float = 3.5 if fposmod(elapsed, 0.08) < 0.04 else 1.0
	draw_line(Vector2(-3.0, y + 3.0), Vector2(-9.0, y + 1.0 - wing), Color(0.75, 1.0, 1.0, 0.75), 1.6)
	draw_line(Vector2(3.0, y + 3.0), Vector2(9.0, y + 1.0 - wing), Color(0.75, 1.0, 1.0, 0.75), 1.6)
	var tex: Texture2D = SkillSprites.get_sprite("drone")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if _flip else 1.0, 1.0))
	draw_texture(tex, Vector2(-6.0, y))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
