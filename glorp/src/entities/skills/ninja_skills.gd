class_name NinjaSkills
extends RefCounted

const JADE: Color = Color("#48E59B")
const VIOLET: Color = Color("#B46BFF")
const PHYS: int = GameEnums.DamageType.PHYSICAL


static func handlers() -> Dictionary:
	return {
		"ninja_clones": clones,
		"ninja_shuriken": shuriken,
		"ninja_smoke": smoke,
		"ninja_rush": rush,
	}


static func clones(ctx: SkillContext) -> bool:
	ctx.sfx("ninja_clone", 0.06, -5.5)
	if ctx.world == null:
		return false
	var count: int = 1 if ctx.rank <= 1 else 2
	if GameState.get_tag_rank("shadow_ambush") > 0:
		count += 1
	var dmg: float = (10.0 + ctx.stats.dark_damage * 0.75 + ctx.phys() * 0.45) * (1.0 + 0.18 * float(ctx.rank - 1)) * ctx.power
	for i: int in range(count):
		var ang: float = TAU / float(count) * float(i) + randf_range(-0.25, 0.25)
		var clone: Node2D = ctx.world.call("spawn_shadow_clone", ctx.player.global_position + Vector2.from_angle(ang) * 24.0, dmg, 10.0) as Node2D
		if clone != null:
			ctx.burst(clone.global_position + Vector2(0.0, -7.0), VIOLET, 16.0)
	ctx.burst(ctx.origin, JADE, 14.0)
	ctx.shake(1.4)
	return true


static func shuriken(ctx: SkillContext) -> bool:
	ctx.sfx("shuriken", 0.08, -6.5)
	var dmg: float = (8.0 + ctx.phys() * 0.65 + ctx.attr("dexterity") * 1.4) * ctx.scale
	for i: int in range(5):
		var dir: Vector2 = ctx.aim.rotated(deg_to_rad(11.0) * float(i - 2))
		ctx.projectile(dir, 265.0, dmg, PHYS, "proj_shuriken", 0.85, true, ctx.stats.life_leech)
	ctx.burst(ctx.origin + ctx.aim * 8.0, JADE, 12.0)
	ctx.shake(1.2)
	return true


static func smoke(ctx: SkillContext) -> bool:
	ctx.player.enter_stealth(ctx.by_rank([1.5, 2.0, 2.5]))
	ctx.player.passives.prime_ambush(4.0, ctx.by_rank([0.40, 0.60, 0.80]) + (ctx.power - 1.0))
	for enemy: Node2D in SkillContext.enemies_in(ctx.player.get_tree(), ctx.player.global_position, ctx.node.range_px):
		(enemy.get("status") as StatusEffects).apply_slow(0.40, 2.5)
	var cloud := SmokeCloud.new()
	cloud.life = 1.4
	cloud.radius = ctx.node.range_px
	ctx.deploy(cloud, ctx.player.global_position, true)
	ctx.sfx("smoke_bomb", 0.05, -5.5)
	return true


static func rush(ctx: SkillContext) -> bool:
	var from: Vector2 = ctx.player.global_position
	var to: Vector2 = ctx.player.last_walkable_towards(from + ctx.aim * ctx.node.range_px, true)
	var dmg: float = (12.0 + ctx.phys() * 1.25 + ctx.attr("dexterity") * 1.8) * ctx.scale
	for enemy: Node2D in SkillContext.enemies_in(ctx.player.get_tree(), (from + to) * 0.5, from.distance_to(to) * 0.5 + 24.0):
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, from, to)
		if closest.distance_to(enemy.global_position) > 18.0 + (12.0 if enemy.is_in_group("boss") else 0.0):
			continue
		ctx.leech(ctx.hit(enemy, dmg, PHYS) * ctx.stats.life_leech)
		if ctx.world != null:
			ctx.world.call("spawn_slash_arc", enemy.global_position + Vector2(0.0, -6.0), ctx.aim.orthogonal(), 18.0, JADE)
		if not SkillContext.is_alive(enemy):
			ctx.refresh_cooldown = true
	if ctx.world != null:
		ctx.world.call("spawn_beam_effect", from + Vector2(0.0, -6.0), to + Vector2(0.0, -6.0), JADE)
	ctx.player.force_move(to, 0.14, 0.0, Callable())
	ctx.sfx("blade_flurry", 0.06, -5.5)
	ctx.shake(2.0)
	return true
