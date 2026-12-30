class_name EngineerSkills
extends RefCounted

const TESLA: Color = Color("#42F5E6")
const TECH: int = GameEnums.DamageType.BIZARRE_TECH
const MINE_COUNT: int = 3
const SCRAP_RADIUS: float = 44.0


static func handlers() -> Dictionary:
	return {
		"eng_tesla": tesla,
		"eng_turret": turret,
		"eng_mines": mines,
		"eng_drone": drone,
		"eng_hook": hook,
		"eng_fence": fence,
		"eng_express": express,
		"eng_battery": battery,
	}


## La pose propia se pide en diferido para que sustituya a la genérica del jugador.
static func pose(ctx: SkillContext, anim: String, time: float, squash: Vector2, swing: bool = false) -> void:
	if not ctx.echo:
		ctx.player.play_skill_pose.call_deferred(anim, time, squash, swing, ctx.aim)


# --- Descarga Tesla ---------------------------------------------------------------

static func tesla(ctx: SkillContext) -> bool:
	var mastered: bool = GameState.is_mastered("eng_tesla")
	ctx.sfx("tesla_zap", 0.08, -6.5)
	pose(ctx, "thrust", 0.30, Vector2(0.86, 1.14))
	VfxForge.play("charge", ctx.player.global_position, {"follow": ctx.player, "aim": ctx.aim, "radius": 15.0, "life": 0.17, "ramp": "tesla"})
	var best: Node2D = ctx.enemy_near_cursor(ctx.node.range_px + 45.0)
	if best == null:
		arc_fx([ctx.origin + ctx.aim * 6.0, ctx.origin + ctx.aim * 64.0])
		return true
	var dmg: float = (12.0 + ctx.stats.tech_damage * 1.45) * ctx.scale
	var at: Vector2 = best.global_position
	ctx.leech(ctx.hit(best, dmg, TECH) * ctx.stats.life_leech)
	var struck: Array[Node2D] = ctx.player.trigger_chain_lightning(best, dmg * 0.85, 2 + ctx.rank + GameState.get_tag_rank("chain_mastery"))
	VfxForge.play("spark", at + Vector2(0.0, -7.0), {"ramp": "tesla", "radius": 13.0, "amount": 8})
	if mastered:
		var charge := TeslaCharge.new()
		charge.target = best if struck.is_empty() else struck.back()
		charge.damage = dmg * 0.60
		ctx.deploy(charge, charge.target.global_position, true)
	ctx.shake(2.0)
	return true


## Dibuja un arco entre puntos del mundo.
static func arc_fx(points: Array[Vector2], gold: bool = false) -> void:
	if points.size() >= 2:
		VfxForge.play("bolt", points[0], {"points": points, "ramp": "tesla", "life": 0.24, "gold": gold})


## Blindaje Reactivo. Con maestría salta a dos enemigos más y aturde.
static func plating_arc(player: Player, target: Node2D, dmg: float) -> void:
	var mastered: bool = GameState.is_mastered("eng_plating")
	var points: Array[Vector2] = [player.global_position + Vector2(0.0, -8.0)]
	var hit: Array[Node2D] = []
	while target != null and hit.size() < (3 if mastered else 1):
		hit.append(target)
		points.append(target.global_position + Vector2(0.0, -8.0))
		var from: Vector2 = target.global_position
		if mastered:
			(target.get("status") as StatusEffects).apply_freeze(0.5)
		target.call("take_damage", dmg, TECH, false, PlayerPassives.SRC_INDIRECT)
		target = null
		for e: Node2D in SkillContext.enemies_in(player.get_tree(), from, 80.0):
			if not hit.has(e) and (target == null or e.global_position.distance_squared_to(from) < target.global_position.distance_squared_to(from)):
				target = e
	arc_fx(points, mastered)
	VfxForge.play("plates", player.global_position, {"follow": player, "amount": 4, "gold": mastered, "life": 0.3})


# --- Aparatos ---------------------------------------------------------------------

