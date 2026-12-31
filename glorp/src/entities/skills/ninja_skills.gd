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
		"ninja_swap": swap,
		"ninja_thousand": thousand,
		"ninja_onecut": onecut,
		"ninja_step": step,
	}


static func pose(ctx: SkillContext, anim: String, time: float, squash: Vector2, swing: bool = false) -> void:
	if not ctx.echo:
		ctx.player.play_skill_pose.call_deferred(anim, time, squash, swing, ctx.aim)


## Silueta del jugador que se queda atrás y se deshace.
static func shade(player: Player, at: Vector2, ramp: String, opts: Dictionary = {}) -> void:
	var o: Dictionary = {"tex": player.current_texture(), "flip": player.is_facing_left(), "ramp": ramp, "life": 0.42}
	o.merge(opts, true)
	VfxForge.play("sil", at, o)


static func clones(ctx: SkillContext) -> bool:
	ctx.sfx("sk_clones", 0.06, -5.5)
	if ctx.world == null:
		return false
	pose(ctx, "cast", 0.36, Vector2(0.84, 1.18))
	var count: int = 1 if ctx.rank <= 1 else 2
	if GameState.get_tag_rank("shadow_ambush") > 0:
		count += 1
	var guardian: bool = GameState.is_mastered("ninja_clones")
	var dmg: float = (10.0 + ctx.stats.dark_damage * 0.75 + ctx.phys() * 0.45) * (1.0 + 0.18 * float(ctx.rank - 1)) * ctx.power * ctx.node.damage_multiplier
	VfxForge.play("sigil", ctx.player.global_position, {"ramp": "jade" if guardian else "violet", "radius": 30.0, "life": 0.5, "ground": true})
	for i: int in range(count):
		var ang: float = TAU / float(count) * float(i) + randf_range(-0.25, 0.25)
		var clone: ShadowCloneEntity = ctx.world.call("spawn_shadow_clone", ctx.player.global_position + Vector2.from_angle(ang) * 24.0, dmg, ctx.by_rank([10.0, 11.0, 12.0])) as ShadowCloneEntity
		if clone != null:
			clone.split_from(ctx.player.global_position, guardian)
			VfxForge.play("smoke", clone.global_position + Vector2(0.0, -7.0), {"ramp": "violet", "radius": 13.0, "amount": 7, "life": 0.45})
	ctx.shake(1.4)
	return true


static func shuriken(ctx: SkillContext) -> bool:
	ctx.sfx("sk_shuriken", 0.08, -6.5)
	pose(ctx, "attack", 0.28, Vector2(1.18, 0.86), true)
	var mastered: bool = GameState.is_mastered("ninja_shuriken")
	var dmg: float = (8.0 + ctx.phys() * 0.65 + ctx.attr("dexterity") * 1.4) * ctx.scale
	var thrown: Array = []
	for i: int in range(5):
		var dir: Vector2 = ctx.aim.rotated(deg_to_rad(11.0) * float(i - 2))
		thrown.append(_throw(ctx.player, ctx.origin + dir * 9.0, dir, dmg, mastered))
	VfxForge.play("trail", ctx.origin, {"ramp": "jade", "gold": mastered, "refs": thrown, "life": 3.5})
	VfxForge.play("slash", ctx.origin + ctx.aim * 2.0, {"aim": ctx.aim, "ramp": "steel", "radius": 17.0, "life": 0.2, "gold": mastered})
	ctx.shake(1.2)
	return true


static func _throw(player: Player, from: Vector2, dir: Vector2, dmg: float, returns: bool) -> Projectile:
	var stats: ComputedStats = GameState.computed_stats
	var crit: bool = randf() < stats.crit_chance
	var hit: float = dmg * (stats.crit_multiplier if crit else 1.0)
	var proj: Projectile = player.spawn_projectile(from, dir, 265.0, hit, PHYS, "proj_shuriken", 0.85, true, crit, stats.life_leech)
	if proj != null and returns:
		proj.configure_boomerang(player, 0.55)
		# A la vuelta corta la mitad. El tween muere con el proyectil.
		proj.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_callback(proj.set.bind("_damage", hit * 0.5)).set_delay(0.55)
	return proj


