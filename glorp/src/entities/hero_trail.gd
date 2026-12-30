class_name HeroTrail
extends Node2D
## Polvo de las pisadas y estela del impulso. Vive como hijo del jugador, detrás del sprite,
## pero guarda posiciones del mundo: lo dibujado se queda donde nació.

const PUFF_LIFE: float = 0.44
const ECHO_LIFE: float = 0.28
const MAX_PUFFS: int = 64
const MAX_ECHOES: int = 16

var _puffs: Array[Dictionary] = []
var _echoes: Array[Dictionary] = []


func _init() -> void:
	show_behind_parent = true


func step(world_pos: Vector2, back: Vector2) -> void:
	for i: int in range(2):
		_puff(world_pos + Vector2(randf_range(-2.0, 2.0), 0.0), back * randf_range(8.0, 20.0) + Vector2(0.0, -6.0), randi_range(1, 2), 0.48)


func burst(world_pos: Vector2, dir: Vector2) -> void:
	for i: int in range(11):
		_puff(world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-1.0, 1.0)), -dir.rotated(randf_range(-0.75, 0.75)) * randf_range(18.0, 68.0) + Vector2(0.0, -9.0), randi_range(2, 3), 0.68)


func echo(texture: Texture2D, feet: Vector2, flip: bool, color: Color) -> void:
	if _echoes.size() >= MAX_ECHOES:
		_echoes.pop_front()
	_echoes.append({"tex": texture, "pos": feet, "flip": flip, "color": color, "age": 0.0})


func clear() -> void:
	_puffs.clear()
	_echoes.clear()
	queue_redraw()


func is_idle() -> bool:
	return _puffs.is_empty() and _echoes.is_empty()


## El polvo sale del color de lo que se pisa.
func _puff(pos: Vector2, vel: Vector2, size: int, alpha: float) -> void:
	var tones: Array[Color] = [Color(0.88, 0.84, 0.74), Color(0.56, 0.50, 0.42)]
	if is_instance_valid(Scenery.foliage) and Scenery.foliage.ground_at(pos) != "":
		tones = FoliageArt.tones(Scenery.foliage.ground_at(pos))
	if _puffs.size() >= MAX_PUFFS:
		_puffs.pop_front()
	_puffs.append({"pos": pos, "vel": vel, "size": size, "alpha": alpha, "light": tones[0], "dark": tones[1], "age": randf_range(0.0, 0.08)})


func _process(delta: float) -> void:
	if is_idle():
		return
	for p: Dictionary in _puffs:
		p["age"] = float(p["age"]) + delta
		p["vel"] = (p["vel"] as Vector2) * maxf(0.0, 1.0 - 5.0 * delta)
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
	for e: Dictionary in _echoes:
		e["age"] = float(e["age"]) + delta
	_puffs = _puffs.filter(func(p: Dictionary) -> bool: return float(p["age"]) < PUFF_LIFE)
	_echoes = _echoes.filter(func(e: Dictionary) -> bool: return float(e["age"]) < ECHO_LIFE)
	queue_redraw()


func _draw() -> void:
	for e: Dictionary in _echoes:
		var left: float = 1.0 - float(e["age"]) / ECHO_LIFE
		var tex: Texture2D = e["tex"]
		var sz: Vector2 = tex.get_size()
		draw_set_transform(((e["pos"] as Vector2) - global_position).round(), 0.0, Vector2(-1.0 if e["flip"] else 1.0, 1.0))
		draw_texture(tex, Vector2(-sz.x * 0.5, -sz.y + 2.0), Color(e["color"] as Color, 0.58 * left))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for p: Dictionary in _puffs:
		var left: float = 1.0 - float(p["age"]) / PUFF_LIFE
		var s: float = roundf(float(p["size"]) + (1.0 - left) * 1.5)
		var at: Vector2 = ((p["pos"] as Vector2) - global_position).round()
		var a: float = float(p["alpha"]) * left
		draw_rect(Rect2((at - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Color(p["dark"] as Color, a * 0.85))
		if s >= 2.0:
			draw_rect(Rect2((at - Vector2(s, s) * 0.5).round(), Vector2(maxf(1.0, s - 1.0), maxf(1.0, s - 1.0))), Color(p["light"] as Color, a))
