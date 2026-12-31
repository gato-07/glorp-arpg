class_name OrcSkills
extends RefCounted

const BLOOD: Color = Color("#E85A3C")
const EMBER: Color = Color("#FFB347")
const PHYS: int = GameEnums.DamageType.PHYSICAL
const LEAP_RADIUS: float = 58.0


static func handlers() -> Dictionary:
	return {
		"orc_whirlwind": whirlwind,
		"orc_warcry": warcry,
		"orc_leap": leap,
		"orc_totem": totem,
		"orc_fissure": fissure,
		"orc_undying": undying,
		"orc_boulder": boulder,
	}


static func pose(ctx: SkillContext, anim: String, time: float, squash: Vector2, swing: bool = false) -> void:
	if not ctx.echo:
		ctx.player.play_skill_pose.call_deferred(anim, time, squash, swing, ctx.aim)


static func whirlwind(ctx: SkillContext) -> bool:
	ctx.sfx("sk_whirlwind", 0.05, -5.5)
	var mastered: bool = GameState.is_mastered("orc_whirlwind")
	ctx.player.start_whirlwind(ctx.node.range_px, ctx.scale, mastered)
	VfxForge.play("shock", ctx.player.global_position, {"ramp": "blood", "radius": ctx.node.range_px, "life": 0.3, "ground": true, "gold": mastered})
	return true


## Hojas del Torbellino, en el _draw del jugador: dos medias lunas tumbadas que giran a saltos.
static func draw_whirlwind(c: CanvasItem, radius: float, angle: float, time: float, pull: bool) -> void:
	var frame: int = int(time * VfxForge.FPS)
	var a: float = roundf(angle / 0.35) * 0.35
	var mid := Vector2(0.0, -6.0)
	VfxForge.crescent(c, mid, a, radius * 0.86, 1.25, 5.0, VfxForge.RAMPS["blood"], 0.44, 0.62)
	VfxForge.crescent(c, mid, a + PI, radius * 0.70, 1.15, 4.0, VfxForge.RAMPS["ember"], 0.44, 0.62)
	for i: int in range(10):
		var u: float = fposmod(float(frame) * 0.09 + VfxForge.rnd(3, i), 1.0)
		# Con maestría las briznas entran hacia el centro; si no, salen despedidas
		var d: float = radius * (1.15 - 0.85 * u if pull else 0.4 + 0.75 * u)
		var ang: float = angle * 0.6 + TAU * float(i) / 10.0 + u * 1.6
		var p: Vector2 = mid + Vector2(cos(ang) * d, sin(ang) * d * 0.62)
		VfxForge.px(c, p, 4.0 if pull else 3.0, 1.0 if pull else 2.0, VfxForge.RAMPS["gold" if pull else "dust"][1 if i % 3 != 0 else 2] as Color)


static func warcry(ctx: SkillContext) -> bool:
	ctx.sfx("sk_warcry", 0.04, -5.0)
	pose(ctx, "cast", 0.46, Vector2(1.30, 0.80))
	var mastered: bool = GameState.is_mastered("orc_warcry")
	var radius: float = ctx.node.range_px
	var fury: float = ctx.by_rank([6.0, 7.0, 8.0])
	if mastered:
		var heard: Array[Node2D] = SkillContext.enemies_in(ctx.player.get_tree(), ctx.player.global_position, radius)
		for enemy: Node2D in heard:
			(enemy.get("status") as StatusEffects).apply_freeze(0.5)
		fury += minf(5.0, float(heard.size()))
	ctx.player.start_warcry(fury)
	var dmg: float = (14.0 + ctx.stats.physical_damage * 0.95 + ctx.attr("strength") * 1.6) * ctx.scale * ctx.player.get_phys_damage_mult()
	ctx.leech(ctx.hit_area(ctx.player.global_position, radius, dmg, PHYS, 225.0) * ctx.stats.life_leech)
	VfxForge.play("roar", ctx.player.global_position + Vector2(0.0, -3.0), {"ramp": "blood", "radius": radius, "life": 0.5, "gold": mastered})
	VfxForge.play("dust", ctx.player.global_position, {"ramp": "dust", "radius": radius * 0.8, "amount": 14, "life": 0.5, "ground": true})
	ctx.shake(3.2)
	EventBus.floating_text_requested.emit(ctx.origin + Vector2(0.0, -18.0), "¡GRITO! %ds" % int(fury), EMBER)
	return true


static func leap(ctx: SkillContext) -> bool:
	var landing: Vector2 = ctx.player.last_walkable_towards(ctx.target_point(), true)
	var mastered: bool = GameState.is_mastered("orc_leap")
	ctx.sfx("sk_leap", 0.05, -6.0)
	VfxForge.play("dust", ctx.player.global_position, {"ramp": "dust", "radius": 22.0, "amount": 9, "life": 0.4, "ground": true})
	VfxForge.play("rocks", ctx.player.global_position, {"radius": 16.0, "amount": 4, "life": 0.5})
	VfxForge.play("reticle", landing, {"ramp": "gold" if mastered else "ember", "radius": LEAP_RADIUS * 0.7, "life": 0.42, "ground": true})
	ctx.player.force_move(landing, 0.42, 34.0, func() -> void:
		var here: Vector2 = ctx.player.global_position
		var dmg: float = (18.0 + ctx.phys() * 1.5 + ctx.attr("strength") * 2.0) * ctx.scale
		var crushed: Array[Node2D] = SkillContext.enemies_in(ctx.player.get_tree(), here, LEAP_RADIUS)
		var big: bool = crushed.any(func(e: Node2D) -> bool: return e.is_in_group("boss"))
		for enemy: Node2D in crushed:
			(enemy.get("status") as StatusEffects).apply_slow(0.50, ctx.by_rank([2.0, 2.5, 3.0]))
		ctx.leech(ctx.hit_area(here, LEAP_RADIUS, dmg, PHYS, 150.0) * ctx.stats.life_leech)
		ctx.player.play_skill_pose("slam", 0.34, Vector2(1.36, 0.66), true, Vector2.DOWN)
		VfxForge.play("crater", here, {"ramp": "ember", "radius": LEAP_RADIUS, "amount": 8, "life": 1.5, "ground": true, "gold": mastered})
		VfxForge.play("dust", here, {"ramp": "dust", "radius": LEAP_RADIUS, "amount": 14, "life": 0.45, "ground": true})
		VfxForge.play("rocks", here, {"radius": LEAP_RADIUS * 0.8, "amount": 9, "life": 0.75, "gold": mastered})
		if mastered and (big or crushed.size() >= 3):
			ctx.player.set_skill_cooldown("orc_leap", (ctx.player.full_skill_cooldown("orc_leap") - 0.42) * 0.5)
			VfxForge.play("charge", here, {"follow": ctx.player, "ramp": "gold", "radius": 26.0, "amount": 12, "life": 0.3})
		ctx.shake(5.0)
		ctx.sfx("sk_leap_land", 0.05, -4.0)
	)
	return true


