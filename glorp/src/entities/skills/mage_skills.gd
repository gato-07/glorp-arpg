class_name MageSkills
extends RefCounted

const ARCANE: Color = Color("#74C7FF")
const WHITE: int = GameEnums.DamageType.WHITE_MAGIC
const SPLIT_RANGE: float = 110.0


static func handlers() -> Dictionary:
	return {
		"mage_bolt": bolt,
		"mage_nova": nova,
		"mage_meteor": meteor,
		"mage_blizzard": blizzard,
		"mage_blink": blink,
		"mage_singularity": singularity,
		"mage_prism": prism,
		"mage_twin": twin,
	}


static func _open(ctx: SkillContext, pose: String, time: float, squash: Vector2, colors: Array = VfxArcane.ASTRAL) -> bool:
	ctx.pose = pose
	ctx.pose_time = time
	ctx.pose_squash = squash
	var mastered: bool = GameState.is_mastered(ctx.node.id)
	VfxArcane.play(ctx.player, "charge", ctx.player.global_position, {
		"follow": ctx.player, "glyph": ctx.node.id, "mastered": mastered,
		"colors": [colors[0], VfxArcane.GOLD, colors[2]] if mastered else colors,
	})
	return mastered


static func bolt(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "thrust", 0.26, Vector2(1.14, 0.90))
	ctx.sfx("sk_bolt", 0.08, -7.0)
	var dmg: float = (ctx.attr("intelligence") * 2.4 + ctx.stats.white_damage * 0.5 + 10.0) * ctx.scale
	var crit: bool = ctx.roll_crit()
	var proj: Projectile = ctx.player.spawn_projectile(ctx.origin + ctx.aim * 9.0, ctx.aim, 265.0, dmg * (ctx.stats.crit_multiplier if crit else 1.0), WHITE, "proj_arcane", 0.80, false, crit, ctx.stats.life_leech)
	var split: Callable = Callable()
	if mastered:
		var player: Player = ctx.player
		var aim: Vector2 = ctx.aim
		split = func(struck: Node2D) -> void: _split.call_deferred(player, struck.get_instance_id(), struck.global_position + Vector2(0.0, -6.0), aim, dmg * 0.40)
	ArcaneSkin.dress(proj, "bolt", mastered, split)
	VfxArcane.play(ctx.player, "muzzle", ctx.origin + ctx.aim * 10.0, {"dir": ctx.aim, "colors": VfxArcane.ASTRAL, "mastered": mastered})
	ctx.shake(1.1)
	return true


## Maestría de Descarga: dos esquirlas buscan a los enemigos más cercanos al alcanzado.
static func _split(player: Player, struck_id: int, at: Vector2, aim: Vector2, dmg: float) -> void:
	if not is_instance_valid(player) or not player.is_inside_tree():
		return
	var others: Array[Node2D] = SkillContext.enemies_in(player.get_tree(), at, SPLIT_RANGE)
	others = others.filter(func(e: Node2D) -> bool: return e.get_instance_id() != struck_id)
	others.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	SoundManager.play_sfx("sk_bolt_split", 0.08, -8.0)
	for i: int in range(2):
		var dir: Vector2 = aim.rotated(0.6 if i == 0 else -0.6)
		if i < others.size():
			dir = (others[i].global_position + Vector2(0.0, -6.0) - at).normalized()
		var proj: Projectile = player.spawn_projectile(at + dir * 6.0, dir, 230.0, dmg, WHITE, "proj_arcane", 0.55, false, false, 0.0)
		if proj == null:
			continue
		proj.hit_source = PlayerPassives.SRC_INDIRECT
		(proj.get("_hit_ids") as Dictionary)[struck_id] = true
		ArcaneSkin.dress(proj, "shard", true)


static func nova(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "cast", 0.38, Vector2(0.86, 1.20))
	ctx.sfx("sk_nova", 0.04, -5.5)
	var radius: float = ctx.node.range_px
	var here: Vector2 = ctx.player.global_position
	var dmg: float = (18.0 + ctx.attr("intelligence") * 2.2 + ctx.stats.white_damage) * ctx.scale
	VfxArcane.play(ctx.player, "nova", here, {"radius": radius, "mastered": mastered})
	ctx.shake(2.5)
	ctx.hit_area(here, radius, dmg, WHITE, 185.0)
	if mastered:
		# La onda se contrae: vuelve a golpear y atrae a los que empujó.
		var back := DelayedStrike.new()
		back.kind = "nova_back"
		back.delay = 0.90
		back.radius = radius + 14.0
		back.damage = dmg * 0.5
		back.damage_type = WHITE
		back.pull = true
		back.impact_sfx = "sk_nova_back"
		ctx.deploy(back, here)
	return true


static func meteor(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "cast", 0.60, Vector2(0.88, 1.18), VfxArcane.EMBER)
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
	strike.knockback = 40.0
	strike.impact_sfx = "sk_meteor_land"
	strike.mastered = mastered
	strike.crater_time = 4.0 if mastered else 0.0
	ctx.deploy(strike, ctx.target_point())
	ctx.sfx("sk_meteor", 0.03, -7.0)
	return true


