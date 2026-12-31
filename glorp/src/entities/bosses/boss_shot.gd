class_name BossShot
extends BoneGear
## Disparos con vuelo propio de los últimos jefes. Como el engranaje, cada equipo mueve el suyo con
## los mismos datos y lo juzga contra su jugador.
##   glass: esquirla que rebota en los muros y en los cristales del Escorpión.
##   sting: aguijón de avispa, recto con un temblor.
##   leaf:  página suelta, recta y ondulante.
##   page:  página que sale del libro, se detiene y vuelve al mismo sitio.

const KINDS: Dictionary = {
	"glass": {"sprite": "proj_glass", "radius": 9.0, "type": GameEnums.DamageType.PHYSICAL, "tone": Color("#7ff5e2"), "life": 3.4},
	"sting": {"sprite": "proj_sting", "radius": 9.0, "type": GameEnums.DamageType.PHYSICAL, "tone": Color("#ffc246"), "life": 2.6},
	"leaf": {"sprite": "proj_page", "radius": 9.0, "type": GameEnums.DamageType.DARK_MAGIC, "tone": Color("#f2e6c4"), "life": 2.8},
	"page": {"sprite": "proj_page", "radius": 9.0, "type": GameEnums.DamageType.DARK_MAGIC, "tone": Color("#f2e6c4"), "life": 2.6},
}

var kind: String = "glass"

var _from: Vector2 = Vector2.ZERO
var _push: Vector2 = Vector2.ZERO
var _frames: Array[Texture2D] = []


func _ready() -> void:
	z_index = 21
	add_to_group("boss_gears")
	var row: Dictionary = KINDS[kind]
	_frames = PixelArtFactory.get_animation_frames(str(row["sprite"]), "idle")
	_from = global_position
	_push = vel
	LightSources.light_shot(self, str(row["sprite"]), int(row["type"]))


func _physics_process(delta: float) -> void:
	_age += delta
	_spark = maxf(0.0, _spark - delta)
	var before: Vector2 = global_position
	match kind:
		"glass":
			if not _fly_glass(delta):
				return
		"page":
			var u: float = clampf(_age / life, 0.0, 1.0)
			var side: Vector2 = _push.normalized().orthogonal()
			global_position = _from + _push * life / PI * sin(u * PI) + side * 20.0 * sin(u * TAU)
		_:
			var side: Vector2 = _push.normalized().orthogonal()
			var sway: float = 9.0 if kind == "leaf" else 3.0
			global_position = _from + _push * _age + side * sway * sin(_age * (5.0 if kind == "leaf" else 22.0))
	if delta > 0.0:
		vel = (global_position - before) / delta if kind != "glass" else vel
	if kind != "glass" and _blocked(global_position) and _age > 0.1:
		_shatter()
		return
	_trail.append(global_position)
	if _trail.size() > 6:
		_trail.remove_at(0)
	var player: Node2D = Targets.local(get_tree())
	if player != null and player.global_position.distance_to(global_position) <= float(KINDS[kind]["radius"]):
		HazardLayer.hurt(player, damage, int(KINDS[kind]["type"]))
		_shatter()
		return
	if _age >= life:
		_shatter()
		return
	queue_redraw()


func _fly_glass(delta: float) -> bool:
	var step: Vector2 = vel * delta
	var ahead: Vector2 = vel.normalized() * 5.0
	var hit: Dictionary = BossWall.strike(get_tree(), global_position, global_position + step + ahead)
	if not hit.is_empty():
		vel = vel.bounce(hit["normal"] as Vector2)
		(hit["wall"] as BossWall).ping()
		return _bounce()
	var hit_x: bool = _blocked(global_position + Vector2(step.x + ahead.x, 0.0))
	var hit_y: bool = _blocked(global_position + Vector2(0.0, step.y + ahead.y))
	if not hit_x and not hit_y and _blocked(global_position + step + ahead):
		hit_x = true
		hit_y = true
	if hit_x or hit_y:
		vel = Vector2(-vel.x if hit_x else vel.x, -vel.y if hit_y else vel.y)
		return _bounce()
	global_position += step
	return true


func _bounce() -> bool:
	bounces -= 1
	_spark = 0.14
	FxParticles.burst("spark", global_position, 3, [Color.WHITE, Color("#8ff5e6"), Color("#38b8b4")], 80.0, vel)
	SoundManager.play_sfx("boss_glass", 0.12, -15.0)
	if bounces < 0 or _blocked(global_position):
		_shatter()
		return false
	return true


func _shatter() -> void:
	FxParticles.burst("spark", global_position, 4, [Color.WHITE, KINDS[kind]["tone"], (KINDS[kind]["tone"] as Color).darkened(0.4)], 70.0)
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 7.0), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 6.0, Color(0.0, 0.0, 0.0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tone: Color = KINDS[kind]["tone"]
	for i: int in range(_trail.size() - 1):
		draw_line(_trail[i] - global_position, _trail[i + 1] - global_position, Color(tone, 0.10 * float(i + 1)), 1.0 + float(i) * 0.5)
	var tex: Texture2D = _frames[int(_age * 12.0) % _frames.size()]
	# Giros en pasos de 22,5 grados: el píxel sigue limpio
	draw_set_transform(Vector2.ZERO, 0.0 if kind in ["leaf", "page"] else roundf(vel.angle() / (PI / 8.0)) * PI / 8.0, Vector2.ONE)
	draw_texture(tex, -(tex.get_size() * 0.5).floor(), Color(1.8, 1.8, 1.8) if _spark > 0.0 else Color.WHITE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
