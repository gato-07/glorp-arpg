class_name SingleCut
extends SkillEntity
## Corte Dimensional: un instante de quietud y un solo tajo en línea. Los alcanzados quedan
## paralizados y, tras HOLD, se les abren las heridas a la vez: ahí se reparte el daño.
## Con maestría el corte queda abierto y hiere a quien lo cruza.

const WIND: float = 0.42
## Silencio entre el tajo y las heridas.
const HOLD: float = 0.8
const LENGTH: float = 170.0
const WIDTH: float = 13.0
const MIN_SHARE: float = 0.35
const RIFT_TIME: float = 2.0
const RIFT_EVERY: float = 0.5
const RIFT_SHARE: float = 0.12

var damage: float = 120.0
var mastered: bool = false
## Final del tajo en el mundo. INF = aún no ha cortado.
var line_to: Vector2 = Vector2.INF

var _cut_at: float = -1.0
var _aim: Vector2 = Vector2.RIGHT
## Alcanzados que aún no han recibido su herida, y cuánto le toca a cada uno.
var _doomed: Array = []
var _share: float = 0.0
var _open: bool = false
var _next_hit: Dictionary = {}


func _start() -> void:
	life = WIND + HOLD + (RIFT_TIME if mastered else 0.0) + 0.55


func _step(_delta: float) -> void:
	var player: Player = player_node()
	if player == null:
		return
	if not line_to.is_finite():
		global_position = player.global_position
		if elapsed >= WIND:
			_cut(player)
	elif not _open:
		if elapsed - _cut_at >= HOLD:
			_open = true
			for enemy: Variant in _doomed:
				if SkillContext.is_alive(enemy):
					_next_hit[enemy.get_instance_id()] = elapsed + RIFT_EVERY
			_open_wounds(get_tree(), _doomed, _share, _aim)
			SoundManager.play_sfx("sk_onecut_wounds", 0.03, -3.0)
			shake(5.0)
			_glow()
	elif mastered and elapsed < life - 0.3:
		_bleed()


## Si desaparece antes de tiempo (muerte, reinicio del árbol), las heridas se abren igual.
func _exit_tree() -> void:
	if not _open and not _doomed.is_empty():
		_open_wounds.call_deferred(get_tree(), _doomed, _share, _aim)


func light_shape() -> Array:
	if not line_to.is_finite():
		return [Vector2.ZERO, Vector2.ZERO, clampf(elapsed / WIND, 0.0, 1.0)]
	return [Vector2.ZERO, line_to - global_position, clampf((life - elapsed) / 0.4, 0.0, 1.0)]


func touched() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for enemy: Node2D in enemies_around((global_position + line_to) * 0.5, LENGTH * 0.5 + WIDTH):
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, global_position, line_to)
		if c.distance_to(enemy.global_position) <= WIDTH + (SkillContext.BOSS_PAD if enemy.is_in_group("boss") else SkillContext.PAD):
			out.append(enemy)
	return out


func _cut(player: Player) -> void:
	var aim: Vector2 = (player.get_aim_point() - global_position - Vector2(0.0, -8.0)).normalized()
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	line_to = player.last_walkable_between(global_position, global_position + aim * LENGTH)
	if line_to.distance_to(global_position) < 24.0:
		line_to = global_position + aim * 24.0
	_cut_at = elapsed
	_aim = aim
	_doomed = touched()
	Scenery.line(global_position, line_to, WIDTH)
	_share = damage * maxf(MIN_SHARE, 1.0 / float(maxi(1, _doomed.size())))
	for enemy: Node2D in _doomed:
		# Un pelo más que la espera: nadie se mueve antes de su herida. Los jefes solo se frenan.
		(enemy.get("status") as StatusEffects).apply_freeze(HOLD + 0.05)
	SoundManager.play_sfx("single_cut", 0.03, -2.5)


## Todas las heridas en el mismo instante. No depende del nodo del corte, que puede haberse ido.
static func _open_wounds(tree: SceneTree, struck: Array, each: float, aim: Vector2) -> void:
	var player: Player = tree.get_first_node_in_group("player") as Player
	var stats: ComputedStats = GameState.computed_stats
	var dealt: float = 0.0
	for enemy: Variant in struck:
		if not SkillContext.is_alive(enemy):
			continue
		var at: Vector2 = (enemy as Node2D).global_position + Vector2(0.0, -8.0)
		VfxForge.play("cross", at, {"ramp": "jade", "radius": 15.0, "life": 0.36, "aim": aim})
		VfxForge.play("drops", at, {"ramp": "violet", "radius": 26.0, "amount": 8, "aim": aim})
		var crit: bool = randf() < stats.crit_chance
		dealt += float((enemy as Node2D).call("take_damage", each * (stats.crit_multiplier if crit else 1.0), GameEnums.DamageType.PHYSICAL, crit))
	if player != null:
		player.apply_leech(dealt * stats.life_leech)


func _glow() -> void:
	LightField.flash(self, (global_position + line_to) * 0.5, 140.0, VfxForge.RAMPS["jade"][2] as Color, 0.22)


