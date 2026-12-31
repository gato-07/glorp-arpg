class_name DawnBell
extends SkillEntity
## Campana del Gozo: cae, aplasta y tañe. Cada tañido abre una onda que daña al pasar.
## Con maestría da un tañido más, el más fuerte. Cada tañido cura y da daño blanco al jugador y a los
## aliados cercanos; en los demás equipos, el fantasma se lo da a su propio jugador.

const FALL: float = 0.55
const EVERY: float = 0.60
const SPEED: float = 190.0
const CRUSH_RADIUS: float = 32.0
const TOLL_SHARE: float = 0.55
const HEIGHT: float = 230.0
const BUFF_ID: String = "bell_joy"
const BUFF_TIME: float = 6.0
## Media anchura de cada hilera de 1 px, de la corona al borde.
const SHAPE: Array[int] = [2, 3, 3, 2, 5, 7, 8, 9, 9, 10, 10, 10, 11, 11, 11, 12, 12, 12, 13, 13, 14, 15, 16, 18, 19, 19]

static var _ally_ready_ms: int = 0

var damage: float = 40.0
var radius: float = 105.0
var stun: float = 0.4
var tolls: int = 3
var mastered: bool = false
## Por tañido: parte de la Vida máxima que cura y bono de daño blanco (los ajenos, con tope en SkillGhosts).
var mend: float = 0.0
var boon: float = 0.0

var _landed: bool = false
var _rung: int = 0
var _hit: Array[Dictionary] = []


func _start() -> void:
	life = FALL + float(tolls - 1) * EVERY + radius / SPEED + 0.35
	UnderPaint.attach(self)


func toll_time(i: int) -> float:
	return FALL + 0.12 + float(i) * EVERY


## Radio de la onda i ahora mismo (menor que 0: aún no ha sonado).
func front(i: int) -> float:
	return (elapsed - toll_time(i)) * SPEED


func _step(_delta: float) -> void:
	if not _landed and elapsed >= FALL:
		_land()
	while _rung < tolls and elapsed >= toll_time(_rung):
		_toll()
	for i: int in range(_rung):
		var r: float = front(i)
		if r > radius + SPEED * 0.05:
			continue
		for enemy: Node2D in enemies_around(global_position, minf(r, radius)):
			var id: int = enemy.get_instance_id()
			if _hit[i].has(id):
				continue
			_hit[i][id] = true
			(enemy.get("status") as StatusEffects).apply_freeze(stun)
			VfxArcane.play(self, "bolt_hit", enemy.global_position + Vector2(0.0, -8.0), {"colors": VfxArcane.HOLY})
			strike(enemy, damage * TOLL_SHARE * (1.8 if i == 3 else 1.0), GameEnums.DamageType.WHITE_MAGIC)


func _land() -> void:
	_landed = true
	Scenery.area(global_position, CRUSH_RADIUS)
	for enemy: Node2D in enemies_around(global_position, CRUSH_RADIUS):
		strike_direct(enemy, damage, GameEnums.DamageType.WHITE_MAGIC)
	VfxArcane.play(self, "hammer_hit", global_position, {"radius": 46.0, "mastered": mastered})
	VfxForge.play("dust", global_position, {"ramp": "dust", "radius": 44.0, "amount": 14, "life": 0.5, "ground": true})
	SoundManager.play_sfx("sk_bell_land", 0.05, -4.0)
	LightField.flash(self, global_position, 130.0, VfxArcane.HOLY[1], 0.35)


func _toll() -> void:
	_rung += 1
	_hit.append({})
	_bless()
	# El cuarto, el de la maestría, suena más grave y más fuerte
	SoundManager.play_sfx("sk_bell_toll", 0.02, -3.0 if _rung < 4 else -1.5, 1.0 if _rung < 4 else 0.84)
	shake(3.4 if _rung < 4 else 5.5)
	LightField.flash(self, global_position + Vector2(0.0, -20.0), 110.0, VfxArcane.HOLY[0], 0.28)


