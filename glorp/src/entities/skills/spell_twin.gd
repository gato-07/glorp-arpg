class_name SpellTwin
extends SkillEntity
## Proyección del Espíritu: silueta que repite, medio segundo después y más floja, las próximas habilidades
## de ataque del jugador. Con maestría la última sale con toda su fuerza.

const GROUP: String = "spell_twins"
const DELAY: float = 0.5
const SIDE: float = 17.0
## Solo golpes directos: ni culminantes, ni movimiento, ni aparatos de los que solo cabe uno.
const COPIES: Array[String] = [
	"cleric_hammer", "cleric_judgment", "mage_bolt", "mage_nova", "mage_meteor", "mage_blizzard",
	"warlock_lance", "warlock_entropy", "eng_tesla", "ninja_shuriken", "orc_fissure",
]

var charges: int = 2
var share: float = 0.45
var mastered: bool = false

var _queue: Array[Dictionary] = []
var _flash: float = 0.0


func _start() -> void:
	add_to_group(GROUP)
	_follow()


func _follow() -> void:
	var player: Player = player_node()
	if player != null:
		global_position = player.global_position


## El jugador acaba de lanzar una habilidad (no una repetición).
static func note_cast(ctx: SkillContext) -> void:
	if ctx.echo or not COPIES.has(ctx.node.id):
		return
	for n: Node in ctx.player.get_tree().get_nodes_in_group(GROUP):
		if not n.is_queued_for_deletion():
			(n as SpellTwin)._copy(ctx)


func _copy(ctx: SkillContext) -> void:
	if charges <= 0:
		return
	charges -= 1
	_queue.append({"node": ctx.node, "rank": ctx.rank, "scale": ctx.scale, "power": ctx.power, "at": elapsed + DELAY, "share": 1.0 if mastered and charges == 0 else share})
	life = maxf(life, elapsed + DELAY + 0.1)


func _step(delta: float) -> void:
	_follow()
	_flash = maxf(0.0, _flash - delta)
	while not _queue.is_empty() and elapsed >= float(_queue[0]["at"]):
		_repeat(_queue.pop_front())
	if charges <= 0 and _queue.is_empty():
		life = minf(life, elapsed + 0.35)


func _repeat(q: Dictionary) -> void:
	var player: Player = player_node()
	if player == null:
		return
	var ctx := SkillContext.new()
	ctx.echo = true
	ctx.player = player
	ctx.world = world()
	ctx.node = q["node"]
	ctx.stats = GameState.computed_stats
	ctx.rank = q["rank"]
	ctx.power = q["power"]
	ctx.scale = float(q["scale"]) * float(q["share"])
	ctx.origin = global_position + _offset() + Vector2(0.0, -6.0)
	ctx.cursor = player.get_aim_point()
	ctx.aim = (ctx.cursor - ctx.origin).normalized()
	SkillCaster.cast(ctx)
	_flash = 0.3
	VfxArcane.play(self, "blink_in", global_position + _offset(), {"mastered": float(q["share"]) >= 1.0})


func _finish() -> void:
	VfxArcane.play(self, "blink_out", global_position + _offset(), {"to": Vector2(0.0, -30.0)})


func _ghost_step(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta)


func _offset() -> Vector2:
	var body: Node2D = owner_node()
	return Vector2(SIDE if body != null and bool(body.call("is_facing_left")) else -SIDE, -5.0)


func _draw() -> void:
	var body: Node2D = owner_node()
	if body == null:
		return
	var tex: Texture2D = body.call("current_texture") as Texture2D
	if tex == null:
		return
	var frame: int = int(elapsed * 20.0)
	var sz: Vector2 = tex.get_size()
	var left: bool = bool(body.call("is_facing_left"))
	var at: Vector2 = _offset() + Vector2(0.0, roundf(sin(elapsed * 4.0) * 1.5))
	ArcaneInk.ring(self, _offset() + Vector2(0.0, 5.0), 10.0, Color(VfxArcane.ASTRAL[2] as Color, 0.8), 2, 6, frame)
	var glow: Color = Color(1.6, 1.9, 2.4, 0.95) if _flash > 0.0 else Color(0.45, 1.0, 1.7, 0.62)
	# Tiras de 2 px que tiemblan: es un reflejo, no un cuerpo
	for y: int in range(0, int(sz.y), 2):
		var slip: float = 1.0 if (y / 2 + frame / 3) % 7 == 0 else 0.0
		draw_texture_rect_region(tex, Rect2(at + Vector2(-sz.x * 0.5 + slip, -sz.y + 2.0 + float(y)), Vector2(-sz.x if left else sz.x, 2.0)), Rect2(0.0, float(y), sz.x, 2.0), glow)
	# Una estrella por cada copia pendiente
	for i: int in range(charges):
		var a: float = elapsed * 2.4 + TAU * float(i) / float(maxi(1, charges))
		var p: Vector2 = at + Vector2(cos(a) * 11.0, -28.0 + sin(a) * 4.0)
		ArcaneInk.dot(self, p, 5.0, VfxArcane.INK)
		ArcaneInk.dot(self, p, 3.0, VfxArcane.GOLD if mastered and i == 0 and charges == 1 else VfxArcane.ASTRAL[0] as Color)
