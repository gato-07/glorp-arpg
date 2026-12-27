class_name CaveDark
extends ColorRect
## Oscuridad de las cavernas: un velo sobre la pantalla con huecos de luz alrededor de los jugadores,
## las bocas, los cofres y el guardián. Un solo rectángulo con shader; las luces fijas se revisan
## de vez en cuando y solo entran las que se ven. Nunca es negro del todo: lo lejano se intuye.

const MAX_LIGHTS: int = 16
const SCAN_EVERY: float = 0.3
const HERO_LIGHT: float = 215.0
const ALLY_LIGHT: float = 170.0
const STRENGTH: float = 0.74

const CODE: String = "shader_type canvas_item;
render_mode unshaded;
uniform vec3 lights[16];
uniform int count = 0;
uniform vec4 veil : source_color = vec4(0.02, 0.02, 0.05, 0.74);
varying vec2 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	// Por píxeles del juego y en escalones tramados: así casa con el pixel art
	vec2 p = floor(world);
	float lit = 0.0;
	for (int i = 0; i < count; i++) {
		float d = distance(p, lights[i].xy) / lights[i].z;
		lit = max(lit, 1.0 - smoothstep(0.34, 1.0, d));
	}
	float grain = mod(p.x + p.y, 2.0) * 0.5 + mod(p.x, 2.0) * 0.25;
	lit = floor(lit * 9.0 + grain) / 9.0;
	COLOR = vec4(veil.rgb, veil.a * (1.0 - clamp(lit, 0.0, 1.0)));
}"

var _fixed: Array[Vector3] = []
var _torches: Array[Vector2] = []
var _scan: float = 0.0


func _init() -> void:
	var sh := Shader.new()
	sh.code = CODE
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = sh
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 17 # sobre los personajes, bajo proyectiles, avisos y rótulos
	visible = false
	set_process(false)


func build(zone: ZoneData) -> void:
	visible = zone.underground
	set_process(visible)
	_fixed.clear()
	_scan = 0.0
	if not visible:
		return
	_torches.clear()
	for p: Dictionary in zone.props:
		if str(p["prop_id"]) == "prop_cave_torch" or str(p["prop_id"]) == "prop_brazier":
			_torches.append(zone.tile_to_world(p["tile"] as Vector2i) + Vector2(0.0, -10.0))
	var tone: Color = ZoneRegistry.get_zone(zone.id).get("accent", Color.WHITE) as Color
	(material as ShaderMaterial).set_shader_parameter("veil", Color(Color("#06050c").lerp(tone.darkened(0.8), 0.35), STRENGTH))
	_process(0.0)


func _process(delta: float) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	var view: Vector2 = get_viewport_rect().size + Vector2(48.0, 48.0)
	var center: Vector2 = cam.global_position if cam != null else Vector2.ZERO
	size = view
	global_position = (center - view * 0.5).floor()
	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN_EVERY
		_find_fixed(center, view.length() * 0.5)
	var lights: Array[Vector3] = []
	for n: Node in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"):
		var at: Vector2 = (n as Node2D).global_position + Vector2(0.0, -8.0)
		lights.append(Vector3(at.x, at.y, HERO_LIGHT if n.is_in_group("player") else ALLY_LIGHT))
	for l: Vector3 in _fixed:
		if lights.size() < MAX_LIGHTS:
			lights.append(l)
	var mat: ShaderMaterial = material as ShaderMaterial
	mat.set_shader_parameter("count", lights.size())
	while lights.size() < MAX_LIGHTS:
		lights.append(Vector3(0.0, 0.0, 1.0))
	mat.set_shader_parameter("lights", PackedVector3Array(lights))


func _find_fixed(center: Vector2, reach: float) -> void:
	_fixed.clear()
	for n: Node in get_tree().get_nodes_in_group("interactables"):
		var at: Vector2 = (n as Node2D).global_position
		if at.distance_to(center) < reach + 80.0 and n.get("opened") != true and not n.is_queued_for_deletion():
			_fixed.append(Vector3(at.x, at.y - 10.0, 92.0 if n is CaveMouth else 58.0))
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		var foe: Enemy = n as Enemy
		if foe != null and foe.is_guardian() and foe.global_position.distance_to(center) < reach + 80.0:
			_fixed.append(Vector3(foe.global_position.x, foe.global_position.y - 12.0, 84.0))
	for at: Vector2 in _torches:
		if at.distance_to(center) < reach + 80.0:
			_fixed.append(Vector3(at.x, at.y, 88.0))
