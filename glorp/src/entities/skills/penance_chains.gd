class_name PenanceChains
extends SkillEntity
## Cadenas de Penitencia: reparte entre los encadenados una parte del daño que sufre cada uno.

const LIGHT: Color = Color("#FFE27A")
const REHOOK_RANGE: float = 95.0

var share: float = 0.12
var mastered: bool = false
## Maestría: veces que la cadena de un caído se engancha a otro enemigo.
var rehooks: int = 0

## id de instancia -> {node, hp, pos, born}
var _bound: Dictionary = {}
## Tiempo desde el último reparto: las cadenas se tensan con cada uno.
var _pulse: float = 1.0
## Los encadenados en plano, para la red: x, y, nacimiento.
var net_bound: PackedFloat32Array:
	get:
		var flat := PackedFloat32Array()
		for id: int in _bound:
			var d: Dictionary = _bound[id]
			flat.append_array([d["pos"].x, d["pos"].y, d["born"]])
		return flat
	set(flat):
		_bound.clear()
		for i: int in range(0, flat.size() - 2, 3):
			_bound[i] = {"pos": Vector2(flat[i], flat[i + 1]), "born": flat[i + 2]}


func _start() -> void:
	UnderPaint.attach(self)


func bind(enemies: Array[Node2D]) -> void:
	for e: Node2D in enemies:
		_bound[e.get_instance_id()] = {"node": e, "hp": float(e.get("hp")), "pos": e.global_position, "born": elapsed}


func bound_count() -> int:
	return _bound.size()


func _ghost_step(delta: float) -> void:
	_pulse += delta


func _step(delta: float) -> void:
	_pulse += delta
	var slack: bool = _pulse > 0.25
	var losses: Dictionary = {}
	var orphans: Array[Vector2] = []
	for id: int in _bound.keys():
		var d: Dictionary = _bound[id] as Dictionary
		var alive: bool = SkillContext.is_alive(d["node"])
		var now: float = float((d["node"] as Node2D).get("hp")) if alive else 0.0
		if float(d["hp"]) - now > 0.01:
			losses[id] = float(d["hp"]) - now
		if alive:
			d["hp"] = now
			d["pos"] = (d["node"] as Node2D).global_position
			((d["node"] as Node2D).get("status") as StatusEffects).apply_slow(0.25, 0.3)
		else:
			orphans.append(d["pos"] as Vector2)
			_bound.erase(id)
	for id: int in _bound.keys():
		var total: float = 0.0
		for src: int in losses:
			if src != id:
				total += float(losses[src])
		var d: Dictionary = _bound[id] as Dictionary
		if total <= 0.0 or not SkillContext.is_alive(d["node"]):
			continue
		var enemy: Node2D = d["node"] as Node2D
		_pulse = 0.0
		if slack:
			slack = false
			SoundManager.play_sfx("sk_chains_tug", 0.10, -8.0)
		enemy.call("take_dot_damage", total * share, GameEnums.DamageType.WHITE_MAGIC, LIGHT)
		# El daño repartido no se vuelve a repartir.
		d["hp"] = float(enemy.get("hp"))
	for at: Vector2 in orphans:
		VfxArcane.play(self, "chain_snap", at + Vector2(0.0, -7.0))
		_rehook(at)
	if _bound.is_empty():
		queue_free()


## Maestría: el eslabón suelto busca al enemigo libre más cercano al caído.
func _rehook(at: Vector2) -> void:
	if rehooks <= 0 or life - elapsed < 0.3:
		return
	var best: Node2D = null
	for enemy: Node2D in enemies_around(at, REHOOK_RANGE):
		if not _bound.has(enemy.get_instance_id()) and (best == null or enemy.global_position.distance_squared_to(at) < best.global_position.distance_squared_to(at)):
			best = enemy
	if best != null:
		rehooks -= 1
		bind([best] as Array[Node2D])
		SoundManager.play_sfx("sk_chains_rehook", 0.08, -8.0)


# Centro común del que cuelgan las cadenas.
func _hub(pts: Array[Vector2]) -> Vector2:
	var hub := Vector2.ZERO
	for p: Vector2 in pts:
		hub += p / float(pts.size())
	return hub + Vector2(0.0, -30.0)


func _anchors() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for id: int in _bound:
		pts.append(to_local((_bound[id] as Dictionary)["pos"] as Vector2))
	return pts


func _finish() -> void:
	for p: Vector2 in _anchors():
		VfxArcane.play(self, "chain_snap", to_global(p) + Vector2(0.0, -7.0))


func draw_under(ci: CanvasItem) -> void:
	var a: float = clampf((life - elapsed) * 3.0, 0.0, 1.0)
	for p: Vector2 in _anchors():
		ArcaneInk.ring(ci, p, 11.0, Color(VfxArcane.HOLY[1] as Color, 0.95 * a), 2)
		ArcaneInk.ring(ci, p, 14.0, Color((VfxArcane.GLASS[1] if mastered else VfxArcane.HOLY[2]) as Color, 0.8 * a), 2, 6, int(elapsed * 8.0))


func _draw() -> void:
	var fade: float = snappedf(clampf((life - elapsed) * 3.0, 0.0, 1.0), 0.25)
	var pts: Array[Vector2] = _anchors()
	if pts.is_empty():
		return
	var hub: Vector2 = _hub(pts)
	var shot: float = clampf(elapsed * 7.0, 0.0, 1.0)
	var tense: float = maxf(0.0, 1.0 - _pulse * 4.0)
	var tint := Color(1.0 + tense * 0.8, 1.0 + tense * 0.8, 1.0 + tense * 0.4, fade)
	var k: int = 0
	for id: int in _bound:
		var p: Vector2 = pts[k] + Vector2(0.0, -7.0)
		k += 1
		# Las cadenas nuevas salen disparadas desde el candado
		var reach: float = minf(shot, clampf((elapsed - float((_bound[id] as Dictionary)["born"])) * 7.0, 0.0, 1.0))
		var n: int = maxi(2, int(hub.distance_to(p) / 5.0))
		for i: int in range(n):
			var t: float = float(i) / float(n)
			if t > reach:
				break
			var sag: float = sin(t * PI) * (7.0 * (1.0 - tense) + 1.5 * sin(elapsed * 9.0 + float(i)) * tense)
			ArcaneInk.stamp(self, "link_a" if i % 2 == 0 else "link_b", hub.lerp(p, t) + Vector2(0.0, sag), 0.0 if i % 2 == 0 else (p - hub).angle() - PI * 0.5, tint)
		if reach >= 1.0:
			# Grillete cerrado sobre el cuerpo
			ArcaneInk.ring(self, p + Vector2(0.0, 3.0), 9.0, Color(ArcaneInk.PALETTE["b"] as Color, fade), 3)
			ArcaneInk.ring(self, p + Vector2(0.0, 2.0), 9.0, Color(VfxArcane.HOLY[1] as Color, fade), 2)
	ArcaneInk.stamp(self, "lock", hub + Vector2(0.0, roundf(sin(elapsed * 3.0)) - 2.0), 0.0, tint)
	if mastered:
		for i: int in range(3):
			var a: float = elapsed * 3.0 + TAU * float(i) / 3.0
			ArcaneInk.stamp(self, "glass", hub + Vector2(cos(a) * 13.0, sin(a) * 6.0), 0.0, Color(1.0, 1.0, 1.0, fade))
