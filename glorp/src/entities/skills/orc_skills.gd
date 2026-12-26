class_name OrcSkills
extends RefCounted

const BLOOD: Color = Color("#E85A3C")
const EMBER: Color = Color("#FFB347")
const PHYS: int = GameEnums.DamageType.PHYSICAL


static func handlers() -> Dictionary:
	return {
		"orc_whirlwind": whirlwind,
		"orc_warcry": warcry,
		"orc_leap": leap,
		"orc_totem": totem,
	}


static func whirlwind(ctx: SkillContext) -> bool:
	ctx.sfx("orc_whirlwind", 0.06, -5.5)
	ctx.player.start_whirlwind(ctx.node.range_px, ctx.scale)
	return true


static func warcry(ctx: SkillContext) -> bool:
	ctx.sfx("orc_warcry", 0.05, -5.0)
	ctx.player.start_warcry()
	var radius: float = ctx.node.range_px
	var dmg: float = (14.0 + ctx.stats.physical_damage * 0.95 + ctx.attr("strength") * 1.6) * ctx.scale * ctx.player.get_phys_damage_mult()
	ctx.leech(ctx.hit_area(ctx.player.global_position, radius, dmg, PHYS, 225.0) * ctx.stats.life_leech)
	ctx.burst(ctx.origin, BLOOD, radius)
	ctx.burst(ctx.origin, EMBER, radius * 0.65)
	ctx.shake(3.2)
	EventBus.floating_text_requested.emit(ctx.origin + Vector2(0.0, -18.0), "¡GRITO! +35% Dmg", EMBER)
	return true


static func leap(ctx: SkillContext) -> bool:
	var landing: Vector2 = ctx.player.last_walkable_towards(ctx.target_point(), true)
	ctx.sfx("dash", 0.05, -6.0)
	ctx.player.force_move(landing, 0.42, 34.0, func() -> void:
		var here: Vector2 = ctx.player.global_position
		var dmg: float = (18.0 + ctx.phys() * 1.5 + ctx.attr("strength") * 2.0) * ctx.scale
		for enemy: Node2D in SkillContext.enemies_in(ctx.player.get_tree(), here, 58.0):
			(enemy.get("status") as StatusEffects).apply_slow(0.50, 2.0)
		ctx.leech(ctx.hit_area(here, 58.0, dmg, PHYS, 150.0) * ctx.stats.life_leech)
		ctx.burst(here, BLOOD, 58.0)
		ctx.burst(here, EMBER, 36.0)
		ctx.shake(5.0)
		ctx.sfx("heavy_slam", 0.05, -4.0)
	)
	return true


static func totem(ctx: SkillContext) -> bool:
	for old: Node in ctx.player.get_tree().get_nodes_in_group("war_totems"):
		old.queue_free()
	var t := WarTotem.new()
	t.life = 10.0
	t.radius = ctx.node.range_px
	t.damage_bonus = ctx.by_rank([0.15, 0.25, 0.35]) * ctx.power
	ctx.deploy(t, ctx.player.last_walkable_towards(ctx.player.global_position + ctx.aim * 20.0, false))
	ctx.burst(t.global_position, BLOOD, 40.0)
	ctx.shake(2.0)
	ctx.sfx("totem", 0.04, -5.0)
	return true
