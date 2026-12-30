class_name ArcaneOrbs
extends Node2D
## Pasiva Satélites Arcanos: orbes en órbita que dañan lo que tocan. Hijo permanente del jugador.

const ORBIT: float = 34.0
const HIT_RADIUS: float = 11.0
const REHIT: float = 0.6
const FLARE_ORBIT: float = 60.0

var _time: float = 0.0
## Maestría: 0..1, cuánto se ha abierto la órbita tras lanzar una habilidad.
var _flare: float = 0.0
var _hit_until: Dictionary = {}
var _count: int = 0
var _mastered: bool = false
## Distinto de 0: son los de ese compañero y aquí solo se dibujan.
var ghost_of: int = 0
var _tracked: bool = false


func _ready() -> void:
	LightField.glow(self, ORBIT + 34.0, LightSources.ASTRAL, Vector2(0.0, -6.0), "halo", 0.42)


func orb_offset(i: int, count: int, lag: float = 0.0) -> Vector2:
	var a: float = (_time - lag) * 2.6 + TAU * float(i) / float(count)
	var r: float = lerpf(ORBIT, FLARE_ORBIT, _flare)
	return Vector2(cos(a) * r, sin(a) * r * 0.72)


func _flaring() -> bool:
	var passives: PlayerPassives = PlayerPassives.of(get_tree())
	return passives != null and passives.arcane.orb_flare > 0.0


func _physics_process(delta: float) -> void:
	if ghost_of != 0:
		_time += delta * (1.0 + _flare)
		queue_redraw()
		return
	_count = GameState.get_tag_rank("arcane_orbs")
	_mastered = GameState.is_mastered("mage_orbs")
	var count: int = _count
	visible = count > 0
	if count <= 0:
		if _tracked:
			_tracked = false
			Net.ghosts.untrack(self)
		return
	if _tracked != Net.ghosts.active():
		_tracked = not _tracked
		if _tracked:
			Net.ghosts.track(self)
	var open: bool = _flaring()
	_flare = move_toward(_flare, 1.0 if open else 0.0, delta * 6.0)
	_time += delta * (2.0 if open else 1.0)
	for id: Variant in _hit_until.keys():
		if float(_hit_until[id]) <= _time:
			_hit_until.erase(id)
	var stats: ComputedStats = GameState.computed_stats
	var dmg: float = 6.0 + float(stats.attributes.intelligence) * 0.9
	for i: int in range(count):
		Scenery.area(global_position + orb_offset(i, count), HIT_RADIUS)
		for enemy: Node2D in SkillContext.enemies_in(get_tree(), global_position + orb_offset(i, count), HIT_RADIUS):
			var id: int = enemy.get_instance_id()
			if _hit_until.has(id):
				continue
			_hit_until[id] = _time + REHIT
			enemy.call("take_damage", dmg, GameEnums.DamageType.WHITE_MAGIC, false, PlayerPassives.SRC_INDIRECT)
	queue_redraw()


func _draw() -> void:
	var count: int = _count
	var mastered: bool = _mastered
	var step: float = floorf(_time * 20.0)
	for i: int in range(count):
		for k: int in range(6, 0, -1):
			ArcaneInk.dot(self, orb_offset(i, count, 0.045 * float(k)) + Vector2(0.0, -6.0), 5.0 - 0.6 * float(k), Color(VfxArcane.ASTRAL[mini(3, 1 + k / 2)] as Color, 0.8 - 0.1 * float(k)))
		var p: Vector2 = orb_offset(i, count) + Vector2(0.0, -6.0)
		ArcaneInk.stamp(self, "bolt_m" if mastered else "bolt", p, step * 0.4)
		ArcaneInk.ring(self, p, 7.0, VfxArcane.GOLD, 1, 3, int(step), 0.6)
		if _flare > 0.05:
			ArcaneInk.ring(self, p, 10.0, VfxArcane.ASTRAL[0] as Color, 2, 5, -int(step), 1.0)
