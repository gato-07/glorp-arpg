class_name FirearmFx
extends Node2D
## Pólvora: fogonazo, casquillo y chispas de las armas de fuego, y el dibujo de balas, virotes y
## kunais en vuelo. Lo crea el propio proyectil, así que un compañero lo ve sin mensajes aparte.

## Dibujos que se pintan aquí en vez de con una textura.
const SHOTS: Array[String] = ["proj_bullet", "proj_slug", "proj_pellet", "proj_cannonball", "proj_bolt", "proj_kunai"]
## [estela, cuerpo, brillo] por tipo de daño: metal teñido, nunca un halo.
const TINTS: Dictionary = {
	GameEnums.DamageType.PHYSICAL: [Color("#c8742c"), Color("#f2c14b"), Color("#fff6cf")],
	GameEnums.DamageType.WHITE_MAGIC: [Color("#c9a13a"), Color("#fff1a4"), Color("#ffffff")],
	GameEnums.DamageType.DARK_MAGIC: [Color("#6a2bb0"), Color("#c58bff"), Color("#f6e6ff")],
	GameEnums.DamageType.BIZARRE_TECH: [Color("#1b8f9c"), Color("#5ef4ea"), Color("#e8fffc")],
}
const INK: Color = Color("#17141f")
const BRASS: Color = Color("#e0a53c")
const SMOKE: Color = Color("#8b8794")
const LIFE: Dictionary = {"muzzle": 0.13, "casing": 0.55, "spark": 0.20, "boom": 0.34}
## Efectos vivos como mucho: una sala entera a tiros no debe pesar.
const MAX_ALIVE: int = 40
## Los perdigones de un mismo disparo comparten fogonazo.
const SAME_SHOT_MS: int = 40
const SAME_SHOT_PX: float = 14.0

static var _alive: int = 0
static var _last_ms: int = -1000
static var _last_at: Vector2 = Vector2.INF

var kind: String = "spark"
var dir: Vector2 = Vector2.RIGHT
var heavy: bool = false
var tint: Array = TINTS[0]
## Firma del arma que dispara; null = una habilidad o una torreta.
var flair: WeaponFlair = null
var elapsed: float = 0.0
var _salt: int = 0


static func draws(sprite_id: String) -> bool:
	return SHOTS.has(sprite_id)


static func _tint(damage_type: int) -> Array:
	return TINTS.get(damage_type, TINTS[GameEnums.DamageType.PHYSICAL])


static func _spawn(parent: Node, p_kind: String, at: Vector2, p_dir: Vector2, p_heavy: bool, damage_type: int, p_flair: WeaponFlair = null) -> void:
	if parent == null or _alive >= MAX_ALIVE:
		return
	var fx := FirearmFx.new()
	fx.kind = p_kind
	fx.dir = p_dir
	fx.heavy = p_heavy
	fx.flair = p_flair
	fx.tint = _tint(damage_type) if p_flair == null else p_flair.ink
	fx._salt = randi() & 0xFFFF
	fx.z_index = 23
	fx.position = (parent as Node2D).to_local(at) if parent is Node2D else at
	_alive += 1
	parent.add_child(fx)


static func muzzle(parent: Node, at: Vector2, p_dir: Vector2, sprite_id: String, damage_type: int, f: WeaponFlair = null) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_ms < SAME_SHOT_MS and at.distance_to(_last_at) < SAME_SHOT_PX:
		return
	_last_ms = now
	_last_at = at
	LightField.flash(parent, at, 58.0 if sprite_id == "proj_bullet" else 82.0, (_tint(damage_type) if f == null else f.ink)[1] as Color, 0.10)
	if f != null and f.matter != "spark":
		f.scatter(at + p_dir * 8.0, 2 if sprite_id == "proj_bullet" else 4, 90.0, p_dir)
	FxParticles.burst("spark", at + p_dir * 8.0, 2 if sprite_id == "proj_bullet" else 5, FxParticles.HOT, 110.0, p_dir)
	FxParticles.burst("smoke", at + p_dir * 9.0, 1 if sprite_id == "proj_bullet" else 3, FxParticles.SMOKE, 40.0, p_dir)
	# El cañón dibujado va algo más alto que la trayectoria
	_spawn(parent, "muzzle", at + Vector2(0.0, -4.0) + p_dir * 3.0, p_dir, sprite_id != "proj_bullet", damage_type, f)
	if sprite_id != "proj_cannonball":
		_spawn(parent, "casing", at - p_dir * 9.0, Vector2(-1.0 if p_dir.x >= 0.0 else 1.0, 0.0), sprite_id == "proj_pellet", damage_type, f)


