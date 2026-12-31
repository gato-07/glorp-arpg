class_name WarlockSkills
extends RefCounted

const DARK: int = GameEnums.DamageType.DARK_MAGIC
## Dura tanto como para que el daño por segundo siga la espera larga del Estigma.
const AGONY_TIME: float = 10.0


static func handlers() -> Dictionary:
	return {
		"warlock_lance": lance,
		"warlock_entropy": entropy,
		"warlock_agony": agony,
		"warlock_tentacle": tentacle,
		"warlock_debt": debt,
		"warlock_avatar": avatar,
		"warlock_maw": maw,
		"warlock_seam": seam,
		"warlock_tithe": tithe,
	}


static func _open(ctx: SkillContext, pose: String, time: float, squash: Vector2) -> bool:
	ctx.pose = pose
	ctx.pose_time = time
	ctx.pose_squash = squash
	var mastered: bool = GameState.is_mastered(ctx.node.id)
	VfxArcane.play(ctx.player, "charge", ctx.player.global_position, {
		"follow": ctx.player, "glyph": ctx.node.id, "mastered": mastered,
		"colors": VfxArcane.BLOOD if mastered else VfxArcane.VOID,
	})
	return mastered


static func lance(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "thrust", 0.30, Vector2(1.18, 0.86))
	ctx.sfx("sk_lance", 0.08, -7.0)
	var dmg: float = (14.0 + ctx.stats.dark_damage * 1.35 + ctx.phys() * 0.35) * ctx.scale
	var crit: bool = ctx.roll_crit()
	dmg *= ctx.stats.crit_multiplier if crit else 1.0
	var proj: Projectile = ctx.player.spawn_projectile(ctx.origin + ctx.aim * 9.0, ctx.aim, 240.0, dmg, DARK, "proj_void", 0.85, true, crit, ctx.stats.life_leech + 0.01)
	var grow: Callable = func(_struck: Node2D) -> void: SoundManager.play_sfx("sk_lance_hit", 0.10, -9.0)
	if mastered and proj != null:
		# Maestría: cada enemigo atravesado afila la lanza para el siguiente.
		grow = func(_struck: Node2D) -> void:
			SoundManager.play_sfx("sk_lance_hit", 0.10, -9.0)
			proj.set("_damage", minf(dmg * 1.60, float(proj.get("_damage")) + dmg * 0.20))
	ArcaneSkin.dress(proj, "lance", mastered, grow)
	VfxArcane.play(ctx.player, "muzzle", ctx.origin + ctx.aim * 10.0, {"dir": ctx.aim, "colors": VfxArcane.BLOOD if mastered else VfxArcane.VOID, "mastered": mastered})
	ctx.shake(1.5)
	return true


static func entropy(ctx: SkillContext) -> bool:
	var mastered: bool = _open(ctx, "slam", 0.40, Vector2(1.16, 0.86))
	ctx.sfx("sk_entropy", 0.04, -5.5)
	var here: Vector2 = ctx.player.global_position
	var dmg: float = (18.0 + ctx.stats.dark_damage * 1.8 + ctx.attr("intelligence") * 0.9) * ctx.scale
	VfxArcane.play(ctx.player, "entropy", here, {"radius": ctx.node.range_px, "mastered": mastered})
	var struck: Array[Node2D] = SkillContext.enemies_in(ctx.player.get_tree(), here, ctx.node.range_px)
	for i: int in range(mini(6, struck.size())):
		var at: Vector2 = struck[i].global_position + Vector2(0.0, -8.0)
		VfxArcane.play(ctx.player, "wisp", at, {"to": ctx.origin - at, "salt": i})
	# Maldice antes de herir: el que caiga con el golpe también contagia.
	CurseBook.spread("entropy", ctx.by_rank(CurseBook.ENTROPY), CurseBook.ENTROPY_TIME, struck.duplicate(), here, CurseBook.ENTROPY_FOES)
	ctx.hit_area(here, ctx.node.range_px, dmg, DARK)
	if mastered:
		ctx.cooldown_cut = minf(3.2, 0.8 * float(struck.size()))
	ctx.shake(3.0)
	return true


static func agony(ctx: SkillContext) -> bool:
	var target: Node2D = ctx.enemy_near_cursor(ctx.node.range_px)
	if target == null:
		return false
	var mastered: bool = _open(ctx, "shoot", 0.32, Vector2(0.92, 1.12))
	ctx.sfx("sk_agony", 0.08, -6.5)
	var total: float = (20.0 + ctx.stats.dark_damage * 2.6) * ctx.scale
	var status: StatusEffects = target.get("status") as StatusEffects
	var here: Vector2 = target.global_position
	VfxArcane.play(ctx.player, "brand", here, {"follow": target, "to": ctx.origin + ctx.aim * 8.0 - here, "mastered": mastered})
	var due: float = 0.0
	if mastered and status.has_dot("agony"):
		# Maestría: sobre un maldito, un tercio de lo que quedaba por sufrir se cobra ya.
		var d: Dictionary = status.dots["agony"] as Dictionary
		due = float(d["dps"]) * float(d["time"]) / 3.0
	status.apply_dot("agony", total / AGONY_TIME, AGONY_TIME, DARK, 1, ctx.rank + 1)
	if due > 0.0:
		VfxArcane.play(ctx.player, "reap", here + Vector2(0.0, -8.0))
		ctx.sfx("sk_agony_reap", 0.06, -7.0)
		ctx.shake(2.0)
		ctx.hit(target, due, DARK, false)
	return true


