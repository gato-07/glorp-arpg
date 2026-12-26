class_name ClericSkills
extends RefCounted

const LIGHT: Color = Color("#FFF3A8")
const WHITE: int = GameEnums.DamageType.WHITE_MAGIC


static func handlers() -> Dictionary:
	return {
		"cleric_aegis": aegis,
		"cleric_hammer": hammer,
		"cleric_judgment": judgment,
		"cleric_sanctuary": sanctuary,
	}


static func aegis(ctx: SkillContext) -> bool:
	ctx.sfx("cleric_heal", 0.05, -6.5)
	GameState.add_shield((26.0 + float(ctx.rank) * 12.0 + ctx.attr("white_magic") * 3.5) * ctx.power)
	var radius: float = ctx.node.range_px
	ctx.hit_area(ctx.player.global_position, radius, (10.0 + ctx.stats.white_damage * 0.75) * ctx.scale, WHITE, 160.0, false)
	ctx.burst(ctx.origin, LIGHT, radius)
	ctx.shake(1.8)
	var nova_rank: int = GameState.get_tag_rank("white_nova")
	if nova_rank > 0 and ctx.world != null:
		var nova_dmg: float = (18.0 + ctx.stats.white_damage * 1.35) * ctx.scale * (1.0 + 0.30 * float(nova_rank - 1))
		ctx.world.call("spawn_aoe_blast", ctx.origin, radius * 1.15, LIGHT, nova_dmg, WHITE, 0.0)
	return true


static func hammer(ctx: SkillContext) -> bool:
	ctx.sfx("cleric_heal", 0.12, -8.0)
	ctx.projectile(ctx.aim, 195.0, (ctx.stats.white_damage * 1.15 + ctx.phys() * 0.55) * ctx.scale, WHITE, "proj_holy", 0.85, false, ctx.stats.life_leech)
	ctx.burst(ctx.origin + ctx.aim * 8.0, LIGHT, 12.0)
	ctx.shake(1.8)
	return true


static func judgment(ctx: SkillContext) -> bool:
	var strike := DelayedStrike.new()
	strike.kind = "judgment"
	strike.delay = 0.40
	strike.radius = 36.0
	strike.damage = (24.0 + ctx.stats.white_damage * 2.2) * ctx.scale
	strike.damage_type = WHITE
	strike.color = LIGHT
	strike.freeze_time = 0.8
	strike.impact_sfx = "holy_smite"
	ctx.deploy(strike, ctx.target_point(), true)
	ctx.sfx("cleric_heal", 0.05, -9.0)
	return true


static func sanctuary(ctx: SkillContext) -> bool:
	var zone := GroundZone.new()
	zone.kind = "sanctuary"
	zone.life = 6.0
	zone.radius = ctx.node.range_px
	zone.damage = (4.0 + ctx.stats.white_damage * 0.35) * ctx.scale
	zone.damage_type = WHITE
	zone.color = LIGHT
	zone.heal_ratio_per_sec = ctx.by_rank([0.02, 0.03, 0.04]) * ctx.power
	ctx.deploy(zone, ctx.player.global_position)
	ctx.burst(ctx.player.global_position, LIGHT, zone.radius)
	ctx.sfx("cleric_heal", 0.03, -5.5)
	return true
