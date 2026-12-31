class_name VoidAvatar
extends SkillEntity
## Avatar del Umbral: transformación sujeta al jugador. El bono de daño vive en PlayerPassives.

const TICK: float = 0.5
const DRAIN_PER_SEC: float = 0.02
const AURA_HEAL: float = 0.12
const MAX_LIFE: float = 14.0
const EXTEND: float = 0.5
const RIP_RANGE: float = 20.0
const RIP_HEAL: float = 0.02

var radius: float = 58.0
var damage: float = 5.0
var bonus: float = 0.20
var mastered: bool = false
var rip_damage: float = 20.0

var _tick: float = 0.1
## Maestría: enemigos ya desgarrados en el Impulso en curso.
var _ripped: Dictionary = {}


func _start() -> void:
	process_physics_priority = 10
	add_to_group("void_avatars")
	UnderPaint.attach(self)


func on_kill() -> void:
	life = minf(MAX_LIFE, life + EXTEND)


func _step(delta: float) -> void:
	var player: Player = player_node()
	if player == null:
		return
	# Un punto por detrás del jugador en el orden Y: las alas quedan a su espalda.
	global_position = player.global_position + Vector2(0.0, -1.0)
	player.passives.avatar_timer = 0.2
	player.passives.avatar_bonus = bonus
	var cost: float = GameState.computed_stats.max_hp * DRAIN_PER_SEC * delta
	if GameState.current_hp > cost + 1.0:
		GameState.current_hp -= cost
	if mastered:
		_rip(player)
	_tick -= delta
	if _tick > 0.0:
		return
	_tick += TICK
	var drained: float = 0.0
	var wisps: int = 0
	Scenery.area(player.global_position, radius)
	for enemy: Node2D in enemies_around(player.global_position, radius):
		if wisps < 3:
			var at: Vector2 = enemy.global_position + Vector2(0.0, -8.0)
			VfxArcane.play(self, "wisp", at, {"to": player.global_position + Vector2(0.0, -8.0) - at, "salt": wisps})
			wisps += 1
		drained += strike(enemy, damage, GameEnums.DamageType.DARK_MAGIC, false)
	if wisps > 0:
		SoundManager.play_sfx("sk_avatar_tick", 0.06, -7.0)
	player.apply_leech(drained * AURA_HEAL)
	GameState.spend_mana(0.0)  # refresca los orbes del HUD


## Maestría: el Impulso desgarra una vez a cada enemigo que atraviesa y cura por cada uno.
func _rip(player: Player) -> void:
	if not player.is_dashing():
		_ripped.clear()
		return
	for enemy: Node2D in enemies_around(player.global_position, RIP_RANGE):
		var id: int = enemy.get_instance_id()
		if _ripped.has(id):
			continue
		_ripped[id] = true
		SoundManager.play_sfx("sk_avatar_rip", 0.10, -7.0)
		VfxArcane.play(self, "rip", enemy.global_position + Vector2(0.0, -8.0), {"dir": player.velocity.normalized()})
		strike_direct(enemy, rip_damage, GameEnums.DamageType.DARK_MAGIC)
		player.apply_leech(GameState.computed_stats.max_hp * RIP_HEAL)
		shake(1.6)


func _finish() -> void:
	VfxArcane.play(self, "avatar_out", global_position)
	SoundManager.play_sfx("sk_avatar_end", 0.05, -7.0)


func _grow() -> float:
	return snappedf(clampf(minf((elapsed - 0.20) * 5.0, (life - elapsed) * 4.0), 0.0, 1.0), 0.2)