static func turret(ctx: SkillContext) -> bool:
	ctx.sfx("turret_deploy", 0.05, -6.5)
	if ctx.world == null:
		return false
	pose(ctx, "slam", 0.34, Vector2(1.16, 0.84))
	var dist: float = clampf(ctx.cursor.distance_to(ctx.player.global_position), 20.0, 56.0)
	var dmg: float = (6.0 + ctx.stats.tech_damage * 0.95) * ctx.scale
	var t: TurretEntity = ctx.world.call("spawn_turret", ctx.player.global_position + ctx.aim * dist, dmg, 9.0 + PlayerPassives.overclock_extra_time(), GameState.get_tag_rank("chain_mastery")) as TurretEntity
	if t != null:
		t.arrive_from(ctx.origin, GameState.is_mastered("eng_turret"))
	return true


static func mines(ctx: SkillContext) -> bool:
	var center: Vector2 = ctx.target_point()
	pose(ctx, "attack_up", 0.30, Vector2(1.10, 0.90))
	for i: int in range(MINE_COUNT):
		var mine := PercussiveMine.new()
		mine.life = 12.0
		mine.damage = (16.0 + ctx.stats.tech_damage * 1.5) * ctx.scale
		mine.blast_radius = ctx.by_rank([38.0, 42.0, 46.0])
		mine.hunter = GameState.is_mastered("eng_mines")
		mine.thrown_from = ctx.origin
		mine.arm_delay = 0.05 * float(i)
		var spot: Vector2 = center + Vector2.from_angle(TAU * float(i) / float(MINE_COUNT) - PI * 0.5) * 22.0
		ctx.deploy(mine, ctx.player.last_walkable_between(center, spot))
	ctx.sfx("mine_beep", 0.05, -6.0)
	return true


static func drone(ctx: SkillContext) -> bool:
	# Solo un dron activo: el nuevo sustituye al anterior.
	for old: Node in ctx.player.get_tree().get_nodes_in_group("hornet_drones"):
		old.queue_free()
	pose(ctx, "cast", 0.36, Vector2(0.90, 1.14))
	var d := HornetDrone.new()
	d.life = 14.0 + PlayerPassives.overclock_extra_time()
	d.damage = (6.0 + ctx.stats.tech_damage * 0.75) * ctx.scale
	d.shield_per_pulse = ctx.by_rank([4.0, 6.0, 8.0]) * ctx.power
	d.interceptor = GameState.is_mastered("eng_drone")
	ctx.deploy(d, ctx.player.global_position + Vector2(-14.0, -4.0))
	VfxForge.play("charge", ctx.player.global_position, {"follow": ctx.player, "aim": Vector2.UP, "radius": 16.0, "life": 0.2, "ramp": "gold"})
	ctx.sfx("turret_deploy", 0.10, -6.0)
	return true


static func hook(ctx: SkillContext) -> bool:
	pose(ctx, "thrust", 0.36, Vector2(1.14, 0.88), true)
	var h := MagnetHook.new()
	h.dir = ctx.aim
	h.reach = ctx.node.range_px
	h.damage = (14.0 + ctx.stats.tech_damage * 1.3) * ctx.scale
	h.stun = ctx.by_rank([0.6, 0.8, 1.0])
	h.max_catch = 3 if GameState.is_mastered("eng_hook") else 1
	ctx.deploy(h, ctx.player.global_position, true)
	VfxForge.play("fan", ctx.origin + ctx.aim * 8.0, {"aim": ctx.aim, "ramp": "gold" if h.max_catch > 1 else "forge", "radius": 18.0, "life": 0.17})
	ctx.sfx("shotgun", 0.12, -9.0)
	return true


static func fence(ctx: SkillContext) -> bool:
	# Solo una valla activa: la nueva sustituye a la anterior.
	for old: Node in ctx.player.get_tree().get_nodes_in_group("tesla_fences"):
		old.queue_free()
	pose(ctx, "slam", 0.36, Vector2(1.18, 0.84))
	var center: Vector2 = ctx.target_point()
	var across: Vector2 = ctx.aim.orthogonal() * 54.0
	var a: Vector2 = ctx.player.last_walkable_between(center, center - across)
	var b: Vector2 = ctx.player.last_walkable_between(center, center + across)
	var f := TeslaFence.new()
	f.life = 8.0
	f.half = (b - a) * 0.5
	f.damage = (8.0 + ctx.stats.tech_damage * 0.8) * ctx.scale
	f.mirror = GameState.is_mastered("eng_fence")
	ctx.deploy(f, (a + b) * 0.5)
	for p: Vector2 in [a, b]:
		VfxForge.play("dust", p, {"ramp": "dust", "radius": 14.0, "amount": 6, "ground": true, "delay": 0.1})
	ctx.sfx("turret_deploy", 0.05, -5.5)
	ctx.sfx("tesla_zap", 0.05, -9.0)
	ctx.shake(1.8)
	return true


