class_name WarTotem
extends SkillEntity
## Tótem de Guerra. Con maestría (stomp_damage > 0) pisotea el suelo cada STOMP_EVERY segundos.

const HEAL_RATIO: float = 0.01
const STOMP_EVERY: float = 2.5
const STOMP_AIR: float = 0.30
const DROP_TIME: float = 0.18

var radius: float = 84.0
var damage_bonus: float = 0.15
var stomp_damage: float = 0.0

var _landed: bool = false
var _stomp_in: float = STOMP_EVERY


func _start() -> void:
	add_to_group("war_totems")


func _ghost_step(delta: float) -> void:
	_stomp_in -= delta


func _step(delta: float) -> void:
	if not _landed and elapsed >= DROP_TIME:
		_landed = true
		_impact(26.0)
		shake(2.4)
	if stomp_damage > 0.0:
		_stomp_in -= delta
		if _stomp_in <= 0.0:
			_stomp_in += STOMP_EVERY
			_stomp()
	var player: Player = player_node()
	if player == null or player.global_position.distance_to(global_position) > radius:
		return
	player.passives.totem_timer = 0.2
	player.passives.totem_bonus = damage_bonus
	player.apply_leech(GameState.computed_stats.max_hp * HEAL_RATIO * delta)


func _impact(r: float) -> void:
	VfxForge.play("crater", global_position, {"ramp": "ember", "radius": r, "amount": 6, "life": 1.2, "ground": true})
	VfxForge.play("dust", global_position, {"ramp": "dust", "radius": r, "amount": 9, "life": 0.4, "ground": true})


func _stomp() -> void:
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		(enemy.get("status") as StatusEffects).apply_slow(0.30, 1.5)
		strike(enemy, stomp_damage, GameEnums.DamageType.PHYSICAL)
	_impact(22.0)
	VfxForge.play("shock", global_position, {"ramp": "ember", "radius": radius, "life": 0.36, "ground": true, "gold": true})
	shake(1.6)
	SoundManager.play_sfx("sk_totem_stomp", 0.08, -9.0)


func _finish() -> void:
	VfxForge.play("rocks", global_position, {"radius": 24.0, "amount": 8, "life": 0.7})
	VfxForge.play("smoke", global_position + Vector2(0.0, -10.0), {"ramp": "dust", "radius": 14.0, "amount": 7, "life": 0.45})


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var ember: Array = VfxForge.RAMPS["ember"]
	# Borde del área: runas a trazos y un latido que sale del tótem
	if _landed:
		VfxForge.ring(self, Vector2.ZERO, radius, 2.0, Color(ember[1] as Color, 0.55), 3, frame / 6, 1.0)
		for i: int in range(6):
			var a: float = TAU * float(i) / 6.0
			var p := Vector2(cos(a), sin(a)) * (radius - 7.0)
			var lit: bool = (frame / 5) % 6 == i
			VfxForge.px(self, p + Vector2(-2.0, -3.0), 1.0, 5.0, Color(ember[2 if lit else 0] as Color, 0.9))
			VfxForge.px(self, p + Vector2(1.0, -3.0), 1.0, 5.0, Color(ember[2 if lit else 0] as Color, 0.9))
			VfxForge.px(self, p + Vector2(-2.0, -1.0 if i % 2 == 0 else -3.0), 4.0, 1.0, Color(ember[2 if lit else 0] as Color, 0.9))
		var beat: float = fposmod(elapsed * 0.8, 1.0)
		VfxForge.ring(self, Vector2.ZERO, 10.0 + (radius - 14.0) * beat, 2.0, Color(ember[1] as Color, 0.45 * (1.0 - beat)), 2, frame, 1.0)
	var up: float = roundf(60.0 * (1.0 - minf(1.0, elapsed / DROP_TIME)))
	var squash := Vector2.ONE
	if stomp_damage > 0.0 and _landed:
		if _stomp_in < STOMP_AIR:
			up = roundf(sin((1.0 - _stomp_in / STOMP_AIR) * PI * 0.8) * 13.0)
		elif _stomp_in > STOMP_EVERY - 0.12:
			squash = Vector2(1.12, 0.84)
	if elapsed > DROP_TIME and elapsed < DROP_TIME + 0.12:
		squash = Vector2(1.2, 0.78)
	VfxForge.shadow(self, Vector2.ZERO, 10.0 - minf(5.0, up * 0.1), 0.40)
	var left: float = life - elapsed
	var sway: float = 1.0 if left < 0.8 and frame % 2 == 0 else 0.0
	draw_set_transform(Vector2(sway, -up), 0.0, squash)
	draw_texture(SkillSprites.get_sprite("totem"), Vector2(-8.0, -27.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Ojos y antorchas de los cuernos
	var o := Vector2(sway, -up)
	var eye: Color = ember[2 if frame % 9 < 6 else 1] as Color
	for y: float in [-21.0, -12.0]:
		VfxForge.px(self, o + Vector2(-4.0, y), 2.0, 1.0, eye)
		VfxForge.px(self, o + Vector2(2.0, y), 2.0, 1.0, eye)
	for x: float in [-7.0, 6.0]:
		VfxForge.flames(self, o + Vector2(x, -26.0), 2.0, 5.0, VfxForge.RAMPS["gold" if stomp_damage > 0.0 else "ember"], frame / 2 + int(x))
	VfxForge.gauge(self, -40.0 - up, left / life, Color("#FFB347"))