## Reflejo de Humo con maestría: respuesta automática al esquivar.
static func counter_volley(player: Player) -> void:
	shade(player, player.global_position, "jade")
	var target: Node2D = SkillContext.nearest_enemy(player.get_tree(), player.global_position, 170.0)
	if target == null:
		return
	var from: Vector2 = player.global_position + Vector2(0.0, -6.0)
	var aim: Vector2 = (target.global_position + Vector2(0.0, -6.0) - from).normalized()
	var stats: ComputedStats = GameState.computed_stats
	var dmg: float = (8.0 + stats.physical_damage * player.get_phys_damage_mult() * 0.65 + float(stats.attributes.dexterity) * 1.4) * 0.6
	var thrown: Array = []
	for i: int in range(3):
		var proj: Projectile = _throw(player, from, aim.rotated(0.16 * float(i - 1)), dmg, false)
		if proj != null:
			proj.hit_source = PlayerPassives.SRC_INDIRECT
			thrown.append(proj)
	VfxForge.play("trail", from, {"ramp": "jade", "refs": thrown, "life": 1.5})
	SoundManager.play_sfx("sk_counter_volley", 0.10, -8.0)


## Emboscada Letal: tajo doble al usar el Impulso y, con maestría, otro donde termina.
static func ambush_cut(player: Player, radius: float, dmg: float) -> void:
	shadow_ring(player, player.global_position, radius, dmg, false)
	if GameState.is_mastered("ninja_ambush"):
		var echo := ShadowEcho.new()
		echo.life = 0.17
		echo.radius = radius
		echo.damage = dmg * 0.60
		echo.position = player.global_position
		player.get_parent().add_child(echo)


static func shadow_ring(player: Player, at: Vector2, radius: float, dmg: float, second: bool) -> void:
	var mid: Vector2 = at + Vector2(0.0, -6.0)
	var turn: float = randf() * TAU
	for k: int in range(2):
		VfxForge.play("slash", mid, {"aim": Vector2.from_angle(turn + PI * float(k)), "radius": radius * 0.72, "ramp": "violet" if k == 0 else "jade", "life": 0.24, "gold": second})
	VfxForge.play("smoke", mid, {"ramp": "smoke", "radius": radius * 0.45, "amount": 6, "life": 0.36})
	SoundManager.play_sfx("sk_ambush_echo" if second else "sk_ambush", 0.08, -7.5)
	var stats: ComputedStats = GameState.computed_stats
	Scenery.area(at, radius)
	for enemy: Node2D in SkillContext.enemies_in(player.get_tree(), at, radius):
		var crit: bool = randf() < stats.crit_chance
		var dealt: float = float(enemy.call("take_damage", dmg * (stats.crit_multiplier if crit else 1.0), GameEnums.DamageType.DARK_MAGIC, crit))
		player.apply_leech(dealt * stats.life_leech)


static func smoke(ctx: SkillContext) -> bool:
	pose(ctx, "slam", 0.30, Vector2(1.22, 0.78))
	shade(ctx.player, ctx.player.global_position, "smoke", {"life": 0.5})
	ctx.player.enter_stealth(ctx.by_rank([1.5, 2.0, 2.5]))
	ctx.player.passives.prime_ambush(4.0, ctx.by_rank([0.40, 0.60, 0.80]) + (ctx.power - 1.0))
	for enemy: Node2D in SkillContext.enemies_in(ctx.player.get_tree(), ctx.player.global_position, ctx.node.range_px):
		(enemy.get("status") as StatusEffects).apply_slow(0.40, 2.5)
	var cloud := SmokeCloud.new()
	cloud.lasting = GameState.is_mastered("ninja_smoke")
	cloud.life = 4.0 if cloud.lasting else 1.4
	cloud.radius = ctx.node.range_px
	ctx.deploy(cloud, ctx.player.global_position, true)
	VfxForge.play("shock", ctx.player.global_position, {"ramp": "smoke", "radius": cloud.radius, "life": 0.3, "ground": true})
	ctx.sfx("sk_smoke", 0.05, -5.5)
	return true