## Protocolo Colmena con maestría: un aparato agotado estalla en chatarra.
static func scrap_blast(at: Vector2, tree: SceneTree) -> void:
	VfxForge.play("gears", at, {"radius": 24.0, "amount": 6, "life": 0.6})
	if not GameState.is_mastered("eng_hive"):
		return
	VfxForge.play("blast", at + Vector2(0.0, -6.0), {"ramp": "forge", "radius": SCRAP_RADIUS * 0.8, "amount": 8, "life": 0.5})
	VfxForge.play("shock", at, {"ramp": "tesla", "radius": SCRAP_RADIUS, "life": 0.3, "ground": true})
	SoundManager.play_sfx("explosion", 0.12, -9.0)
	Scenery.area(at, SCRAP_RADIUS)
	for enemy: Node2D in SkillContext.enemies_in(tree, at, SCRAP_RADIUS):
		enemy.call("take_damage", 14.0 + GameState.computed_stats.tech_damage * 1.3, TECH, false, PlayerPassives.SRC_INDIRECT)


static func express(ctx: SkillContext) -> bool:
	var here: Vector2 = ctx.player.global_position
	var end: Vector2 = ctx.player.last_walkable_between(here, here + ctx.aim * ctx.node.range_px)
	if end.distance_to(here) < 40.0:
		return false
	pose(ctx, "signal", 0.95, Vector2(1.10, 0.92))
	var t := ScrapExpress.new()
	t.dir = ctx.aim
	t.length = end.distance_to(here) - ScrapExpress.LEAD
	t.damage = (24.0 + ctx.stats.tech_damage * 2.2) * ctx.scale
	t.mastered = GameState.is_mastered("eng_express")
	ctx.deploy(t, here + ctx.aim * ScrapExpress.LEAD)
	# Se abre hacia el final de la vía y acompaña al tren
	ctx.camera([
		{"zoom": 1.0, "at": end, "lead": 0.55, "time": 0.30, "shake": 2.0},
		{"zoom": 1.0, "at": end, "lead": 0.75, "time": 0.45, "hold": t.travel() - 0.40},
		{"zoom": 1.25, "at": end, "lead": 0.60, "time": 0.12, "hold": 0.20, "slow": [110, 0.30]},
	])
	ctx.sfx("train_horn", 0.02, -3.0)
	return true


static func battery(ctx: SkillContext) -> bool:
	# Solo una batería: la nueva sustituye a la anterior.
	for old: Node in ctx.player.get_tree().get_nodes_in_group(FieldBattery.GROUP):
		old.queue_free()
	pose(ctx, "slam", 0.34, Vector2(1.16, 0.84))
	var b := FieldBattery.new()
	b.life = ctx.by_rank([10.0, 11.0, 12.0])
	b.boost = ctx.by_rank([0.25, 0.35, 0.45])
	b.haste = ctx.by_rank([0.12, 0.15, 0.18])
	b.damage = (6.0 + ctx.stats.tech_damage * 0.55) * ctx.scale
	b.mastered = GameState.is_mastered("eng_battery")
	var at: Vector2 = ctx.target_point()
	ctx.deploy(b, at)
	VfxForge.play("dust", at, {"ramp": "dust", "radius": 20.0, "amount": 8, "ground": true, "delay": 0.16})
	VfxForge.play("shock", at, {"ramp": "tesla", "radius": FieldBattery.RANGE, "life": 0.4, "ground": true, "delay": 0.16})
	ctx.sfx("turret_deploy", 0.05, -5.0)
	ctx.shake(1.6)
	return true
