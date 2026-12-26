class_name MageSkills
extends RefCounted

const ARCANE: Color = Color("#74C7FF")
const WHITE: int = GameEnums.DamageType.WHITE_MAGIC


static func handlers() -> Dictionary:
	return {
		"mage_bolt": bolt,
		"mage_nova": nova,
		"mage_meteor": meteor,
		"mage_blizzard": blizzard,
	}


static func bolt(ctx: SkillContext) -> bool:
	ctx.sfx("mage_cast", 0.08, -7.0)
	var dmg: float = (ctx.attr("intelligence") * 2.4 + ctx.stats.white_damage * 0.5 + 10.0) * ctx.scale
	ctx.projectile(ctx.aim, 265.0, dmg, WHITE, "proj_arcane", 0.80, false, ctx.stats.life_leech)
	ctx.burst(ctx.origin + ctx.aim * 8.0, ARCANE, 10.0)
	ctx.shake(1.1)
	return true


static func nova(ctx: SkillContext) -> bool:
	ctx.sfx("mage_cast", 0.04, -5.5)
	var radius: float = ctx.node.range_px
	if ctx.world != null and ctx.world.has_method("spawn_arcane_nova"):
		ctx.world.call("spawn_arcane_nova", ctx.origin, radius, ARCANE)
	ctx.hit_area(ctx.player.global_position, radius, (18.0 + ctx.attr("intelligence") * 2.2 + ctx.stats.white_damage) * ctx.scale, WHITE, 185.0)
	return true


static func meteor(ctx: SkillContext) -> bool:
	var dmg: float = (30.0 + ctx.attr("intelligence") * 4.0 + ctx.stats.white_damage) * ctx.scale
	var strike := DelayedStrike.new()
	strike.kind = "meteor"
	strike.delay = 0.75
	strike.radius = 48.0
	strike.damage = dmg
	strike.damage_type = WHITE
	strike.color = Color("#FF8A3C")
	strike.dot_id = "burn"
	strike.dot_dps = dmg * 0.40 / 3.0
	strike.dot_time = 3.0
	strike.knockback = 120.0
	strike.impact_sfx = "fire_blast"
	ctx.deploy(strike, ctx.target_point(), true)
	ctx.sfx("mage_cast", 0.03, -7.0)
	return true


static func blizzard(ctx: SkillContext) -> bool:
	var zone := GroundZone.new()
	zone.kind = "blizzard"
	zone.life = 5.0
	zone.radius = 60.0
	zone.damage = (5.0 + ctx.attr("intelligence") * 0.55 + ctx.stats.white_damage * 0.15) * ctx.scale
	zone.damage_type = WHITE
	zone.color = Color("#A6E9FF")
	zone.slow = ctx.by_rank([0.35, 0.45, 0.55])
	ctx.deploy(zone, ctx.target_point())
	ctx.sfx("frost", 0.05, -5.5)
	return true
