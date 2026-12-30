class_name ThrownBomb
extends SkillEntity
## Bomba consumible: describe un arco hasta su posición y estalla. Parámetros en ConsumableEffects.

const FLIGHT: float = 0.45
const ARC: float = 34.0

var params: Dictionary = {}
var icon_id: String = ""
var damage: float = 20.0
var from: Vector2 = Vector2.ZERO
## Lo que el dibujo usa de params, para la red.
var net_radius: float:
	get:
		return float(params.get("radius", 20.0))
	set(v):
		params["radius"] = v
var net_color: Color:
	get:
		return params.get("color", Color.WHITE)
	set(v):
		params["color"] = v


func _start() -> void:
	life = FLIGHT


## La luz va con la bomba, no con el sitio donde caerá.
func light_shape() -> Array:
	var t: float = clampf(elapsed / FLIGHT, 0.0, 1.0)
	return [(from - global_position) * (1.0 - t) + Vector2(0.0, -ARC * 4.0 * t * (1.0 - t)), Vector2.ZERO, 1.0, net_color]


func _finish() -> void:
	var radius: float = float(params["radius"])
	var color: Color = params["color"] as Color
	var dmg_type: int = int(params["damage_type"])
	for enemy: Node2D in enemies_around(global_position, radius):
		if enemy.has_method("apply_knockback"):
			enemy.call("apply_knockback", (enemy.global_position - global_position).normalized() * 90.0)
		var status: StatusEffects = enemy.get("status") as StatusEffects
		if status != null:
			match str(params.get("status", "")):
				"freeze":
					status.apply_freeze(2.0)
				"burn":
					status.apply_dot("burn", damage * 0.16, 4.0, dmg_type)
				"slow":
					status.apply_slow(0.45, 3.5)
		strike(enemy, damage, dmg_type)
	LightField.flash(self, global_position, radius * 2.6, color, 0.5)
	FxParticles.burst("spark", global_position, 8, [Color.WHITE, color.lightened(0.4), color, color.darkened(0.4)], 150.0)
	burst(global_position, color, radius)
	burst(global_position, Color.WHITE, radius * 0.45)
	shake(3.0)
	SoundManager.play_sfx(str(params["sfx"]), 0.08, -5.0)


func _draw() -> void:
	var t: float = clampf(elapsed / FLIGHT, 0.0, 1.0)
	flat(0.0)
	draw_arc(Vector2.ZERO, float(params["radius"]) * (0.6 + 0.4 * t), 0.0, TAU, 28, Color(params["color"] as Color, 0.40), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var ground: Vector2 = (from - global_position) * (1.0 - t)
	draw_set_transform(ground + Vector2(0.0, -6.0 - ARC * 4.0 * t * (1.0 - t)), t * TAU, Vector2(0.75, 0.75))
	draw_texture(PixelArtFactory.get_item_icon(icon_id), Vector2(-8.0, -8.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
