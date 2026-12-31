class_name ClericSkills
extends RefCounted

const LIGHT: Color = Color("#FFF3A8")
const WHITE: int = GameEnums.DamageType.WHITE_MAGIC
const WARD_MAX: int = 5


static func handlers() -> Dictionary:
	return {
		"cleric_aegis": aegis,
		"cleric_hammer": hammer,
		"cleric_judgment": judgment,
		"cleric_sanctuary": sanctuary,
		"cleric_guard": guard,
		"cleric_chains": chains,
		"cleric_bell": bell,
		"cleric_choir": choir,
	}


## Runa que se traza sobre el héroe, gesto y maestría. Devuelve si la habilidad está dominada.
static func _open(ctx: SkillContext, pose: String, time: float, squash: Vector2) -> bool:
	ctx.pose = pose
	ctx.pose_time = time
	ctx.pose_squash = squash
	var mastered: bool = GameState.is_mastered(ctx.node.id)
	VfxArcane.play(ctx.player, "charge", ctx.player.global_position, {
		"follow": ctx.player, "glyph": ctx.node.id, "mastered": mastered,
		"colors": [VfxArcane.GLASS[1], VfxArcane.HOLY[1], VfxArcane.GLASS[2]] if mastered else VfxArcane.HOLY,
	})
	return mastered


static func aegis(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "cast", 0.36, Vector2(0.88, 1.18))
	ctx.sfx("sk_aegis", 0.05, -6.5)
	GameState.add_shield((20.0 + float(ctx.rank) * 10.0 + ctx.attr("white_magic") * 1.6) * ctx.power)
	var here: Vector2 = ctx.player.global_position
	var radius: float = ctx.node.range_px
	if mastered:
		_ward(ctx, radius)
	ctx.hit_area(here, radius, (10.0 + ctx.stats.white_damage * 0.75) * ctx.scale, WHITE, 160.0, false)
	VfxArcane.play(ctx.player, "aegis", here, {"radius": radius, "mastered": mastered})
	ctx.shake(1.8)
	var nova_rank: int = GameState.get_tag_rank("white_nova")
	if nova_rank > 0:
		var nova_dmg: float = (18.0 + ctx.stats.white_damage * 1.35) * ctx.scale * (1.0 + 0.30 * float(nova_rank - 1))
		ctx.hit_area(here, radius * 1.15, nova_dmg, WHITE)
		VfxArcane.play(ctx.player, "holy_nova", here, {"radius": radius * 1.15})
		ctx.sfx("sk_aegis_nova", 0.05, -10.0)
		# Maestría de Consagración: con el escudo al tope, la nova se repite.
		if GameState.is_mastered("cleric_consecration") and _shield_full(ctx):
			var again := DelayedStrike.new()
			again.kind = "holy_nova"
			again.delay = 0.40
			again.radius = radius * 1.15
			again.damage = nova_dmg
			again.damage_type = WHITE
			again.impact_sfx = "sk_aegis_nova"
			ctx.deploy(again, here)
	return true


## Maestría de Égida: deshace los proyectiles enemigos cercanos y los convierte en escudo.
static func _ward(ctx: SkillContext, radius: float) -> void:
	var gained: int = 0
	for proj: Projectile in SkillEntity.enemy_projectiles(ctx.player.get_tree(), ctx.player.global_position, radius):
		VfxArcane.play(ctx.player, "ward_pop", proj.global_position, {"to": ctx.origin - proj.global_position})
		proj.queue_free()
		gained += 1
	GameState.add_shield(ctx.stats.max_hp * 0.02 * float(mini(gained, WARD_MAX)))


static func _shield_full(ctx: SkillContext) -> bool:
	return GameState.current_shield >= ctx.stats.max_hp * GameState._get_shield_cap_ratio() - 0.5


static func hammer(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "slam", 0.34, Vector2(1.12, 0.90))
	ctx.sfx("sk_hammer", 0.06, -8.0)
	var dmg: float = (ctx.stats.white_damage * 1.15 + ctx.phys() * 0.55) * ctx.scale
	var crit: bool = ctx.roll_crit()
	var proj: Projectile = ctx.player.spawn_projectile(ctx.origin + ctx.aim * 9.0, ctx.aim, 195.0, dmg * (ctx.stats.crit_multiplier if crit else 1.0), WHITE, "proj_holy", 0.85, false, crit, ctx.stats.life_leech)
	if proj != null and mastered:
		proj.configure_boomerang(ctx.player, 0.70)
	var splash: float = dmg * ctx.by_rank([0.20, 0.30, 0.40])
	var player: Player = ctx.player
	ArcaneSkin.dress(proj, "hammer", mastered, func(struck: Node2D) -> void: _hammer_splash(player, struck, splash))
	VfxArcane.play(ctx.player, "muzzle", ctx.origin + ctx.aim * 10.0, {"dir": ctx.aim, "colors": VfxArcane.HOLY, "mastered": mastered})
	ctx.shake(1.8)
	return true


static func _hammer_splash(player: Player, struck: Node2D, dmg: float) -> void:
	SoundManager.play_sfx("sk_hammer_hit", 0.08, -8.0)
	Scenery.area(struck.global_position, 28.0)
	for enemy: Node2D in SkillContext.enemies_in(player.get_tree(), struck.global_position, 28.0):
		if enemy != struck:
			enemy.call("take_damage", dmg, WHITE, false, PlayerPassives.SRC_INDIRECT)


