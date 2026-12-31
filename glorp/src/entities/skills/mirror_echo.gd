class_name MirrorEcho
extends SkillEntity
## Reflejo Quebrado: copia de cristal del jugador que estalla a los 0.8s. Con maestría deja el
## marco del espejo en pie y se puede volver a él.

const FUSE: float = 0.8
const RETURN_TIME: float = 2.5

var radius: float = 46.0
var damage: float = 20.0
var freeze_time: float = 0.5
var texture: Texture2D = null
var flip: bool = false
var mastered: bool = false

var _burst: bool = false
var _used: bool = false


func _start() -> void:
	life = RETURN_TIME if mastered else FUSE + 0.02
	UnderPaint.attach(self)


func _step(_delta: float) -> void:
	if not _burst and elapsed >= FUSE:
		_burst = true
		_shatter()


func _shatter() -> void:
	Scenery.area(global_position, radius)
	for enemy: Node2D in enemies_around(global_position, radius):
		(enemy.get("status") as StatusEffects).apply_freeze(freeze_time)
		strike_direct(enemy, damage, GameEnums.DamageType.WHITE_MAGIC)
	VfxArcane.play(self, "shatter", global_position, {"radius": radius, "mastered": mastered})
	shake(2.2)
	SoundManager.play_sfx("sk_blink_shatter", 0.08, -4.5)


## Segunda activación: el jugador vuelve al espejo.
func recast() -> void:
	var player: Player = player_node()
	if player == null or _used:
		return
	_used = true
	SoundManager.play_sfx("sk_blink_return", 0.05, -8.0)
	MageSkills.jump(player, global_position, flip, true)
	if _burst:
		queue_free()
	else:
		life = FUSE + 0.02


func _finish() -> void:
	if mastered and not _used:
		VfxArcane.play(self, "fizzle", global_position + Vector2(0.0, -10.0), {"colors": VfxArcane.ASTRAL})


func draw_under(ci: CanvasItem) -> void:
	var f: int = int(elapsed * 12.0)
	if not _burst:
		var t: float = clampf(elapsed / FUSE, 0.0, 1.0)
		ArcaneInk.ring(ci, Vector2.ZERO, radius, Color(VfxArcane.FROST[2] as Color, 0.35 + 0.5 * t), 2, 16, f)
		ArcaneInk.ring(ci, Vector2.ZERO, radius * t, Color(VfxArcane.FROST[1] as Color, 0.7), 2)
	if mastered and not _used:
		ArcaneInk.ring(ci, Vector2.ZERO, 13.0, VfxArcane.GOLD, 2, 6, f)
		ArcaneInk.arc(ci, Vector2.ZERO, 17.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(1.0 - elapsed / life, 0.02, 1.0), VfxArcane.ASTRAL[1] as Color, 2)


func _draw() -> void:
	var step: float = floorf(elapsed * 20.0) / 20.0
	if mastered and not _used:
		_draw_frame(step)
	if _burst:
		return
	var t: float = clampf(step / FUSE, 0.0, 1.0)
	if texture != null:
		var sz: Vector2 = texture.get_size()
		var jitter: float = roundf(sin(step * 70.0) * t * 2.0)
		var dst := Rect2(Vector2(-sz.x * 0.5 + jitter, -sz.y + 2.0).round(), Vector2(-sz.x if flip else sz.x, sz.y))
		draw_texture_rect(texture, dst, false, Color(0.55, 1.25, 1.9, 0.9))
	# Grietas que se abren desde el pecho antes de romperse
	for i: int in range(5):
		var d := Vector2.from_angle(TAU * float(i) / 5.0 + 0.5)
		ArcaneInk.crack(self, Vector2(0.0, -10.0), Vector2(0.0, -10.0) + Vector2(d.x * 9.0, d.y * 13.0) * t, Color.WHITE, 3.0, i, 1)
	for i: int in range(5):
		var a: float = step * 2.0 + TAU * float(i) / 5.0
		ArcaneInk.stamp(self, "shard", Vector2(cos(a) * 15.0, sin(a) * 6.0 - 10.0), a + PI * 0.5)


# Marco de espejo dorado que espera el regreso.
func _draw_frame(step: float) -> void:
	var bob: float = roundf(sin(step * 5.0))
	for s: float in [-1.0, 1.0]:
		ArcaneInk.path(self, PackedVector2Array([Vector2(0.0, -34.0 + bob), Vector2(s * 9.0, -26.0 + bob), Vector2(s * 10.0, -8.0 + bob), Vector2(s * 5.0, 0.0 + bob)]), ArcaneInk.PALETTE["b"] as Color, 3)
		ArcaneInk.path(self, PackedVector2Array([Vector2(0.0, -34.0 + bob), Vector2(s * 9.0, -26.0 + bob), Vector2(s * 10.0, -8.0 + bob), Vector2(s * 5.0, 0.0 + bob)]), VfxArcane.GOLD, 2)
	if _burst:
		for i: int in range(4):
			var y: float = -28.0 + 7.0 * float(i) + bob
			ArcaneInk.line(self, Vector2(-5.0, y + 3.0), Vector2(5.0, y - 3.0), Color(VfxArcane.ASTRAL[(i + int(step * 10.0)) % 3] as Color, 0.55), 2)
	var player: Node2D = owner_node()
	if player != null:
		# Hilo punteado hasta el jugador
		var goal: Vector2 = to_local(player.global_position) + Vector2(0.0, -8.0)
		var n: int = int(goal.length() / 9.0)
		for i: int in range(1, n):
			ArcaneInk.dot(self, Vector2(0.0, -12.0).lerp(goal, (float(i) + fposmod(step * 2.0, 1.0)) / float(n)), 2.0, Color(VfxArcane.GOLD, 0.65))