func _bleed() -> void:
	var bitten: bool = false
	for enemy: Node2D in touched():
		var id: int = enemy.get_instance_id()
		if float(_next_hit.get(id, 0.0)) > elapsed:
			continue
		_next_hit[id] = elapsed + RIFT_EVERY
		VfxForge.play("spark", enemy.global_position + Vector2(0.0, -8.0), {"ramp": "jade", "radius": 10.0, "amount": 6, "life": 0.24})
		strike(enemy, damage * RIFT_SHARE, GameEnums.DamageType.PHYSICAL)
		bitten = true
	if bitten:
		SoundManager.play_sfx("sk_onecut_rift", 0.10, -9.0)


func _ghost_step(_delta: float) -> void:
	if _cut_at < 0.0 and line_to.is_finite():
		_cut_at = elapsed
	elif _cut_at >= 0.0 and not _open and elapsed - _cut_at >= HOLD:
		_open = true
		_glow()


func _draw() -> void:
	var frame: int = int(elapsed * 24.0)
	var mid := Vector2(0.0, -8.0)
	if not line_to.is_finite():
		# Quietud: la luz se recoge en la vaina
		var k: float = clampf(elapsed / WIND, 0.0, 1.0)
		VfxForge.ring(self, Vector2.ZERO, 34.0 * (1.0 - k) + 5.0, 2.0, Color("#48e59b", 0.8), 2, frame)
		if k > 0.75:
			VfxForge.star(self, mid + Vector2(-6.0, 3.0), 9.0 * (k - 0.75) * 4.0, VfxForge.RAMPS["jade"])
		return
	var b: Vector2 = line_to - global_position
	var t: float = elapsed - _cut_at - HOLD
	var n: int = maxi(8, int(b.length() / 2.0))
	var side: Vector2 = b.normalized().orthogonal()
	if t < 0.0:
		# El corte ya está hecho: una línea finísima y un destello que la recorre
		var run: float = clampf((t + HOLD) / 0.06, 0.0, 1.0)
		var thin: float = 3.0 if run < 1.0 else 1.0
		VfxForge.line(self, mid, mid + b * run, thin + 2.0, Color("#1a6b4a"))
		VfxForge.line(self, mid, mid + b * run, thin, Color.WHITE)
		var glint: float = (t + HOLD) / 0.30
		if glint < 1.0:
			VfxForge.star(self, mid + b * glint, 8.0 * (1.0 - glint) + 2.0, VfxForge.RAMPS["jade"])
		elif t > -0.12: # la hoja entra en la vaina
			VfxForge.star(self, mid, 7.0, VfxForge.RAMPS["jade"])
		return
	if t < 0.42:
		# Lente enorme: blanca, luego jade, y se afila hasta desaparecer
		var q: float = t / 0.42
		var thick: float = 15.0 * pow(1.0 - q, 1.6)
		for i: int in range(n + 1):
			var u: float = float(i) / float(n)
			if u > t / 0.05:
				break
			var w: float = roundf(thick * sin(clampf(u * 1.05, 0.0, 1.0) * PI * 0.94 + 0.12))
			var p: Vector2 = mid + b * u
			if w < 1.0:
				continue
			VfxForge.px(self, p - side * (w * 0.5 + 2.0) - Vector2.ONE * 1.5, 3.0, 3.0, Color("#1a6b4a"))
			VfxForge.px(self, p + side * (w * 0.5 + 2.0) - Vector2.ONE * 1.5, 3.0, 3.0, Color("#43207a"))
			for k: int in range(int(w)):
				var off: float = float(k) - w * 0.5
				VfxForge.px(self, p + side * off - Vector2.ONE, 2.0, 2.0, Color.WHITE if absf(off) < w * 0.32 or q < 0.12 else Color("#48e59b"))
		for i: int in range(14):
			var u: float = VfxForge.rnd(3, i)
			VfxForge.px(self, mid + b * u + side * (VfxForge.rnd(5, i) - 0.5) * 60.0 * q, 3.0 if q < 0.5 else 1.0, 1.0, Color("#e0ffec"))
	if t < 0.30:
		return
	# La herida: línea de tinta que tiembla; abierta, con luz dentro
	var left: float = clampf((life - elapsed) / 0.35, 0.0, 1.0)
	for i: int in range(0, n, 3):
		if VfxForge.rnd(11, i) > left:
			continue
		var u: float = float(i) / float(n)
		var p: Vector2 = mid + b * u + side * roundf((VfxForge.rnd(frame / 3, i) - 0.5) * 2.0)
		var w: float = roundf((5.0 if mastered else 3.0) * sin(u * PI)) + 1.0
		VfxForge.px(self, p - Vector2(3.0, w * 0.5), 6.0, w, VfxForge.INK)
		if mastered and w > 3.0:
			VfxForge.px(self, p - Vector2(2.0, 1.0), 5.0, 2.0, Color("#48e59b") if (i / 3 + frame / 2) % 4 != 0 else Color("#e0ffec"))
