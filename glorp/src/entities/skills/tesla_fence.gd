class_name TeslaFence
extends SkillEntity
## Valla Tesla: segmento electrificado que rechaza enemigos y detiene sus proyectiles.
## Con maestría (mirror) los devuelve contra el enemigo más cercano.

const TESLA: Color = Color("#42F5E6")
const REHIT: float = 0.5
const TOUCH: float = 11.0
const PUSH: float = 105.0

var half: Vector2 = Vector2(0.0, 46.0)
var damage: float = 12.0
var mirror: bool = false

## Alimentada por una Batería Glórpica de Campo: más larga, más daño y arcos a los cercanos.
var powered: bool = false

var _base: Vector2 = Vector2.ZERO
var _full: Vector2 = Vector2.ZERO
var _arc_cd: float = 0.0
var _next_hit: Dictionary = {}
var _zap_sfx: float = 0.0
var _flare: float = 0.0
var _flare_at: Vector2 = Vector2.ZERO


func _start() -> void:
	add_to_group("tesla_fences")
	_base = half
	# Lo que puede crecer sin meterse en un muro
	var player: Player = player_node()
	var long: float = half.length() * FieldBattery.FENCE_STRETCH
	for s: float in [-1.0, 1.0]:
		var tip: Vector2 = global_position + half.normalized() * long * s
		if player != null:
			long = maxf(half.length(), minf(long, player.last_walkable_between(global_position, tip).distance_to(global_position)))
	_full = half.normalized() * long


## De poste a poste.
func light_shape() -> Array:
	return [-half, half * 2.0, 1.0 + _flare]


func end_a() -> Vector2:
	return global_position - half


func end_b() -> Vector2:
	return global_position + half


func _ghost_step(delta: float) -> void:
	_flare = maxf(0.0, _flare - delta)


func _step(delta: float) -> void:
	_zap_sfx = maxf(0.0, _zap_sfx - delta)
	_flare = maxf(0.0, _flare - delta)
	powered = FieldBattery.is_fed(get_tree(), global_position)
	half = half.move_toward(_full if powered else _base, delta * 90.0)
	if powered:
		_arc_cd -= delta
		if _arc_cd <= 0.0:
			_arc_cd = FieldBattery.FENCE_ARC_EVERY
			_arcs()
	var normal: Vector2 = half.orthogonal().normalized()
	for enemy: Node2D in enemies_around(global_position, half.length() + TOUCH):
		var boss: bool = enemy.is_in_group("boss")
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, end_a(), end_b())
		if c.distance_to(enemy.global_position) > TOUCH + (SkillContext.BOSS_PAD if boss else 0.0):
			continue
		var id: int = enemy.get_instance_id()
		if float(_next_hit.get(id, 0.0)) <= elapsed:
			_next_hit[id] = elapsed + REHIT
			VfxForge.play("spark", enemy.global_position + Vector2(0.0, -8.0), {"ramp": "tesla", "radius": 11.0, "amount": 7, "life": 0.24})
			_flash(c)
			strike(enemy, damage * (FieldBattery.FENCE_BOOST if powered else 1.0), GameEnums.DamageType.BIZARRE_TECH)
			if _zap_sfx <= 0.0:
				_zap_sfx = 0.2
				SoundManager.play_sfx("sk_fence_zap", 0.12, -9.0)
		var side: float = -1.0 if (enemy.global_position - global_position).dot(normal) < 0.0 else 1.0
		if SkillContext.is_alive(enemy):
			drag(enemy, normal * side * PUSH)
	var wr: Node = world()
	var layer: Node = wr.call("get_effects_layer") as Node if wr != null and wr.has_method("get_effects_layer") else null
	if layer == null:
		return
	for n: Node in layer.get_children():
		var proj: Projectile = n as Projectile
		if proj == null or proj.is_from_player() or proj.is_queued_for_deletion():
			continue
		# Los proyectiles vuelan 6 px por encima de su sombra.
		var ground: Vector2 = proj.global_position + Vector2(0.0, 6.0)
		if Geometry2D.get_closest_point_to_segment(ground, end_a(), end_b()).distance_to(ground) <= 8.0:
			_flash(ground)
			VfxForge.play("spark", proj.global_position, {"ramp": "gold" if mirror else "tesla", "radius": 9.0, "amount": 6, "life": 0.22})
			if mirror:
				_send_back(proj.global_position)
			proj.queue_free()


## Con batería: descargas a los enemigos cercanos que no la tocan.
func _arcs() -> void:
	var left: int = FieldBattery.FENCE_ARCS
	for enemy: Node2D in enemies_around(global_position, half.length() + FieldBattery.FENCE_ARC_RANGE):
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, end_a(), end_b())
		if left <= 0:
			break
		if c.distance_to(enemy.global_position) > FieldBattery.FENCE_ARC_RANGE:
			continue
		left -= 1
		EngineerSkills.arc_fx([c + Vector2(0.0, -20.0), enemy.global_position + Vector2(0.0, -8.0)], mirror)
		strike(enemy, damage * 0.35, GameEnums.DamageType.BIZARRE_TECH)
	if left < FieldBattery.FENCE_ARCS:
		SoundManager.play_sfx("sk_fence_arc", 0.12, -10.0)


