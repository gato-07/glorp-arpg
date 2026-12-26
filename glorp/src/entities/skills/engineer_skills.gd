class_name EngineerSkills
extends RefCounted

const TESLA: Color = Color("#42F5E6")
const TECH: int = GameEnums.DamageType.BIZARRE_TECH
const MINE_COUNT: int = 3


static func handlers() -> Dictionary:
	return {
		"eng_tesla": tesla,
		"eng_turret": turret,
		"eng_mines": mines,
		"eng_drone": drone,
	}


static func tesla(ctx: SkillContext) -> bool:
	ctx.sfx("tesla_zap", 0.08, -6.5)
	var best: Node2D = ctx.enemy_near_cursor(ctx.node.range_px + 45.0)
	if best == null:
		if ctx.world != null:
			var pts: Array[Vector2] = [ctx.origin, ctx.origin + ctx.aim * 64.0]
			ctx.world.call("spawn_chain_lightning", pts)
		return true
	var dmg: float = (12.0 + ctx.stats.tech_damage * 1.45) * ctx.scale
	ctx.leech(ctx.hit(best, dmg, TECH) * ctx.stats.life_leech)
	ctx.player.trigger_chain_lightning(best, dmg * 0.85, 2 + ctx.rank + GameState.get_tag_rank("chain_mastery"))
	ctx.shake(2.0)
	return true


static func turret(ctx: SkillContext) -> bool:
	ctx.sfx("turret_deploy", 0.05, -6.5)
	if ctx.world == null:
		return false
	var dist: float = clampf(ctx.cursor.distance_to(ctx.player.global_position), 20.0, 56.0)
	var dmg: float = (6.0 + ctx.stats.tech_damage * 0.95) * ctx.scale
	var t: Node2D = ctx.world.call("spawn_turret", ctx.player.global_position + ctx.aim * dist, dmg, 9.0 + PlayerPassives.overclock_extra_time(), GameState.get_tag_rank("chain_mastery")) as Node2D
	if t != null:
		ctx.burst(t.global_position + Vector2(0.0, -6.0), TESLA, 16.0)
	ctx.shake(1.5)
	return true


static func mines(ctx: SkillContext) -> bool:
	var center: Vector2 = ctx.target_point()
	for i: int in range(MINE_COUNT):
		var mine := PercussiveMine.new()
		mine.life = 12.0
		mine.damage = (16.0 + ctx.stats.tech_damage * 1.5) * ctx.scale
		var spot: Vector2 = center + Vector2.from_angle(TAU * float(i) / float(MINE_COUNT) - PI * 0.5) * 22.0
		ctx.deploy(mine, ctx.player.last_walkable_between(center, spot))
	ctx.sfx("mine_beep", 0.05, -6.0)
	return true


static func drone(ctx: SkillContext) -> bool:
	# Solo un dron activo: el nuevo sustituye al anterior.
	for old: Node in ctx.player.get_tree().get_nodes_in_group("hornet_drones"):
		old.queue_free()
	var d := HornetDrone.new()
	d.life = 14.0 + PlayerPassives.overclock_extra_time()
	d.damage = (6.0 + ctx.stats.tech_damage * 0.75) * ctx.scale
	d.shield_per_pulse = ctx.by_rank([6.0, 9.0, 12.0]) * ctx.power
	ctx.deploy(d, ctx.player.global_position + Vector2(-14.0, -4.0))
	ctx.burst(d.global_position, TESLA, 14.0)
	ctx.sfx("turret_deploy", 0.10, -6.0)
	return true