static func totem(ctx: SkillContext) -> bool:
	for old: Node in ctx.player.get_tree().get_nodes_in_group("war_totems"):
		old.queue_free()
	pose(ctx, "slam", 0.36, Vector2(1.20, 0.80), true)
	var t := WarTotem.new()
	t.life = 10.0
	t.radius = ctx.node.range_px
	t.damage_bonus = ctx.by_rank([0.15, 0.25, 0.35]) * ctx.power
	if GameState.is_mastered("orc_totem"):
		t.stomp_damage = (8.0 + ctx.phys() * 0.35 + ctx.attr("strength") * 0.8) * ctx.power * ctx.node.damage_multiplier
	ctx.deploy(t, ctx.player.last_walkable_towards(ctx.player.global_position + ctx.aim * 20.0, false))
	ctx.sfx("sk_totem", 0.04, -5.0)
	return true


static func fissure(ctx: SkillContext) -> bool:
	pose(ctx, "slam", 0.36, Vector2(1.24, 0.78), true)
	var f := SeismicFissure.new()
	f.dir = ctx.aim
	f.length = maxf(24.0, ctx.player.last_walkable_between(ctx.player.global_position, ctx.player.global_position + ctx.aim * ctx.node.range_px).distance_to(ctx.player.global_position))
	f.damage = (14.0 + ctx.phys() * 1.15 + ctx.attr("strength") * 1.5) * ctx.scale
	f.stun = ctx.by_rank([0.5, 0.7, 0.9])
	f.forks = GameState.is_mastered("orc_fissure")
	ctx.deploy(f, ctx.player.global_position)
	VfxForge.play("dust", ctx.player.global_position, {"ramp": "dust", "radius": 20.0, "amount": 8, "life": 0.4, "ground": true})
	ctx.sfx("sk_fissure", 0.06, -6.0)
	ctx.shake(2.5)
	return true


static func undying(ctx: SkillContext) -> bool:
	pose(ctx, "cast", 0.44, Vector2(1.28, 0.80))
	var u := UndyingRage.new()
	u.life = ctx.by_rank([5.0, 6.0, 7.0])
	u.radius = ctx.node.range_px
	u.damage = (16.0 + ctx.phys() * 1.2 + ctx.attr("strength") * 1.5) * ctx.scale
	u.ratio = ctx.by_rank([0.60, 0.80, 1.0]) * ctx.power
	u.on_demand = GameState.is_mastered("orc_undying")
	ctx.deploy(u, ctx.player.global_position + Vector2(0.0, -1.0))
	VfxForge.play("charge", ctx.player.global_position, {"follow": ctx.player, "ramp": "blood", "radius": 30.0, "amount": 14, "life": 0.3})
	VfxForge.play("roar", ctx.player.global_position + Vector2(0.0, -3.0), {"ramp": "blood", "radius": 44.0, "life": 0.4})
	ctx.shake(3.0)
	ctx.sfx("sk_undying", 0.04, -6.0)
	return true


static func boulder(ctx: SkillContext) -> bool:
	pose(ctx, "heave", 1.2, Vector2(1.22, 0.80))
	var here: Vector2 = ctx.player.global_position
	var b := MountainBoulder.new()
	b.target = ctx.target_point()
	b.damage = (26.0 + ctx.phys() * 1.9 + ctx.attr("strength") * 2.4) * ctx.scale
	b.bounces = int(ctx.by_rank([3, 4, 5]))
	b.mastered = GameState.is_mastered("orc_boulder")
	ctx.deploy(b, here)
	VfxForge.play("crater", here, {"ramp": "ember", "radius": 26.0, "amount": 7, "life": 1.0, "ground": true})
	VfxForge.play("rocks", here, {"radius": 24.0, "amount": 7, "life": 0.6})
	VfxForge.play("reticle", b.target, {"ramp": "gold" if b.mastered else "ember", "radius": 36.0, "life": 0.78, "ground": true})
	# Tiembla al arrancarla, sube con ella y cae con el golpe
	ctx.camera([
		{"zoom": 1.25, "at": here + Vector2(0.0, -30.0), "lead": 0.6, "time": 0.38, "shake": 3.0},
		{"zoom": 1.0, "at": b.target, "lead": 0.55, "time": 0.36},
		{"zoom": 1.25, "at": b.target, "lead": 0.55, "time": 0.10, "hold": 0.35, "slow": [120, 0.25]},
	])
	ctx.sfx("sk_boulder", 0.04, -5.0)
	return true