static func blizzard(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "attack_up", 0.46, Vector2(0.92, 1.12), VfxArcane.FROST)
	var zone := GroundZone.new()
	zone.kind = "blizzard"
	zone.life = 5.0
	zone.radius = 60.0
	zone.damage = (5.0 + ctx.attr("intelligence") * 0.55 + ctx.stats.white_damage * 0.15) * ctx.scale
	zone.damage_type = WHITE
	zone.color = Color("#A6E9FF")
	zone.slow = ctx.by_rank([0.35, 0.45, 0.55])
	zone.mastered = mastered
	zone.freeze_after = 2.5 if mastered else 0.0
	ctx.deploy(zone, ctx.target_point())
	ctx.sfx("sk_blizzard", 0.05, -5.5)
	return true


static func blink(ctx: SkillContext) -> bool:
	var from: Vector2 = ctx.player.global_position
	var offset: Vector2 = (ctx.cursor - from).limit_length(ctx.node.range_px)
	var echo := MirrorEcho.new()
	echo.damage = (14.0 + ctx.attr("intelligence") * 2.0 + ctx.stats.white_damage * 0.6) * ctx.scale
	echo.freeze_time = ctx.by_rank([0.5, 0.7, 0.9])
	echo.texture = ctx.player.current_texture()
	echo.flip = ctx.aim.x < 0.0
	echo.mastered = GameState.is_mastered("mage_blink")
	ctx.deploy(echo, from)
	if echo.mastered:
		ctx.player.passives.arcane.offer_recast("mage_blink", echo)
	var to: Vector2 = ctx.player.last_walkable_towards(from + offset, true)
	jump(ctx.player, to, echo.flip, echo.mastered)
	_open(ctx, "attack_up", 0.30, Vector2(0.70, 1.35))
	ctx.sfx("sk_blink", 0.06, -8.0)
	return true


## Salto de cristal: el cuerpo se parte en tiras y vuelve a montarse en el destino.
static func jump(player: Player, to: Vector2, flip: bool, mastered: bool) -> void:
	var from: Vector2 = player.global_position
	VfxArcane.play(player, "blink_out", from, {"to": to - from, "texture": player.current_texture(), "flip": flip, "mastered": mastered})
	player.teleport(to)
	VfxArcane.play(player, "blink_in", to, {"follow": player, "mastered": mastered})


static func singularity(ctx: SkillContext) -> bool:
	var s := Singularity.new()
	s.mastered = _open(ctx, "cast", 0.50, Vector2(0.88, 1.18), [VfxArcane.ASTRAL[0], VfxArcane.VOID[1], VfxArcane.ASTRAL[2]])
	s.tick_damage = (4.0 + ctx.attr("intelligence") * 0.4 + ctx.stats.white_damage * 0.12) * ctx.scale
	s.damage = (24.0 + ctx.attr("intelligence") * 2.8 + ctx.stats.white_damage * 0.7) * ctx.scale
	ctx.deploy(s, ctx.target_point())
	ctx.sfx("sk_singularity", 0.03, -5.5)
	return true


static func prism(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "channel", 0.95, Vector2(1.14, 0.90))
	var ray := PrismRay.new()
	ray.life = 2.4
	ray.reach = ctx.node.range_px
	ray.damage = (6.0 + ctx.attr("intelligence") * 0.75 + ctx.stats.white_damage * 0.22) * ctx.scale
	ray.mastered = mastered
	ray._angle = ctx.aim.angle()
	ctx.deploy(ray, ctx.player.global_position, true)
	# Se adelanta hacia donde apunta: se ve más de lo que hay al final del rayo
	ctx.camera([
		{"zoom": 1.25, "lead": 0.0, "time": 0.18},
		{"zoom": 1.0, "at": ctx.player.global_position + ctx.aim * 150.0, "lead": 0.45, "time": 0.30, "hold": 1.3, "shake": 5.0},
	])
	LightField.flash(ctx.player, ctx.origin, 120.0, VfxArcane.ASTRAL[1], 0.3)
	ctx.sfx("sk_prism", 0.02, -4.0)
	return true


static func twin(ctx: SkillContext) -> bool:
	for old: Node in ctx.player.get_tree().get_nodes_in_group(SpellTwin.GROUP):
		old.queue_free()
	var t := SpellTwin.new()
	t.life = 10.0
	t.charges = int(ctx.by_rank([2, 3, 3]))
	t.share = ctx.by_rank([0.45, 0.45, 0.60])
	t.mastered = _open(ctx, "cast", 0.38, Vector2(0.80, 1.24))
	ctx.deploy(t, ctx.player.global_position)
	VfxArcane.play(ctx.player, "blink_in", ctx.player.global_position, {"mastered": t.mastered})
	ctx.sfx("sk_twin", 0.04, -8.0)
	return true
