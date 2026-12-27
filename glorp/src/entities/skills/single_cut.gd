class_name SingleCut
extends SkillEntity
## Corte Único: un instante de quietud y un solo tajo en línea. Reparte el daño entre los
## alcanzados. Con maestría el corte queda abierto y hiere a quien lo cruza.

const WIND: float = 0.42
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
var _next_hit: Dictionary = {}


func _start() -> void:
	life = WIND + (RIFT_TIME if mastered else 0.0) + 0.55


func _step(_delta: float) -> void:
	var player: Player = player_node()
	if player == null:
		return
	if not line_to.is_finite():
		global_position = player.global_position
		if elapsed >= WIND:
			_cut(player)
	elif mastered and elapsed < life - 0.3:
		_bleed()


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
	var struck: Array[Node2D] = touched()
	var each: float = damage * maxf(MIN_SHARE, 1.0 / float(maxi(1, struck.size())))
	for enemy: Node2D in struck:
		_next_hit[enemy.get_instance_id()] = elapsed + RIFT_EVERY
		VfxForge.play("cross", enemy.global_position + Vector2(0.0, -8.0), {"ramp": "jade", "radius": 15.0, "life": 0.36, "aim": aim})
		VfxForge.play("drops", enemy.global_position + Vector2(0.0, -8.0), {"ramp": "violet", "radius": 26.0, "amount": 8, "aim": aim})
		player.apply_leech(strike_direct(enemy, each, GameEnums.DamageType.PHYSICAL) * GameState.computed_stats.life_leech)
	SoundManager.play_sfx("single_cut", 0.03, -2.5)
	shake(5.0)
	_glow()


func _glow() -> void:
	LightField.flash(self, (global_position + line_to) * 0.5, 140.0, VfxForge.RAMPS["jade"][2] as Color, 0.22)


func _bleed() -> void:
	for enemy: Node2D in touched():
		var id: int = enemy.get_instance_id()
		if float(_next_hit.get(id, 0.0)) > elapsed:
			continue
		_next_hit[id] = elapsed + RIFT_EVERY
		VfxForge.play("spark", enemy.global_position + Vector2(0.0, -8.0), {"ramp": "jade", "radius": 10.0, "amount": 6, "life": 0.24})
		strike(enemy, damage * RIFT_SHARE, GameEnums.DamageType.PHYSICAL)


func _ghost_step(_delta: float) -> void:
	if _cut_at < 0.0 and line_to.is_finite():
		_cut_at = elapsed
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
	var t: float = maxf(0.0, elapsed - _cut_at)
	var n: int = maxi(8, int(b.length() / 2.0))
	var side: Vector2 = b.normalized().orthogonal()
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
