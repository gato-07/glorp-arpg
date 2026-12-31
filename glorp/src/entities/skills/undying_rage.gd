class_name UndyingRage
extends SkillEntity
## Negarse a Morir: guarda el daño recibido y lo devuelve en un rugido.
## Con maestría (on_demand) reactivar la habilidad adelanta el rugido.

const SKILL: String = "orc_undying"
const BLOOD: Color = Color("#E83A2C")
const GATE: float = 1.0
const HEAL: float = 0.10

var radius: float = 84.0
var damage: float = 30.0
var ratio: float = 0.60
var stored: float = 0.0
var on_demand: bool = false
## Vida máxima de quien la lanzó: mide las llamas.
var max_hp: float = 1.0


func _start() -> void:
	process_physics_priority = 10
	max_hp = GameState.computed_stats.max_hp
	_hold()
	if on_demand:
		var player: Player = player_node()
		player.passives.recasts[SKILL] = self
		player.set_skill_cooldown.call_deferred(SKILL, GATE)


func _hold() -> void:
	var player: Player = player_node()
	if player != null:
		global_position = player.global_position + Vector2(0.0, -1.0)
		player.passives.undying = self


func _step(_delta: float) -> void:
	_hold()


func recast() -> void:
	_finish()
	queue_free()


## La espera completa cuenta desde el lanzamiento, no desde el rugido.
func _settle() -> void:
	var player: Player = player_node()
	if not on_demand or player == null:
		return
	on_demand = false
	if player.passives.recasts.get(SKILL) == self:
		player.passives.recasts.erase(SKILL)
	player.set_skill_cooldown(SKILL, player.full_skill_cooldown(SKILL) - elapsed)


func _on_zone_changed(zone_id: String, zone_name: String) -> void:
	_settle()
	super(zone_id, zone_name)


func _finish() -> void:
	var player: Player = player_node()
	if player == null:
		return
	var mastered: bool = on_demand
	_settle()
	player.passives.undying = null
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		if enemy.has_method("apply_knockback"):
			enemy.call("apply_knockback", (enemy.global_position - global_position).normalized() * 200.0)
		strike_direct(enemy, damage + stored * ratio, GameEnums.DamageType.PHYSICAL)
	player.heal_burst(HEAL)
	player.play_skill_pose("cast", 0.5, Vector2(1.34, 0.76))
	VfxForge.play("roar", global_position, {"ramp": "blood", "radius": radius, "life": 0.55, "gold": true})
	VfxForge.play("crater", global_position, {"ramp": "blood", "radius": radius * 0.6, "amount": 9, "life": 1.4, "ground": true, "gold": mastered})
	VfxForge.play("dust", global_position, {"ramp": "dust", "radius": radius, "amount": 16, "life": 0.5, "ground": true})
	VfxForge.play("drops", global_position + Vector2(0.0, -8.0), {"ramp": "blood", "radius": 40.0, "amount": 14, "aim": Vector2.UP, "life": 0.5})
	shake(6.0)
	SoundManager.play_sfx("sk_undying_roar", 0.03, -3.5)


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var left: float = clampf(1.0 - elapsed / life, 0.0, 1.0)
	var heat: float = clampf(stored / maxf(1.0, max_hp), 0.0, 1.0)
	# Reloj de brasas en el suelo: dieciséis muescas que se apagan
	for i: int in range(16):
		var a: float = -PI * 0.5 + TAU * float(i) / 16.0
		var p := Vector2(cos(a) * 20.0, sin(a) * 20.0 * VfxForge.FLAT + 1.0)
		var on: bool = float(i) / 16.0 < left
		VfxForge.px(self, p - Vector2(2.0, 1.0), 4.0, 2.0, Color("#FFB347") if on else Color(0.25, 0.08, 0.08, 0.7))
	if left < 0.25:
		VfxForge.ring(self, Vector2.ZERO, radius, 2.0, Color(BLOOD, 0.8 if frame % 4 < 2 else 0.35), 3, frame, 1.0)
	# Llamas de furia tras el cuerpo; crecen con el daño guardado
	VfxForge.flames(self, Vector2(0.0, 2.0), 17.0, 34.0 + 12.0 * heat, VfxForge.RAMPS["blood"], frame / 2, 0.85)
	VfxForge.flames(self, Vector2(0.0, 2.0), 12.0, 20.0 + 10.0 * heat, VfxForge.RAMPS["ember"], frame / 2 + 9, 0.9)
	# Ascuas que suben: una más por cada décimo de Vida guardado
	for i: int in range(3 + int(heat * 10.0)):
		var u: float = fposmod(elapsed * 1.2 + VfxForge.rnd(5, i), 1.0)
		VfxForge.px(self, Vector2((VfxForge.rnd(9, i) - 0.5) * 30.0, -8.0 - 34.0 * u), 2.0, 2.0, VfxForge.RAMPS["ember"][2 if u < 0.4 else 1] as Color)
	if on_demand and elapsed > GATE:
		VfxForge.stamp(self, Vector2(0.0, -40.0 + float((frame / 5) % 2)), "skull", "gold")