static func judgment(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "cast", 0.46, Vector2(0.90, 1.16))
	var center: Vector2 = ctx.target_point()
	ctx.deploy(_pillar(ctx, 0.40, 36.0, 1.0, mastered), center)
	if mastered:
		# Cuatro pilares menores cierran la cruz tres décimas después.
		for i: int in range(4):
			var at: Vector2 = center + Vector2.from_angle(PI * 0.5 * float(i)) * Vector2(48.0, 40.0)
			if ctx.player.last_walkable_between(center, at).distance_to(at) < 6.0:
				ctx.deploy(_pillar(ctx, 0.70, 20.0, 0.5, true), at)
	ctx.sfx("sk_judgment", 0.04, -7.0)
	return true


static func _pillar(ctx: SkillContext, delay: float, radius: float, share: float, mastered: bool) -> DelayedStrike:
	var strike := DelayedStrike.new()
	strike.kind = "judgment"
	strike.delay = delay
	strike.radius = radius
	strike.damage = (24.0 + ctx.stats.white_damage * 2.2) * ctx.scale * share
	strike.damage_type = WHITE
	strike.color = LIGHT
	strike.freeze_time = 0.8
	strike.impact_sfx = "sk_judgment_land" if share >= 1.0 else "sk_judgment_small"
	strike.mastered = mastered
	return strike


static func sanctuary(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "slam", 0.44, Vector2(1.14, 0.88))
	var zone := GroundZone.new()
	zone.kind = "sanctuary"
	zone.life = 6.0
	zone.radius = ctx.node.range_px
	zone.damage = (4.0 + ctx.stats.white_damage * 0.35) * ctx.scale
	zone.damage_type = WHITE
	zone.color = LIGHT
	zone.heal_ratio_per_sec = ctx.by_rank([0.015, 0.02, 0.025]) * ctx.power
	zone.mastered = mastered
	zone.follow_speed = 45.0 if mastered else 0.0
	ctx.deploy(zone, ctx.player.global_position)
	VfxArcane.play(ctx.player, "aegis", ctx.player.global_position, {"radius": zone.radius, "mastered": mastered})
	ctx.sfx("sk_sanctuary", 0.03, -5.5)
	return true


static func guard(ctx: SkillContext) -> bool:
	var g := HolyGuard.new()
	g.life = ctx.by_rank([1.0, 1.25, 1.5])
	g.mastered = _open(ctx, "shoot", g.life * 0.6, Vector2(1.10, 0.92))
	g.radius = ctx.node.range_px
	g.damage = (16.0 + ctx.stats.white_damage * 1.5) * ctx.scale
	g.shield_ratio = ctx.by_rank([0.04, 0.05, 0.06]) * ctx.power
	ctx.deploy(g, ctx.player.global_position)
	ctx.sfx("sk_guard", 0.05, -8.0)
	return true


static func chains(ctx: SkillContext) -> bool:
	var pool: Array[Node2D] = SkillContext.enemies_in(ctx.player.get_tree(), ctx.player.global_position, ctx.node.range_px)
	if pool.is_empty():
		return false
	var mastered: bool = _open(ctx, "attack_up", 0.42, Vector2(0.92, 1.12))
	pool.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(ctx.cursor) < b.global_position.distance_squared_to(ctx.cursor))
	pool.resize(mini(pool.size(), 3 + ctx.rank))
	var dmg: float = (10.0 + ctx.stats.white_damage * 0.9) * ctx.scale
	for enemy: Node2D in pool:
		ctx.hit(enemy, dmg, WHITE)
	pool = pool.filter(func(e: Node2D) -> bool: return SkillContext.is_alive(e))
	var c := PenanceChains.new()
	c.life = 6.0
	c.share = ctx.by_rank([0.12, 0.16, 0.20]) * ctx.power
	c.mastered = mastered
	c.rehooks = 4 if mastered else 0
	c.bind(pool)
	ctx.deploy(c, ctx.player.global_position, true)
	ctx.sfx("sk_chains", 0.05, -6.0)
	ctx.shake(2.0)
	return true


static func bell(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "raise", 0.95, Vector2(0.88, 1.18))
	var at: Vector2 = ctx.target_point()
	var b := DawnBell.new()
	b.damage = (26.0 + ctx.stats.white_damage * 2.2) * ctx.scale
	b.mastered = mastered
	b.tolls = 4 if mastered else 3
	b.mend = ctx.by_rank([0.015, 0.02, 0.025])
	b.boon = ctx.by_rank([0.10, 0.12, 0.15])
	ctx.deploy(b, at)
	# Mira al cielo con la caída y se queda en la campana mientras tañe
	ctx.camera([
		{"zoom": 1.0, "at": at + Vector2(0.0, -70.0), "lead": 0.5, "time": 0.40},
		{"zoom": 1.25, "at": at, "lead": 0.6, "time": 0.15, "hold": 0.55, "shake": 7.0, "slow": [90, 0.30]},
	])
	ctx.sfx("sk_bell", 0.03, -7.0)
	return true


static func choir(ctx: SkillContext) -> bool:
	for old: Node in ctx.player.get_tree().get_nodes_in_group(DawnChoir.GROUP):
		old.queue_free()
	var c := DawnChoir.new()
	c.life = 8.0
	c.radius = ctx.node.range_px
	c.damage = (12.0 + ctx.stats.white_damage * 0.9) * ctx.scale
	c.ratio = ctx.by_rank([0.03, 0.04, 0.05])
	c.mastered = _open(ctx, "cast", 0.40, Vector2(0.90, 1.16))
	ctx.deploy(c, ctx.player.global_position)
	ctx.sfx("sk_choir", 0.0, -6.0)
	return true