static func impact(parent: Node, at: Vector2, p_dir: Vector2, sprite_id: String, damage_type: int, f: WeaponFlair = null, crit: bool = false) -> void:
	var ball: bool = sprite_id == "proj_cannonball"
	_spawn(parent, "boom" if ball else "spark", at, p_dir, sprite_id == "proj_slug" or crit, damage_type, f)
	LightField.flash(parent, at, 118.0 if ball else (44.0 if crit else 30.0), Color((_tint(damage_type) if f == null else f.ink)[1] as Color, 1.0 if ball else 0.5), 0.34 if ball else 0.10)
	if ball:
		FxParticles.burst("ember", at, 9, FxParticles.HOT, 110.0)
		FxParticles.burst("spark", at, 9, FxParticles.HOT, 150.0)
		FxParticles.burst("smoke", at, 6, FxParticles.SMOKE, 70.0)
		SoundManager.play_sfx("shot_blast", 0.08, -9.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_alive -= 1


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= float(LIFE[kind]):
		queue_free()
	else:
		queue_redraw()


# Número 0..1 estable para la pieza i de este efecto.
func _rnd(i: int) -> float:
	return float(hash([_salt, i]) & 0xFFFF) / 65535.0


func _px(p: Vector2, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2((p - Vector2(w, h) * 0.5).round(), Vector2(w, h)), col)


func _draw() -> void:
	var u: float = clampf(elapsed / float(LIFE[kind]), 0.0, 1.0)
	match kind:
		"muzzle":
			_draw_muzzle(u)
		"casing":
			# Salta hacia atrás, rebota una vez y se queda en el suelo
			var x: float = dir.x * (3.0 + 15.0 * minf(1.0, u * 1.35))
			var hop: float = sin(minf(1.0, u * 1.8) * PI) * 11.0 if u < 0.55 else sin((u - 0.55) / 0.45 * PI) * 3.0
			var fall: float = 9.0 * minf(1.0, u * 1.8)
			var flat: bool = u > 0.55 or int(u * 16.0) % 2 == 0
			var col := Color(Color("#b83a35") if heavy else (BRASS if flair == null else BRASS.lerp(flair.fleck[1], 0.35)), 1.0 if u < 0.8 else (1.0 - u) * 5.0)
			_px(Vector2(x, fall - hop), 3.0 if flat else 2.0, 2.0 if flat else 3.0, col)
		"spark":
			var n: int = 6 if heavy else 4
			for i: int in range(n):
				var a: float = (-dir).angle() + lerpf(-1.25, 1.25, _rnd(i))
				var far: float = (6.0 + 9.0 * _rnd(i + 20)) * sqrt(u)
				var p: Vector2 = Vector2.from_angle(a) * far + Vector2(0.0, 5.0 * u * u)
				_px(p, 2.0 if u < 0.5 else 1.0, 1.0, tint[2 if u < 0.35 else 1])
			if u < 0.4:
				_px(Vector2.ZERO, 4.0, 1.0, tint[2])
				_px(Vector2.ZERO, 1.0, 4.0, tint[2])
			if flair != null:
				for i: int in range(mini(flair.motes, 5)):
					var way: Vector2 = (-dir).rotated(lerpf(-1.3, 1.3, _rnd(i + 40)))
					FlairArt.fleck(self, flair, way * (3.0 + 5.0 * _rnd(i + 50)), Vector2.ZERO, way, u, i, _rnd(i + 60), 1.0)
			_px(-dir * 4.0 * u + Vector2(0.0, -5.0 * u), 3.0, 3.0, Color(SMOKE, 0.55 * (1.0 - u)))
		"boom":
			_draw_boom(u)


# Lengua de fuego en punta de flecha, dos fotogramas, y una voluta de humo.
func _draw_muzzle(u: float) -> void:
	var side: Vector2 = dir.orthogonal()
	var size: float = 1.45 if heavy else 1.0
	if u < 0.6 and flair != null and flair.muzzle != "tongue":
		_draw_flash((13.0 if u < 0.3 else 8.0) * size, size, side)
	elif u < 0.6:
		var reach: float = (13.0 if u < 0.3 else 8.0) * size
		draw_colored_polygon(PackedVector2Array([side * 3.5 * size, dir * reach, -side * 3.5 * size, -dir * 2.0]), tint[0])
		draw_colored_polygon(PackedVector2Array([side * 2.0 * size, dir * reach * 0.72, -side * 2.0 * size, -dir]), tint[1])
		_px(dir * 2.0, 3.0, 3.0, tint[2])
		for s: float in [-1.0, 1.0]:
			_px((dir * 0.55 + side * s).normalized() * reach * 0.62, 2.0, 2.0, tint[1])
	for i: int in range(3 if heavy else 2):
		var p: Vector2 = dir * (4.0 + 10.0 * u + 3.0 * float(i)) + Vector2(0.0, -6.0 * u - float(i))
		_px(p, 3.0, 3.0, Color(SMOKE, 0.5 * (1.0 - u)))


# Otras bocas: estrella de pedernal, horquilla, corola, aro de bobina o abanico de trabuco.
func _draw_flash(reach: float, size: float, side: Vector2) -> void:
	match flair.muzzle:
		"star":
			for i: int in range(5):
				var way: Vector2 = dir.rotated((float(i) - 2.0) * 0.62)
				var far: float = reach * (1.0 if i == 2 else (0.80 if i % 2 == 0 else 0.55))
				_tongue(way, far, 2.4 * size, tint[1 if i % 2 == 0 else 0])
		"fork":
			# Freno de boca: una aguja al frente y dos llamas a los lados
			_tongue(dir, reach * 1.25, 1.8 * size, tint[1])
			for s: float in [-1.0, 1.0]:
				_tongue((dir * 0.25 + side * s).normalized(), reach * 0.62, 1.8 * size, tint[0])
		"flower":
			for i: int in range(5):
				var way: Vector2 = dir.rotated((float(i) - 2.0) * 0.75)
				draw_circle((dir * 4.0 + way * reach * 0.52).round(), 3.0 * size, tint[0])
				draw_circle((dir * 4.0 + way * reach * 0.50).round(), 1.8 * size, tint[1])
		"ring":
			_tongue(dir, reach * 0.8, 2.2 * size, tint[1])
			for i: int in range(14):
				var a: float = TAU * float(i) / 14.0
				_px(dir * (reach * 0.55 + sin(a) * 2.0) + side * cos(a) * reach * 0.55, 1.0, 1.0, tint[2 if i % 2 == 0 else 1])
		"burst":
			for i: int in range(6):
				var way: Vector2 = dir.rotated(lerpf(-0.62, 0.62, float(i) / 5.0))
				_tongue(way, reach * (0.75 + 0.45 * _rnd(i + 70)), 2.2 * size, tint[i % 2])
			if flair.matter == "arc":
				for i: int in range(2):
					var way: Vector2 = dir.rotated(lerpf(-0.7, 0.7, float(i)))
					FlairArt.zigzag(self, way * 5.0, way * reach * 1.4, 4.0, _salt + i, tint[1], tint[2])
	_px(dir * 2.0, 3.0, 3.0, tint[2])


func _tongue(way: Vector2, far: float, half: float, col: Color) -> void:
	var side: Vector2 = way.orthogonal()
	draw_colored_polygon(PackedVector2Array([side * half, way * far, -side * half, -way * 2.0]), col)


# Metralla y polvo rasante: una rotura, no una esfera.
func _draw_boom(u: float) -> void:
	for i: int in range(12):
		var a: float = TAU * float(i) / 12.0 + _rnd(i) * 0.5
		var far: float = (12.0 + 22.0 * _rnd(i + 30)) * sqrt(u)
		var p := Vector2(cos(a) * far, sin(a) * far * 0.62 - sin(u * PI) * 7.0)
		if i % 3 == 0:
			_px(p, 3.0, 3.0, INK)
		else:
			_px(p, 3.0 if u < 0.4 else 2.0, 2.0, Color(tint[2 if u < 0.25 else (1 if u < 0.6 else 0)] as Color, 1.0 - u * u))
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0 + 0.3
		_px(Vector2(cos(a) * 30.0 * sqrt(u), sin(a) * 15.0 * sqrt(u) + 3.0), 5.0, 4.0, Color(SMOKE, 0.5 * (1.0 - u)))
	if u < 0.22:
		draw_colored_polygon(PackedVector2Array([Vector2(-15, 0), Vector2(-4, -4), Vector2(0, -14), Vector2(4, -4), Vector2(15, 0), Vector2(4, 4), Vector2(0, 11), Vector2(-4, 4)]), tint[2])


## Proyectil en vuelo, mirando a +X (el nodo ya está girado). flown acorta la estela al salir.
static func draw_shot(ci: CanvasItem, sprite_id: String, damage_type: int, flown: float, time: float, f: WeaponFlair = null) -> void:
	var t: Array = _tint(damage_type)
	var more: float = 1.0 # largo de la estela
	if f != null:
		t = f.ink
		more = f.reach * (0.9 + float(f.grain % 5) * 0.06)
	match sprite_id:
		"proj_bullet":
			_streak(ci, minf(flown, 15.0 * more), 1.0, t)
			ci.draw_rect(Rect2(-3.0, -1.5, 6.0, 3.0), t[1])
			ci.draw_rect(Rect2(1.0, -0.5, 3.0, 1.0), t[2])
		"proj_slug":
			_streak(ci, minf(flown, 30.0 * more), 1.0, t)
			ci.draw_rect(Rect2(-5.0, -1.5, 9.0, 3.0), t[1])
			ci.draw_rect(Rect2(4.0, -0.5, 2.0, 1.0), t[2])
			ci.draw_rect(Rect2(-1.0, -0.5, 5.0, 1.0), t[2])
		"proj_pellet":
			_streak(ci, minf(flown, 8.0 * more), 1.0, t)
			ci.draw_rect(Rect2(-1.5, -1.0, 3.0, 2.0), t[1])
			ci.draw_rect(Rect2(0.5, -1.0, 1.0, 1.0), t[2])
		"proj_cannonball":
			# Hierro macizo con el borde al rojo y humo a jirones
			for i: int in range(4):
				var back: float = 7.0 + float(i) * 5.0
				if back < flown:
					ci.draw_rect(Rect2(-back - 2.0, roundf(sin(time * 30.0 + float(i) * 2.0) * 2.0) - 2.0, 4.0, 4.0), Color(SMOKE, 0.5 - 0.1 * float(i)))
			ci.draw_circle(Vector2.ZERO, 6.0, INK)
			ci.draw_circle(Vector2.ZERO, 4.6, Color("#4f5667"))
			ci.draw_rect(Rect2(-5.0, -2.0, 2.0, 4.0), t[1])
			ci.draw_rect(Rect2(0.0, -3.0, 2.0, 2.0), Color("#b4bfcc"))
		"proj_bolt":
			_streak(ci, minf(flown, 9.0 * more), 0.6, t)
			ci.draw_rect(Rect2(-8.0, -0.5, 13.0, 1.0), Color("#a8713d"))
			ci.draw_rect(Rect2(-9.0, -1.5, 3.0, 1.0), t[1])
			ci.draw_rect(Rect2(-9.0, 0.5, 3.0, 1.0), t[1])
			ci.draw_colored_polygon(PackedVector2Array([Vector2(4.0, -2.5), Vector2(9.0, 0.0), Vector2(4.0, 2.5)]), t[2])
		"proj_kunai":
			ci.draw_arc(Vector2(-8.0, 0.0), 1.6, 0.0, TAU, 8, Color("#8297aa"), 1.0)
			ci.draw_rect(Rect2(-6.5, -1.0, 5.0, 2.0), Color("#842038") if f == null else f.fleck[1])
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-2.0, -2.5), Vector2(8.0, 0.0), Vector2(-2.0, 2.5)]), Color("#8297aa"))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-1.0, -1.5), Vector2(7.0, 0.0), Vector2(-1.0, 0.0)]), Color("#f4fbff"))


static func _streak(ci: CanvasItem, length: float, alpha: float, t: Array) -> void:
	if length < 2.0:
		return
	ci.draw_rect(Rect2(-length, -0.5, length, 1.0), Color(t[0] as Color, 0.55 * alpha))
	ci.draw_rect(Rect2(-length * 0.6, -1.0, length * 0.6, 2.0), Color(t[1] as Color, 0.55 * alpha))