static func seam(ctx: SkillContext) -> bool:
	var target: Node2D = ctx.enemy_near_cursor(ctx.node.range_px)
	if target == null:
		return false
	var mastered: bool = _open(ctx, "rend", 0.40, Vector2(1.12, 0.90))
	var here: Vector2 = target.global_position
	var time: float = CurseBook.SEAM_TIME
	if mastered:
		# Maestría: cuantas más maldiciones encima, más tarda en cerrarse.
		var status: StatusEffects = target.get("status") as StatusEffects
		var others: int = status.curses.size() - int(status.has_curse("seam")) + int(status.has_dot("agony"))
		time += minf(CurseBook.SEAM_EXTRA_MAX, CurseBook.SEAM_EXTRA * float(others))
	for foe: Node2D in CurseBook.spread("seam", ctx.by_rank(CurseBook.SEAM), time, SkillContext.enemies_in(ctx.player.get_tree(), here, CurseBook.SEAM_RADIUS), here, CurseBook.SEAM_FOES):
		VfxArcane.play(ctx.player, "seam_open", foe.global_position, {"follow": foe, "mastered": mastered})
	ctx.shake(1.5)
	ctx.sfx("sk_seam", 0.06, -6.0)
	return true


static func tithe(ctx: SkillContext) -> bool:
	var target: Node2D = ctx.enemy_near_cursor(ctx.node.range_px)
	if target == null or not (target.get("status") as StatusEffects).apply_curse("tithe", ctx.by_rank(CurseBook.TITHE), CurseBook.TITHE_TIME):
		return false
	var mastered: bool = _open(ctx, "cast", 0.34, Vector2(0.92, 1.14))
	VfxArcane.play(ctx.player, "tithe", target.global_position, {"follow": target, "to": ctx.origin - target.global_position, "mastered": mastered})
	ctx.sfx("sk_tithe", 0.05, -6.0)
	return true


static func tentacle(ctx: SkillContext) -> bool:
	var t := UmbralTentacle.new()
	t.life = 8.0
	t.damage = (9.0 + ctx.stats.dark_damage * 0.95) * ctx.scale
	t.mastered = _open(ctx, "attack_up", 0.40, Vector2(0.90, 1.16))
	ctx.deploy(t, ctx.target_point())
	VfxArcane.play(ctx.player, "rift", t.global_position, {"radius": 13.0, "mastered": t.mastered})
	ctx.sfx("sk_tentacle", 0.05, -5.5)
	return true


static func debt(ctx: SkillContext) -> bool:
	var target: Node2D = ctx.enemy_near_cursor(ctx.node.range_px)
	if target == null:
		return false
	var m := DebtMark.new()
	m.life = 6.0
	m.target = target
	m.damage = (12.0 + ctx.stats.dark_damage * 1.2) * ctx.scale
	m.ratio = ctx.by_rank([0.35, 0.45, 0.55]) * ctx.power
	m.jumps = 2 if _open(ctx, "shoot", 0.34, Vector2(0.94, 1.10)) else 0
	ctx.deploy(m, target.global_position, true)
	VfxArcane.play(ctx.player, "debt_sign", target.global_position, {"follow": target, "to": Vector2(0.0, DebtMark.scroll_y(target))})
	ctx.sfx("sk_debt", 0.06, -7.0)
	return true


static func avatar(ctx: SkillContext) -> bool:
	for old: Node in ctx.player.get_tree().get_nodes_in_group("void_avatars"):
		old.queue_free()
	var a := VoidAvatar.new()
	a.life = 8.0
	a.radius = ctx.node.range_px
	a.damage = (3.0 + ctx.stats.dark_damage * 0.35) * ctx.scale
	a.bonus = ctx.by_rank([0.16, 0.24, 0.32]) * ctx.power
	a.mastered = _open(ctx, "cast", 0.60, Vector2(0.84, 1.24))
	a.rip_damage = (12.0 + ctx.stats.dark_damage * 1.1) * ctx.scale
	ctx.deploy(a, ctx.player.global_position + Vector2(0.0, -1.0))
	VfxArcane.play(ctx.player, "avatar_in", ctx.player.global_position, {"radius": 46.0, "follow": ctx.player, "mastered": a.mastered})
	ctx.shake(3.5)
	ctx.sfx("sk_avatar", 0.03, -4.0)
	return true


static func maw(ctx: SkillContext) -> bool:
	var at: Vector2 = ctx.target_point()
	var m := AbyssMaw.new()
	m.damage = (20.0 + ctx.stats.dark_damage * 1.6 + ctx.attr("intelligence") * 0.6) * ctx.scale
	m.hunger = ctx.by_rank([0.60, 0.80, 1.00])
	m.mastered = _open(ctx, "rend", 0.95, Vector2(1.16, 0.88))
	ctx.deploy(m, at)
	# La vista se hunde hacia la boca y da un tirón con el primer mordisco
	ctx.camera([
		{"zoom": 1.25, "at": at, "lead": 0.65, "time": 0.55},
		{"zoom": 1.25, "at": at, "lead": 0.65, "time": 0.15, "hold": 0.25, "shake": 6.0, "slow": [110, 0.30]},
	])
	ctx.sfx("sk_maw", 0.04, -4.0)
	return true
