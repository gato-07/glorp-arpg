class_name BoneGear
extends Node2D
## Engranaje del Relojero: rueda, rebota en los muros y se deshace. No es un Projectile porque
## estos mueren al tocar la pared.

const HIT_RADIUS: float = 11.0
const LIFE: float = 4.2

var vel: Vector2 = Vector2.RIGHT * 120.0
var damage: float = 10.0
var bounces: int = 3
var life: float = LIFE
var world_zone: ZoneData = null

var _age: float = 0.0
var _trail: PackedVector2Array = PackedVector2Array()
var _tex: Texture2D = null
var _spark: float = 0.0


func _ready() -> void:
	z_index = 21
	add_to_group("boss_gears")
	_tex = PixelArtFactory.get_sprite("proj_gear")
	LightSources.light_shot(self, "proj_gear", GameEnums.DamageType.PHYSICAL)


func setup(origin: Vector2, velocity: Vector2, dmg: float, zone: ZoneData, p_bounces: int = 3) -> void:
	global_position = origin
	vel = velocity
	damage = dmg
	world_zone = zone
	bounces = p_bounces


func _blocked(at: Vector2) -> bool:
	if world_zone == null:
		return false
	var tile: Vector2i = world_zone.world_to_tile(at)
	return not world_zone.is_walkable(tile.x, tile.y)


func _physics_process(delta: float) -> void:
	_age += delta
	_spark = maxf(0.0, _spark - delta)
	var step: Vector2 = vel * delta
	var hit_x: bool = _blocked(global_position + Vector2(step.x + signf(step.x) * 6.0, 0.0))
	var hit_y: bool = _blocked(global_position + Vector2(0.0, step.y + signf(step.y) * 6.0))
	if not hit_x and not hit_y and _blocked(global_position + step):
		hit_x = true
		hit_y = true
	if hit_x or hit_y:
		bounces -= 1
		if hit_x:
			vel.x = -vel.x
		if hit_y:
			vel.y = -vel.y
		_spark = 0.14
		FxParticles.burst("spark", global_position, 4, FxParticles.HOT, 90.0, vel)
		SoundManager.play_sfx("boss_gear", 0.12, -13.0)
		if bounces < 0 or _blocked(global_position):
			_shatter()
			return
		step = vel * delta
		if _blocked(global_position + step):
			step = Vector2.ZERO
	global_position += step
	_trail.append(global_position)
	if _trail.size() > 7:
		_trail.remove_at(0)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player != null and player.global_position.distance_to(global_position) <= HIT_RADIUS:
		HazardLayer.hurt(player, damage, GameEnums.DamageType.PHYSICAL)
		_shatter()
		return
	if _age >= life:
		_shatter()
		return
	queue_redraw()


func _shatter() -> void:
	var wr: Node = get_tree().get_first_node_in_group("world_root")
	if wr != null and wr.has_method("spawn_burst"):
		NetFx.local(wr.call.bind("spawn_burst", global_position, Color("#FFE69A"), 14.0))
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 7.0), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 8.0, Color(0.0, 0.0, 0.0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i: int in range(_trail.size() - 1):
		draw_line(_trail[i] - global_position, _trail[i + 1] - global_position, Color(1.0, 0.81, 0.35, 0.08 * float(i + 1)), 2.0 + float(i))
	# Gira a saltos, como un segundero
	draw_set_transform(Vector2.ZERO, floorf(_age * 16.0) * TAU / 16.0 * signf(vel.x + 0.01), Vector2.ONE)
	draw_texture(_tex, -_tex.get_size() * 0.5, Color(1.8, 1.7, 1.4) if _spark > 0.0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
