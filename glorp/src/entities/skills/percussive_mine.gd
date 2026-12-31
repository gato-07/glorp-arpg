class_name PercussiveMine
extends SkillEntity
## Mina Percutora. Con maestría (hunter) salta sobre su presa en vez de esperar a que la pisen.

const ARM_TIME: float = 0.4
const TRIGGER_RADIUS: float = 18.0
const HUNT_RADIUS: float = 46.0
const LEAP_TIME: float = 0.24

var damage: float = 20.0
var blast_radius: float = 38.0
var hunter: bool = false
var thrown_from: Vector2 = Vector2.INF
var arm_delay: float = 0.0

var _leap: float = -1.0
var _leap_from: Vector2 = Vector2.ZERO
var _prey: Node2D = null
var _landed: bool = false


func _start() -> void:
	add_to_group("skill_mines")


func _ghost_step(delta: float) -> void:
	if _leap >= 0.0:
		_leap = minf(LEAP_TIME, _leap + delta)


func _step(delta: float) -> void:
	if not _landed and elapsed >= ARM_TIME * 0.75 + arm_delay:
		_landed = true
		VfxForge.play("dust", global_position, {"ramp": "dust", "radius": 11.0, "amount": 5, "life": 0.3, "ground": true})
	if elapsed < ARM_TIME:
		return
	if _leap >= 0.0:
		_leap += delta
		if SkillContext.is_alive(_prey):
			global_position = _leap_from.lerp(_prey.global_position, minf(1.0, _leap / LEAP_TIME))
		if _leap >= LEAP_TIME:
			_explode()
		return
	if hunter:
		_prey = SkillContext.nearest_enemy(get_tree(), global_position, HUNT_RADIUS)
		if _prey != null:
			_leap = 0.0
			_leap_from = global_position
			SoundManager.play_sfx("sk_mine_trigger", 0.10, -8.0)
			VfxForge.play("spark", global_position, {"ramp": "gold", "radius": 8.0, "amount": 5, "life": 0.2})
	elif not enemies_around(global_position, TRIGGER_RADIUS).is_empty():
		_explode()


func _explode() -> void:
	if FieldBattery.is_fed(get_tree(), global_position):
		blast_radius *= FieldBattery.MINE_BOOST
		damage *= FieldBattery.MINE_BOOST
		VfxForge.play("bolt", global_position, {"points": [global_position + Vector2(0.0, -30.0), global_position], "ramp": "tesla", "life": 0.2})
	Scenery.area(global_position, blast_radius)
	for enemy: Node2D in enemies_around(global_position, blast_radius):
		if enemy.has_method("apply_knockback"):
			enemy.call("apply_knockback", (enemy.global_position - global_position).normalized() * 110.0)
		strike(enemy, damage, GameEnums.DamageType.BIZARRE_TECH)
	VfxForge.play("scorch", global_position, {"ramp": "forge", "radius": blast_radius * 0.6, "life": 1.6, "ground": true})
	VfxForge.play("shock", global_position, {"ramp": "forge", "radius": blast_radius, "life": 0.28, "ground": true, "gold": hunter})
	VfxForge.play("blast", global_position + Vector2(0.0, -5.0), {"ramp": "forge", "radius": blast_radius * 0.75, "amount": 7, "life": 0.45})
	VfxForge.play("gears", global_position, {"radius": blast_radius * 0.8, "amount": 5, "life": 0.6, "gold": hunter})
	shake(2.4)
	SoundManager.play_sfx("sk_mine_blast", 0.10, -5.5)
	queue_free()


func _finish() -> void:
	VfxForge.play("gears", global_position, {"radius": 12.0, "amount": 3, "life": 0.5})


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var fly: float = clampf((elapsed - arm_delay) / (ARM_TIME * 0.75), 0.0, 1.0)
	var at := Vector2.ZERO
	var up: float = 0.0
	if fly < 1.0 and thrown_from.is_finite():
		at = (to_local(thrown_from + Vector2(0.0, 6.0)) * (1.0 - fly)).round()
		up = roundf(sin(fly * PI) * 26.0 + (1.0 - fly) * 6.0)
	elif _leap >= 0.0:
		up = roundf(sin(_leap / LEAP_TIME * PI) * 18.0)
	var armed: bool = elapsed >= ARM_TIME
	VfxForge.shadow(self, at, 5.0 if up > 4.0 else 6.0)
	if armed and _leap < 0.0:
		VfxForge.ring(self, Vector2.ZERO, HUNT_RADIUS if hunter else TRIGGER_RADIUS, 1.0 if hunter else 2.0, Color(VfxForge.RAMPS["gold" if hunter else "tesla"][1] as Color, 0.30), 2, frame / 4, 1.0)
	var body: Vector2 = at + Vector2(0.0, -up)
	if hunter:
		# Patas de resorte: se encogen antes de saltar
		var bend: float = 2.0 if _leap < 0.0 and frame % 16 < 13 else 4.0
		for s: float in [-1.0, 1.0]:
			VfxForge.line(self, body + Vector2(s * 4.0, -2.0), body + Vector2(s * 8.0, -bend - 2.0), 2.0, VfxForge.INK)
			VfxForge.line(self, body + Vector2(s * 8.0, -bend - 2.0), body + Vector2(s * 9.0, 1.0), 1.0, Color("#ffd25a"))
	if fly < 1.0 and frame % 4 < 2:
		draw_set_transform(body + Vector2(0.0, -4.0), PI * 0.5, Vector2.ONE)
		draw_texture(SkillSprites.get_sprite("mine"), Vector2(-6.0, -4.5))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture(SkillSprites.get_sprite("mine"), body + Vector2(-6.0, -9.0))
	var on: bool = armed and (frame % 12 < 5 or _leap >= 0.0)
	VfxForge.px(self, body + Vector2(-1.0, -7.0), 2.0, 2.0, Color("#FF5A4A") if on else Color("#5A1E22"))
	if on:
		VfxForge.px(self, body + Vector2(-2.0, -10.0), 4.0, 1.0, Color(1.0, 0.45, 0.35, 0.6))