func draw_under(ci: CanvasItem) -> void:
	var a: float = _grow()
	var f: int = int(elapsed * 10.0)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * a, Color(VfxArcane.VOID[3] as Color, 0.38))
	ArcaneInk.ring(ci, Vector2.ZERO, radius * a, Color(VfxArcane.VOID[1] as Color, 0.75), 2, 22, f)
	if mastered:
		ArcaneInk.ring(ci, Vector2.ZERO, radius * a - 5.0, Color(VfxArcane.BLOOD[1] as Color, 0.7), 2, 12, -f)
	# Regueros que fluyen hacia el cuerpo
	for i: int in range(9):
		var an: float = TAU * float(i) / 9.0 - elapsed * 0.8
		var k: float = 1.0 - fposmod(elapsed * 0.9 + float(i) * 0.37, 1.0)
		for s: int in range(3):
			var r: float = radius * minf(1.0, k + 0.07 * float(s)) * a
			ArcaneInk.dot(ci, Vector2(cos(an + 0.25 * k), sin(an + 0.25 * k) * ArcaneInk.SQ) * r, 3.0 - float(s), VfxArcane.BLOOD[1 + s] as Color)


func _draw() -> void:
	var g: float = _grow()
	if g <= 0.0:
		return
	var step: float = floorf(elapsed * 14.0) / 14.0
	var flap: float = roundf(sin(step * 6.0) * 5.0)
	var span: float = 1.18 if mastered else 1.0
	for side: float in [-1.0, 1.0]:
		var root := Vector2(side * 3.0, -11.0)
		var elbow: Vector2 = root + Vector2(side * 11.0, -14.0 - flap * 0.7) * g * span
		var tips: Array[Vector2] = [
			root + Vector2(side * 30.0, -21.0 - flap) * g * span,
			root + Vector2(side * 33.0, -4.0 - flap * 0.6) * g * span,
			root + Vector2(side * 25.0, 8.0) * g * span,
			root + Vector2(side * 12.0, 11.0) * g * span,
		]
		# Membrana a franjas: columnas de píxeles entre el hueso y el borde festoneado
		_membrane(root, elbow, tips)
		for tip: Vector2 in tips:
			ArcaneInk.line(self, elbow, tip, VfxArcane.INK, 3)
		ArcaneInk.line(self, root, elbow, VfxArcane.INK, 5)
		ArcaneInk.line(self, root, elbow, VfxArcane.VOID[1] as Color, 3)
		for tip: Vector2 in tips:
			ArcaneInk.line(self, elbow, tip, (VfxArcane.BLOOD[1] if mastered else VfxArcane.VOID[1]) as Color, 1)
			ArcaneInk.dot(self, tip, 3.0, VfxArcane.BLOOD[0] as Color)
		ArcaneInk.stamp(self, "spike", elbow + Vector2(0.0, -4.0), 0.0)
	# Cuernos por encima de la cabeza
	for side: float in [-1.0, 1.0]:
		var horn := PackedVector2Array([Vector2(side * 4.0, -24.0), Vector2(side * 9.0, -28.0), Vector2(side * 9.0, -28.0 - 6.0 * g), Vector2(side * 6.0, -30.0 - 7.0 * g)])
		ArcaneInk.path(self, horn, VfxArcane.INK, 4)
		ArcaneInk.path(self, horn, VfxArcane.BLOOD[1] as Color, 2)


func _membrane(root: Vector2, elbow: Vector2, tips: Array[Vector2]) -> void:
	var edge: Array[Vector2] = []
	for i: int in range(tips.size() - 1):
		edge.append(tips[i])
		edge.append(elbow.lerp((tips[i] + tips[i + 1]) * 0.5, 0.78))
	edge.append(tips[tips.size() - 1])
	edge.append(root)
	for i: int in range(edge.size() - 1):
		var shade: Color = (VfxArcane.VOID[3] if i % 2 == 0 else ArcaneInk.PALETTE["u"]) as Color
		var tri := PackedVector2Array([elbow, edge[i], edge[i + 1]])
		if absf((tri[1] - tri[0]).cross(tri[2] - tri[0])) > 1.0:
			draw_primitive(tri, [shade, shade.darkened(0.35), shade.darkened(0.35)], [])