static func rush(ctx: SkillContext) -> bool:
	var from: Vector2 = ctx.player.global_position
	var to: Vector2 = ctx.player.last_walkable_towards(from + ctx.aim * ctx.node.range_px, true)
	var dmg: float = (12.0 + ctx.phys() * 1.25 + ctx.attr("dexterity") * 1.8) * ctx.scale
	var mastered: bool = GameState.is_mastered("ninja_rush")
	Scenery.line(from, to, 18.0)
	for enemy: Node2D in rush_targets(ctx.player.get_tree(), from, to):
		VfxForge.play("cross", enemy.global_position + Vector2(0.0, -7.0), {"ramp": "jade", "radius": 12.0, "aim": ctx.aim, "life": 0.32, "delay": 0.05})
		ctx.leech(ctx.hit(enemy, dmg, PHYS) * ctx.stats.life_leech)
		if not SkillContext.is_alive(enemy):
			ctx.refresh_cooldown = true
	var up := Vector2(0.0, -7.0)
	VfxForge.play("cut", from + up, {"to": to + up, "ramp": "jade", "life": 0.30, "gold": mastered})
	VfxForge.play("dust", from, {"ramp": "dust", "radius": 15.0, "amount": 7, "life": 0.34, "ground": true})
	for i: int in range(3):
		shade(ctx.player, from.lerp(to, float(i) / 3.0), "jade" if i % 2 == 0 else "violet", {"delay": 0.03 * float(i), "aim": ctx.aim, "radius": 5.0, "life": 0.34})
	if mastered:
		var echo := ShadowEcho.new()
		echo.life = 0.40
		echo.line_to = to
		echo.damage = dmg * 0.50
		ctx.deploy(echo, from)
	pose(ctx, "attack", 0.30, Vector2(1.24, 0.80), true)
	ctx.player.force_move(to, 0.14, 0.0, Callable())
	ctx.sfx("sk_rush", 0.06, -5.5)
	ctx.shake(2.0)
	return true


static func rush_targets(tree: SceneTree, from: Vector2, to: Vector2) -> Array[Node2D]:
	return SkillContext.enemies_in(tree, (from + to) * 0.5, from.distance_to(to) * 0.5 + 24.0).filter(func(e: Node2D) -> bool:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(e.global_position, from, to)
		return closest.distance_to(e.global_position) <= 18.0 + (12.0 if e.is_in_group("boss") else 0.0))


static func swap(ctx: SkillContext) -> bool:
	var from: Vector2 = ctx.player.global_position
	var target: Node2D = ctx.enemy_near_cursor(ctx.node.range_px)
	if target == null or ctx.player.last_walkable_between(from, target.global_position).distance_to(target.global_position) > 10.0:
		return false
	var there: Vector2 = target.global_position
	pose(ctx, "attack_up", 0.30, Vector2(0.80, 1.22))
	shade(ctx.player, from, "violet")
	(target.get("status") as StatusEffects).apply_freeze(ctx.by_rank([0.6, 0.8, 1.0]))
	var bomb := SwapBomb.new()
	bomb.life = 0.45
	bomb.damage = (12.0 + ctx.phys() * 0.95 + ctx.attr("dexterity") * 1.5) * ctx.scale
	if target.is_in_group("boss"):
		# Un jefe no se mueve: la bomba queda a sus pies y tú a su espalda.
		ctx.player.teleport(ctx.player.last_walkable_between(there, there + (there - from).normalized() * 30.0))
		ctx.deploy(bomb, there)
	else:
		ctx.player.teleport(there)
		target.call("net_place", from)
		ctx.deploy(bomb, from)
	for p: Vector2 in [from, there]:
		VfxForge.play("sigil", p, {"ramp": "violet" if p == from else "jade", "radius": 20.0, "life": 0.4, "ground": true})
		VfxForge.play("smoke", p + Vector2(0.0, -7.0), {"ramp": "smoke", "radius": 13.0, "amount": 6, "life": 0.4})
	VfxForge.play("cut", from + Vector2(0.0, -7.0), {"to": there + Vector2(0.0, -7.0), "ramp": "violet", "life": 0.2})
	if GameState.is_mastered("ninja_swap"):
		var mark := SwapMark.new()
		ctx.deploy(mark, from)
	ctx.sfx("sk_swap", 0.06, -6.0)
	return true


