class_name WarlockSkills
extends RefCounted

const VOID: Color = Color("#B46BFF")
const DARK: int = GameEnums.DamageType.DARK_MAGIC


static func handlers() -> Dictionary:
	return {
		"warlock_lance": lance,
		"warlock_entropy": entropy,
		"warlock_agony": agony,
		"warlock_tentacle": tentacle,
	}


static func lance(ctx: SkillContext) -> bool:
	ctx.sfx("warlock_curse", 0.08, -7.0)
	var dmg: float = (14.0 + ctx.stats.dark_damage * 1.35 + ctx.phys() * 0.35) * ctx.scale
	ctx.projectile(ctx.aim, 240.0, dmg, DARK, "proj_void", 0.85, true, maxf(0.10, ctx.stats.life_leech + 0.06))
	ctx.burst(ctx.origin + ctx.aim * 8.0, VOID, 12.0)
	ctx.shake(1.5)
	return true


static func entropy(ctx: SkillContext) -> bool:
	ctx.sfx("warlock_curse", 0.04, -5.5)
	var dmg: float = (18.0 + ctx.stats.dark_damage * 1.8 + ctx.attr("intelligence") * 0.9) * ctx.scale
	if ctx.world != null:
		ctx.world.call("spawn_aoe_blast", ctx.origin, ctx.node.range_px, VOID, dmg, DARK, 0.14)
	ctx.shake(3.0)
	return true


static func agony(ctx: SkillContext) -> bool:
	var target: Node2D = ctx.enemy_near_cursor(ctx.node.range_px)
	if target == null:
		return false
	ctx.sfx("warlock_curse", 0.10, -6.5)
	var total: float = (20.0 + ctx.stats.dark_damage * 2.6) * ctx.scale
	(target.get("status") as StatusEffects).apply_dot("agony", total / 6.0, 6.0, DARK, 1, ctx.rank + 1)
	if ctx.world != null and ctx.world.has_method("spawn_beam_effect"):
		ctx.world.call("spawn_beam_effect", ctx.origin, target.global_position + Vector2(0.0, -8.0), VOID)
	ctx.burst(target.global_position + Vector2(0.0, -8.0), VOID, 18.0)
	return true


static func tentacle(ctx: SkillContext) -> bool:
	var t := UmbralTentacle.new()
	t.life = 8.0
	t.damage = (9.0 + ctx.stats.dark_damage * 0.95) * ctx.scale
	ctx.deploy(t, ctx.target_point())
	ctx.burst(t.global_position, VOID, 26.0)
	ctx.sfx("void_summon", 0.05, -5.5)
	return true