func _ghost_step(_delta: float) -> void:
	if not _landed and elapsed >= FALL:
		_landed = true
		LightField.flash(self, global_position, 130.0, VfxArcane.HOLY[1], 0.35)
	while _rung < tolls and elapsed >= toll_time(_rung):
		_rung += 1
		LightField.flash(self, global_position + Vector2(0.0, -20.0), 110.0, VfxArcane.HOLY[0], 0.28)
		var now: int = Time.get_ticks_msec()
		# Uno ya pasado (se acaba de entrar) no cuenta, y varias campanas a la vez no se suman
		if elapsed - toll_time(_rung - 1) < 0.3 and now >= _ally_ready_ms and _bless():
			_ally_ready_ms = now + int(EVERY * 900.0)


## Lo que un tañido da al jugador de este equipo si está cerca. La cura comparte el tope por segundo.
func _bless() -> bool:
	var me: Player = player_node()
	if me == null or me.is_down() or me.global_position.distance_to(global_position) > radius:
		return false
	var healed: float = me.apply_leech(GameState.computed_stats.max_hp * mend)
	if healed >= 1.0:
		EventBus.floating_text_requested.emit(me.global_position + Vector2(0.0, -20.0), "+%d" % int(healed), Color("#7CFF9E"))
	GameState.buffs.mark(BUFF_ID, boon, BUFF_TIME, "Campana del Gozo", "skill_cleric_bell")
	VfxArcane.play(me, "ward_pop", me.global_position + Vector2(0.0, -10.0), {"follow": me})
	return true


func draw_under(ci: CanvasItem) -> void:
	var frame: int = int(elapsed * 20.0)
	if elapsed < FALL:
		var k: float = elapsed / FALL
		ArcaneInk.disc(ci, Vector2.ZERO, CRUSH_RADIUS * (0.4 + 0.6 * k), Color(VfxArcane.HOLY[2] as Color, 0.40))
		ArcaneInk.ring(ci, Vector2.ZERO, CRUSH_RADIUS, VfxArcane.HOLY[0] as Color, 2, 10, frame)
		ArcaneInk.ring(ci, Vector2.ZERO, radius * (1.0 - 0.6 * k), Color(VfxArcane.HOLY[1] as Color, 0.5), 2, 16, -frame)
		return
	var fade: float = snappedf(clampf((life - elapsed) / 0.35, 0.0, 1.0), 0.25)
	ArcaneInk.disc(ci, Vector2.ZERO, 40.0, Color(VfxArcane.HOLY[2] as Color, 0.35 * fade))
	for i: int in range(6):
		var d := Vector2.from_angle(TAU * float(i) / 6.0 + 0.3)
		ArcaneInk.crack(ci, Vector2.ZERO, Vector2(d.x, d.y * ArcaneInk.SQ) * 44.0, Color(VfxArcane.INK, 0.8 * fade), 4.0, i, 2)
	for i: int in range(_rung):
		var r: float = front(i)
		if r < 2.0 or r > radius:
			continue
		var a: float = snappedf(clampf((radius - r) / radius * 2.0, 0.25, 1.0), 0.25)
		var main: Color = VfxArcane.GLASS[(i + 3) % 4] as Color
		ArcaneInk.ring(ci, Vector2.ZERO, r, Color(VfxArcane.HOLY[0] as Color, a), 4 if i == 3 else 3)
		ArcaneInk.ring(ci, Vector2.ZERO, maxf(2.0, r - 5.0), Color(main, a), 2, 18, frame)
		ArcaneInk.ring(ci, Vector2.ZERO, maxf(2.0, r - 12.0), Color(VfxArcane.HOLY[2] as Color, a * 0.6), 2, 12, -frame)


