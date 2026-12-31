class_name ZoneHazards
extends Node2D
## Peligros de suelo de la zona (charcos que descargan, válvulas de vapor). Ciclo fijo: reposo,
## aviso y descarga. Solo dañan al jugador, y solo funcionan los que están cerca de él.

const CYCLE: float = 4.4
const WARN_AT: float = 2.6
const FIRE_AT: float = 3.7
const FIRE_TIME: float = 0.42
const ACTIVE_DIST: float = 440.0
const RADIUS: float = 17.0


class _Spot:
	extends RefCounted

	var sprite: Sprite2D = null
	var frames: Array[Texture2D] = []
	var offset: float = 0.0
	var damage_type: int = 0
	var has_hit: bool = false
	var frame: int = -1


var _spots: Array[_Spot] = []
var _near: Array[_Spot] = []
var _time: float = 0.0
var _scan: float = 0.0
var _damage: float = 6.0


func build(zone: ZoneData, level: int) -> void:
	clear()
	_damage = 5.0 + 1.6 * float(level)
	for h: Dictionary in zone.hazards:
		var kind: String = str(h["kind"])
		var s: _Spot = _Spot.new()
		s.frames = PixelArtFactory.get_animation_frames("hazard_" + kind, "idle")
		s.offset = float(h["phase"]) * CYCLE
		s.damage_type = GameEnums.DamageType.BIZARRE_TECH if kind == "volt" or kind == "glass" else GameEnums.DamageType.PHYSICAL
		s.sprite = Sprite2D.new()
		s.sprite.texture = s.frames[0]
		s.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.sprite.position = zone.tile_to_world(h["tile"] as Vector2i)
		s.sprite.z_index = -4
		s.sprite.visible = false
		add_child(s.sprite)
		_spots.append(s)
	set_physics_process(not _spots.is_empty())


func clear() -> void:
	for s: _Spot in _spots:
		s.sprite.queue_free()
	_spots.clear()
	_near.clear()
	_scan = 0.0


## 0 reposo, 1 aviso, 2 descarga.
static func stage_at(t: float) -> int:
	var p: float = fposmod(t, CYCLE)
	if p < WARN_AT:
		return 0
	if p < FIRE_AT:
		return 1
	return 2 if p < FIRE_AT + FIRE_TIME else 0


func _physics_process(delta: float) -> void:
	_time += delta
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.2
		_near.clear()
		for s: _Spot in _spots:
			s.sprite.visible = s.sprite.position.distance_squared_to(player.global_position) < ACTIVE_DIST * ACTIVE_DIST
			if s.sprite.visible:
				_near.append(s)

	for s: _Spot in _near:
		var t: float = _time + s.offset
		var stage: int = stage_at(t)
		var beat: int = int(t * 12.0) & 1
		var f: int = 0 if stage == 0 else (1 + beat if stage == 1 else 3 + beat)
		if f != s.frame:
			s.frame = f
			s.sprite.texture = s.frames[f]
		if stage != 2:
			s.has_hit = false
		elif not s.has_hit:
			var d: Vector2 = player.global_position - s.sprite.position
			if Vector2(d.x, d.y * 1.35).length() <= RADIUS and player.has_method("receive_damage"):
				s.has_hit = true
				player.call("receive_damage", _damage, s.damage_type)