func _flash(at: Vector2) -> void:
	_flare = 0.18
	_flare_at = at - global_position


func _send_back(at: Vector2) -> void:
	var player: Player = player_node()
	var target: Node2D = SkillContext.nearest_enemy(get_tree(), at, 220.0)
	if player == null or target == null:
		return
	var proj: Projectile = player.spawn_projectile(at, (target.global_position + Vector2(0.0, -6.0) - at).normalized(), 240.0, damage * 1.5, GameEnums.DamageType.BIZARRE_TECH, "proj_tech", 1.1, false, false, 0.0)
	if proj != null:
		proj.hit_source = PlayerPassives.SRC_INDIRECT
		VfxForge.play("trail", at, {"ramp": "gold", "gold": true, "refs": [proj], "life": 2.0})
	SoundManager.play_sfx("sk_fence_mirror", 0.12, -9.0)


func _finish() -> void:
	EngineerSkills.scrap_blast(end_a(), get_tree())
	EngineerSkills.scrap_blast(end_b(), get_tree())


func _pylon(p: Vector2, frame: int) -> void:
	# Cae clavándose y despliega los anillos
	var fall: float = clampf(elapsed / 0.12, 0.0, 1.0)
	var up: float = clampf((elapsed - 0.10) / 0.18, 0.15, 1.0)
	var drop := Vector2(0.0, -roundf(34.0 * (1.0 - fall)))
	VfxForge.shadow(self, p, 6.0)
	p += drop
	VfxForge.px(self, p + Vector2(-5.0, -4.0), 10.0, 5.0, VfxForge.INK)
	VfxForge.px(self, p + Vector2(-4.0, -3.0), 8.0, 2.0, Color("#8A5F24"))
	VfxForge.px(self, p + Vector2(-4.0, -3.0), 3.0, 1.0, Color("#e8b642"))
	var tall: float = roundf(20.0 * up)
	VfxForge.px(self, p + Vector2(-3.0, -tall - 2.0), 6.0, tall, VfxForge.INK)
	VfxForge.px(self, p + Vector2(-2.0, -tall - 1.0), 4.0, tall - 2.0, Color("#6D7789"))
	VfxForge.px(self, p + Vector2(-2.0, -tall - 1.0), 1.0, tall - 2.0, Color("#a9b4c4"))
	for i: int in range(3):
		var y: float = -roundf((7.0 + 5.0 * float(i)) * up)
		var lit: bool = (frame / 3) % 3 == i
		VfxForge.px(self, p + Vector2(-4.0, y), 8.0, 2.0, Color("#fff0b8") if lit else Color("#E8B642"))
	VfxForge.stamp(self, p + Vector2(0.0, -tall - 4.0), "cap", "gold" if mirror else "tesla")
	if frame % 7 < 2 and up >= 1.0:
		VfxForge.star(self, p + Vector2(0.0, -tall - 4.0), 5.0, VfxForge.RAMPS["tesla"], false)


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var fade: float = 1.0 if life - elapsed > 1.0 or frame % 3 != 0 else 0.30
	var a: Vector2 = -half
	var b: Vector2 = half
	if elapsed > 0.28:
		# Suelo electrizado bajo la malla
		var n: int = int(half.length() * 2.0 / 7.0)
		for i: int in range(n):
			if (i + frame / 2) % 3 == 0:
				VfxForge.px(self, a.lerp(b, float(i) / float(n)) - Vector2(2.0, 0.0), 4.0, 1.0, Color(TESLA, 0.5 * fade))
		for row: int in range(3):
			var h := Vector2(0.0, -6.0 - 7.0 * float(row))
			VfxForge.bolt(self, a + h, b + h, VfxForge.RAMPS["tesla"], (frame / 2) * 7 + row * 5, 3.0 if row == 1 else 2.0, fade)
		if powered:
			VfxForge.bolt(self, a + Vector2(0.0, -27.0), b + Vector2(0.0, -27.0), VfxForge.RAMPS["gold"], frame * 5, 3.0, fade)
		if mirror:
			# Rombos dorados: la malla que devuelve los disparos
			for i: int in range(5):
				var p: Vector2 = a.lerp(b, (float(i) + 0.5) / 5.0) + Vector2(0.0, -13.0)
				VfxForge.stamp(self, p + Vector2(0.0, 1.0 if (frame / 4 + i) % 2 == 0 else -1.0), "plate", "gold", 0.8 * fade)
	if _flare > 0.0:
		VfxForge.star(self, _flare_at + Vector2(0.0, -13.0), 12.0, VfxForge.RAMPS["gold" if mirror else "tesla"])
	_pylon(a if a.y < b.y else b, frame)
	_pylon(b if a.y < b.y else a, frame)