func _draw() -> void:
	var fade: float = snappedf(clampf((life - elapsed) / 0.35, 0.0, 1.0), 0.25)
	var up: float = 0.0
	var swing: float = 0.0
	if elapsed < FALL:
		up = HEIGHT * (1.0 - pow(elapsed / FALL, 2.4))
		# Estela de luz por la que cae
		var w: float = 13.0
		draw_rect(Rect2(-w, -up - 330.0, w * 2.0, 306.0), Color(VfxArcane.HOLY[1] as Color, 0.20))
		draw_rect(Rect2(-5.0, -up - 330.0, 10.0, 306.0), Color(VfxArcane.HOLY[0] as Color, 0.40))
	else:
		# Se alza un palmo y se balancea con cada tañido
		up = roundf(10.0 * smoothstep(0.0, 0.2, elapsed - FALL))
		if _rung > 0:
			var since: float = elapsed - toll_time(_rung - 1)
			swing = sin(since * 13.0) * 0.42 * exp(-since * 2.6) * (1.0 if _rung % 2 == 0 else -1.0)
	VfxForge.shadow(self, Vector2.ZERO, 16.0, 0.40 * fade * clampf(1.2 - up / HEIGHT, 0.2, 1.0))
	_bell(Vector2(0.0, -roundf(up)), swing, fade)


func _bell(base: Vector2, swing: float, alpha: float) -> void:
	var rows: int = SHAPE.size()
	# El badajo asoma por debajo, retrasado respecto al balanceo
	var tongue: Vector2 = base + Vector2(roundf(-swing * 26.0), 1.0)
	VfxForge.px(self, tongue + Vector2(-3.0, -3.0), 6.0, 6.0, Color(VfxArcane.INK, alpha))
	VfxForge.px(self, tongue + Vector2(-2.0, -2.0), 4.0, 4.0, Color("#8a5a1e", alpha))
	for i: int in range(rows):
		var half: float = float(SHAPE[i])
		var x: float = roundf(-swing * float(i)) # cizalla: pivota en la corona
		var y: float = base.y - float(rows - i)
		var p := Vector2(base.x + x, y)
		VfxForge.px(self, p + Vector2(-half - 1.0, 0.0), half * 2.0 + 2.0, 1.0, Color(VfxArcane.INK, alpha))
		var band: bool = i == 6 or i == 19 or i == 20
		VfxForge.px(self, p + Vector2(-half, 0.0), half * 2.0, 1.0, Color("#8a5a1e" if band else "#e0a93a", alpha))
		VfxForge.px(self, p + Vector2(-half + 1.0, 0.0), roundf(half * 0.9), 1.0, Color("#e0a93a" if band else "#ffe27a", alpha))
		VfxForge.px(self, p + Vector2(roundf(-half * 0.6), 0.0), maxf(1.0, roundf(half * 0.28)), 1.0, Color("#fffbe0", alpha))
		VfxForge.px(self, p + Vector2(roundf(half * 0.55), 0.0), half - roundf(half * 0.55), 1.0, Color("#5a3a1a" if band else "#a8742a", alpha))
	# Sol grabado en la panza; con maestría, de vidriera
	var mid := base + Vector2(roundf(-swing * 13.0), -13.0)
	var ink: Color = VfxArcane.GLASS[1] as Color if mastered else Color("#8a5a1e")
	for d: Vector2 in [Vector2(-4, 0), Vector2(3, 0), Vector2(0, -4), Vector2(0, 3), Vector2(-3, -3), Vector2(2, -3), Vector2(-3, 2), Vector2(2, 2)]:
		VfxForge.px(self, mid + d, 1.0, 1.0, Color(ink, alpha))
	VfxForge.px(self, mid + Vector2(-1.0, -1.0), 2.0, 2.0, Color(ink, alpha))
	VfxForge.px(self, base + Vector2(-2.0, -float(rows) - 4.0), 4.0, 4.0, Color(VfxArcane.INK, alpha))
	VfxForge.px(self, base + Vector2(-1.0, -float(rows) - 3.0), 2.0, 2.0, Color("#ffe27a", alpha))