static func thousand(ctx: SkillContext) -> bool:
	if SkillContext.enemies_in(ctx.player.get_tree(), ctx.player.global_position, ctx.node.range_px).is_empty():
		return false
	pose(ctx, "cast", 0.3, Vector2(0.80, 1.22))
	var t := ThousandShadows.new()
	t.cuts = int(ctx.by_rank([6, 8, 10]))
	t.radius = ctx.node.range_px
	t.damage = (8.0 + ctx.phys() * 0.6 + ctx.attr("dexterity") * 0.9) * ctx.scale
	t.hungry = GameState.is_mastered("ninja_thousand")
	ctx.deploy(t, ctx.player.global_position)
	VfxForge.play("charge", ctx.player.global_position, {"ramp": "violet", "radius": 26.0, "amount": 12, "life": 0.2})
	VfxForge.play("smoke", ctx.origin, {"ramp": "violet", "radius": 18.0, "amount": 9, "life": 0.45})
	ctx.sfx("sk_thousand", 0.03, -5.0)
	return true


static func onecut(ctx: SkillContext) -> bool:
	pose(ctx, "iai", 1.2, Vector2(1.18, 0.84))
	var c := SingleCut.new()
	c.damage = (40.0 + ctx.phys() * 3.4 + ctx.attr("dexterity") * 5.0) * ctx.scale
	c.mastered = GameState.is_mastered("ninja_onecut")
	ctx.deploy(c, ctx.player.global_position, true)
	VfxForge.play("charge", ctx.player.global_position, {"follow": ctx.player, "aim": -ctx.aim, "radius": 26.0, "amount": 12, "life": 0.40, "ramp": "jade"})
	# Se cierra en silencio sobre el ninja y salta atrás con el tajo
	ctx.camera([
		{"zoom": 1.5, "at": ctx.origin + ctx.aim * 60.0, "lead": 0.35, "time": 0.40},
		# Silencio hasta que se abren las heridas
		{"zoom": 1.5, "at": ctx.origin + ctx.aim * 90.0, "lead": 0.5, "time": 0.10, "hold": SingleCut.HOLD - 0.08, "shake": 2.0},
		{"zoom": 1.0, "at": ctx.origin + ctx.aim * 90.0, "lead": 0.6, "time": 0.10, "hold": 0.15, "shake": 6.0, "slow": [150, 0.12]},
	])
	ctx.sfx("sk_onecut", 0.02, -6.0)
	return true


static func step(ctx: SkillContext) -> bool:
	for old: Node in ctx.player.get_tree().get_nodes_in_group(EndlessStep.GROUP):
		old.queue_free()
	pose(ctx, "attack_up", 0.30, Vector2(0.84, 1.20))
	var s := EndlessStep.new()
	s.life = EndlessStep.TIME
	s.charges = int(ctx.by_rank([4, 5, 6]))
	s.damage = (8.0 + ctx.phys() * 0.6 + ctx.attr("dexterity") * 1.0) * ctx.scale
	s.mastered = GameState.is_mastered("ninja_step")
	ctx.deploy(s, ctx.player.global_position)
	ctx.player.reset_dash()
	VfxForge.play("sigil", ctx.player.global_position, {"ramp": "jade", "radius": 30.0, "life": 0.4, "ground": true})
	ctx.sfx("sk_step", 0.05, -6.0)
	return true
