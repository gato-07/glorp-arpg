class_name LightField
extends Node2D
## Luz del mundo en un solo sitio: junta las luces que se ven (como mucho MAX_LIGHTS), las suma en un
## mapa del tamaño de la pantalla del juego y con él alumbra, tiñe, pone neblina y viñeta de una pasada.
## Va sobre los personajes y bajo los efectos, los rótulos y el HUD, que no se alteran.
## En las cavernas es también la oscuridad: lo que no alumbra nada apenas se intuye.

enum { OFF, LOW, HIGH }

const NAMES: Array[String] = ["Apagados", "Bajos", "Altos"]
const SETTINGS_PATH: String = "user://settings.cfg"
const MAX_LIGHTS: int = 48
## Tope de cada clase, para que un combate cargado no apague las antorchas ni al revés.
const MAX_FIXED: int = 24
const MAX_MOVING: int = 34
const MAX_FLASHES: int = 24
const MAX_GLOWS: int = 160
const MARGIN: float = 8.0
const SCAN_EVERY: float = 0.2
## Claridad de una caverna donde no llega ninguna luz.
const CAVE_AMBIENT: float = 0.25
const HERO_LIGHT: float = 215.0
const ALLY_LIGHT: float = 170.0

## Ambiente por zona: penumbra (multiplica), saturación, neblina y color de la viñeta.
const MOODS: Dictionary = {
	"hub": [Color(0.80, 0.79, 0.88), 1.04, 0.55, Color("#0b0a18")],
	"overworld": [Color(0.78, 0.87, 0.85), 1.05, 0.75, Color("#04140f")],
	"ashen_foundry": [Color(0.86, 0.78, 0.77), 1.04, 0.80, Color("#1a0705")],
	"ashfrost_pass": [Color(0.82, 0.86, 0.96), 0.98, 0.60, Color("#070c18")],
	"crystal_glacier": [Color(0.78, 0.83, 0.93), 1.02, 0.55, Color("#04101f")],
	"volt_marsh": [Color(0.80, 0.86, 0.78), 1.02, 0.80, Color("#081204")],
	"drowned_rails": [Color(0.80, 0.87, 0.89), 1.02, 0.85, Color("#04110f")],
	"bone_clockwork": [Color(0.84, 0.79, 0.76), 1.00, 0.55, Color("#150c05")],
	"dungeon_boss": [Color(0.79, 0.74, 0.87), 1.04, 0.65, Color("#0e0418")],
}

const MAP_CODE: String = "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform vec4 lights[48]; // x, y, radio, sombra de los muros (0 = los atraviesa)
uniform vec4 tints[48]; // color con su fuerza y neblina
uniform int count = 0;
uniform vec2 origin;
uniform float cell = 1.0;
uniform float time = 0.0;
uniform bool rich = true;
uniform vec2 walls_size = vec2(1.0);
uniform sampler2D walls : filter_linear, repeat_disable;
uniform sampler2D fog : filter_linear, repeat_enable;

float bayer(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.x + i.y * 4]) + 0.5) / 16.0;
}

void fragment() {
	vec2 p = floor(FRAGCOORD.xy) * cell + origin;
	float grain = bayer(floor(p));
	float mist = 0.0;
	if (rich) {
		mist = texture(fog, p / 230.0 + vec2(time * 0.011, -time * 0.006)).r * 0.6
			+ texture(fog, p / 97.0 - vec2(time * 0.017, time * 0.009)).r * 0.4;
		mist = smoothstep(0.30, 0.72, mist);
	}
	vec3 sum = vec3(0.0);
	float air = 0.0;
	float whole = 0.0001;
	for (int i = 0; i < count; i++) {
		vec4 l = lights[i];
		vec2 d = l.xy - p;
		float far = length(d * vec2(1.0, 1.18));
		if (far >= l.z) { continue; }
		vec4 t = tints[i];
		float f = 1.0 - smoothstep(t.a > 0.0 ? 0.02 : 0.34, 1.0, far / l.z);
		if (rich) {
			if (l.w > 0.0 && far > 24.0) {
				// Paso a paso hacia la luz: los muros del camino la recortan. Ni el muro que se
				// mira ni el que tenga pegado la propia fuente cuentan
				float clear = 1.0;
				for (int k = 0; k < 7; k++) {
					vec2 q = p + d * mix(16.0 / far, max(16.0 / far, 1.0 - 20.0 / far), (float(k) + grain) / 7.0);
					clear *= 1.0 - 0.55 * smoothstep(0.45, 0.70, texture(walls, q / walls_size).r);
				}
				f *= mix(1.0, clear, l.w * smoothstep(24.0, 52.0, far));
			}
			if (t.a > 0.0) {
				float turn = atan(d.y, d.x) / 6.2832;
				float beam = texture(fog, vec2(turn, l.x * 0.0137 + l.y * 0.0071 + time * 0.018)).r;
				beam = smoothstep(0.42, 0.66, beam);
				float power = max(t.r, max(t.g, t.b));
				air += f * power * t.a * (0.16 + 0.50 * mist + 0.55 * beam * smoothstep(4.0, 30.0, far) * (1.0 - 0.6 * far / l.z));
			}
		}
		sum += t.rgb * f;
		whole += f * max(t.r, max(t.g, t.b));
	}
	// En escalones tramados, para que case con el pixel art
	float top = max(sum.r, max(sum.g, sum.b));
	float step_top = floor(min(top, 1.99) * 11.0 + grain) / 11.0;
	sum *= step_top / max(top, 0.0001);
	COLOR = vec4(sum * 0.5, floor(clamp(air / whole, 0.0, 1.0) * 10.0 + grain) / 10.0);
}"

const MIX_CODE: String = "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D map : filter_nearest, repeat_disable;
uniform vec2 origin;
uniform vec2 view = vec2(640.0, 360.0);
uniform float cell = 1.0;
uniform vec3 ambient = vec3(1.0);
uniform vec3 veil = vec3(0.0);
uniform float saturation = 1.0;
uniform float haze = 0.5;
uniform vec4 edge = vec4(0.0, 0.0, 0.0, 0.4);
varying vec2 world;

float bayer(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.x + i.y * 4]) + 0.5) / 16.0;
}

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	vec4 m = texelFetch(map, ivec2((floor(world) - origin) / cell), 0);
	vec3 light = m.rgb * 2.0;
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, saturation);
	vec3 tone = max(vec3(0.0), mix(vec3(dot(light, vec3(0.3333))), light, 1.25));
	vec3 lit = ambient + tone * (vec3(1.12) - ambient * 0.50);
	// Lo que pasa de 1 se frena: alumbra sin quemar
	lit = min(lit, vec3(1.0) + (lit - vec3(1.0)) * 0.45);
	c = c * lit + veil * (1.0 - clamp(max(lit.r, max(lit.g, lit.b)), 0.0, 1.0));
	// La neblina toma el color de la fuente, más puro que la suma con la luz blanca del héroe
	float grey = dot(light, vec3(0.3333));
	vec3 fogged = max(vec3(0.0), mix(vec3(grey), light, 1.55));
	c += fogged * m.a * haze * (vec3(1.0) - c);
	// Viñeta: elipse a píxel del juego, en escalones
	vec2 s = floor(SCREEN_UV * view);
	float rim = smoothstep(0.62, 1.42, length((s / view * 2.0 - 1.0) * vec2(1.0, 0.94)));
	rim = floor(rim * 14.0 + bayer(s)) / 14.0;
	COLOR = vec4(mix(c, edge.rgb, rim * edge.a), 1.0);
}"


class _Flash:
	extends RefCounted

	var at: Vector2 = Vector2.ZERO
	var radius: float = 40.0
	var color: Color = Color.WHITE
	var life: float = 0.2
	var age: float = 0.0


class _Glow:
	extends RefCounted

	var id: int = 0
	var radius: float = 30.0
	var color: Color = Color.WHITE
	var offset: Vector2 = Vector2.ZERO
	var phase: float = 0.0


static var _quality: int = -1
static var _live: LightField = null
static var _fog: Texture2D = null

## Microsegundos del último cálculo (para medir).
var last_usec: int = 0

var _map: SubViewport = null
var _map_rect: ColorRect = null
var _map_mat: ShaderMaterial = null
var _mix: ColorRect = null
var _mix_mat: ShaderMaterial = null
var _dark: bool = false
var _mood: Array = MOODS["hub"]
var _veil: Color = Color.BLACK
var _fixed: Array[LightSources.Source] = []
var _seen: Array[LightSources.Source] = []
var _flashes: Array[_Flash] = []
var _glows: Array[_Glow] = []
var _hazards: Array[HazardLayer] = []
var _scan: float = 0.0
var _time: float = 0.0
var _tension: float = 0.0
var _boss_near: bool = false
var _spots: PackedVector4Array = PackedVector4Array()
var _tints: PackedVector4Array = PackedVector4Array()
var _used: int = 0
var _area: Rect2 = Rect2()


# --- Ajuste -----------------------------------------------------------------------------

## OFF, LOW o HIGH. Sin tarjeta gráfica (dibuja el procesador) empieza en LOW.
static func quality() -> int:
	if _quality < 0:
		var soft: bool = RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU
		_quality = LOW if soft else HIGH
		var cfg := ConfigFile.new()
		if cfg.load(SETTINGS_PATH) == OK:
			var raw: Variant = cfg.get_value("video", "light", _quality)
			if raw is int:
				_quality = clampi(raw, OFF, HIGH)
	return _quality


static func set_quality(value: int, save: bool = true) -> void:
	_quality = clampi(value, OFF, HIGH)
	if is_instance_valid(_live):
		_live._apply_quality()
	if not save:
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH) # conserva las demás secciones
	cfg.set_value("video", "light", _quality)
	if cfg.save(SETTINGS_PATH) != OK:
		push_warning("No se pudo guardar %s" % SETTINGS_PATH)


# --- Luces de los demás -----------------------------------------------------------------

## Fogonazo breve. No hace nada si no hay capa de luz en el árbol.
static func flash(node_in_tree: Node, world_pos: Vector2, radius: float, color: Color,
		life: float) -> void:
	if not is_instance_valid(_live) or node_in_tree == null or not node_in_tree.is_inside_tree():
		return
	if radius <= 1.0 or life <= 0.0 or not world_pos.is_finite():
		return
	var f: _Flash = null
	if _live._flashes.size() >= MAX_FLASHES:
		f = _live._flashes.pop_front() # el más viejo deja sitio
	else:
		f = _Flash.new()
	f.at = world_pos
	f.radius = minf(radius, 260.0)
	f.color = color
	f.life = life
	f.age = 0.0
	_live._flashes.append(f)


## Luz pegada a un nodo mientras exista y se vea.
static func glow(node: Node2D, radius: float, color: Color, offset: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(_live) or node == null or _live._glows.size() >= MAX_GLOWS:
		return
	var g := _Glow.new()
	g.id = node.get_instance_id()
	g.radius = radius
	g.color = color
	g.offset = offset
	g.phase = float(g.id % 628) * 0.01
	_live._glows.append(g)


## Los avisos de golpe al suelo se alumbran solos: se leen igual en la penumbra.
static func watch(layer: HazardLayer) -> void:
	if is_instance_valid(_live):
		_live._hazards.append(layer)


# --- Montaje ----------------------------------------------------------------------------

func _init() -> void:
	z_index = 17 # sobre los personajes; bajo ambiente, efectos, avisos y rótulos
	process_priority = 100 # después de mover la cámara
	_spots.resize(MAX_LIGHTS)
	_tints.resize(MAX_LIGHTS)

	_map_mat = _material(MAP_CODE)
	_map = SubViewport.new()
	_map.disable_3d = true
	_map.transparent_bg = true
	_map.gui_disable_input = true
	_map.size = Vector2i(656, 376)
	_map_rect = ColorRect.new()
	_map_rect.size = Vector2(_map.size)
	_map_rect.material = _map_mat
	_map.add_child(_map_rect)
	add_child(_map)

	_mix_mat = _material(MIX_CODE)
	_mix = ColorRect.new()
	_mix.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mix.material = _mix_mat
	add_child(_mix)


static func _material(code: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = code
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


func _enter_tree() -> void:
	_live = self


func _exit_tree() -> void:
	if _live == self:
		_live = null


func _ready() -> void:
	if _fog == null:
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.frequency = 0.035
		noise.fractal_octaves = 3
		_fog = ImageTexture.create_from_image(noise.get_seamless_image(128, 128))
	_map_mat.set_shader_parameter("fog", _fog)
	_mix_mat.set_shader_parameter("map", _map.get_texture())
	_apply_quality()


func map_rid() -> RID:
	return _map.get_viewport_rid()


## ¿Está la zona a oscuras (caverna)?
func is_dark() -> bool:
	return _dark


func light_count() -> int:
	return _used


## `sources`: luces fijas de la zona, que conoce ZoneRenderer.
func build(zone: ZoneData, sources: Array[LightSources.Source]) -> void:
	_dark = zone.underground
	_fixed = sources
	_seen.clear()
	_flashes.clear()
	_scan = 0.0
	_tension = 0.0
	var mother: String = ZoneRegistry.parent_of(zone.id)
	_mood = MOODS.get(mother if mother != "" else zone.id, MOODS["hub"]) as Array
	var tone: Color = ZoneRegistry.get_zone(zone.id).get("accent", Color.WHITE) as Color
	_veil = Color("#06050c").lerp(tone.darkened(0.8), 0.35)
	var img: Image = Image.create(zone.width, zone.height, false, Image.FORMAT_L8)
	for y: int in range(zone.height):
		for x: int in range(zone.width):
			var t: int = zone.tiles[y * zone.width + x]
			if t == ZoneData.TileType.WALL or t == ZoneData.TileType.VOID:
				img.set_pixel(x, y, Color.WHITE)
	_map_mat.set_shader_parameter("walls", ImageTexture.create_from_image(img))
	_map_mat.set_shader_parameter("walls_size", Vector2(zone.width, zone.height) * float(ZoneData.TILE_SIZE))
	_apply_quality()
	if is_inside_tree():
		_process(0.0)


func _apply_quality() -> void:
	var q: int = quality()
	visible = q != OFF or _dark # sin efectos, una caverna sigue siendo una caverna
	set_process(visible)
	_map.render_target_update_mode = SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	var ambient: Color = _mood[0] as Color
	if _dark:
		ambient = Color(CAVE_AMBIENT, CAVE_AMBIENT, CAVE_AMBIENT) * (ambient if q != OFF else Color.WHITE)
	_map_mat.set_shader_parameter("rich", q == HIGH)
	_mix_mat.set_shader_parameter("ambient", Vector3(ambient.r, ambient.g, ambient.b))
	_mix_mat.set_shader_parameter("veil", Vector3(_veil.r, _veil.g, _veil.b) * (0.75 if _dark else 0.0))
	_mix_mat.set_shader_parameter("saturation", float(_mood[1]) if q != OFF else 1.0)
	_mix_mat.set_shader_parameter("haze", float(_mood[2]) * (0.8 if _dark else 1.0) if q == HIGH else 0.0)


# --- Cada fotograma ---------------------------------------------------------------------

func _process(delta: float) -> void:
	var from: int = Time.get_ticks_usec()
	_time += delta
	var view: Rect2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	# Si la cámara se aleja, cada píxel del mapa cubre algo más de mundo
	var cell: float = maxf(1.0, ceilf(view.size.x / float(_map.size.x) * 20.0) / 20.0)
	var origin: Vector2 = (view.position - Vector2.ONE * MARGIN).floor()
	_mix.position = origin
	_mix.size = view.size + Vector2.ONE * MARGIN * 2.0
	_area = Rect2(origin, _mix.size)

	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN_EVERY
		_look_around()
	_used = 0
	_add_heroes()
	_add_hazards()
	_add_flashes(delta)
	_add_glows()
	for s: LightSources.Source in _seen:
		_put(s.at, s.radius, s.color, s.energy * LightSources.flicker(s.style, s.phase, _time), s.haze, 0.8)

	_map_mat.set_shader_parameter("lights", _spots)
	_map_mat.set_shader_parameter("tints", _tints)
	_map_mat.set_shader_parameter("count", _used)
	_map_mat.set_shader_parameter("origin", origin)
	_map_mat.set_shader_parameter("cell", cell)
	_map_mat.set_shader_parameter("time", fposmod(_time, 1000.0))
	_mix_mat.set_shader_parameter("origin", origin)
	_mix_mat.set_shader_parameter("cell", cell)
	_mix_mat.set_shader_parameter("view", get_viewport_rect().size)
	_set_edge(delta)
	last_usec = Time.get_ticks_usec() - from


func _put(at: Vector2, radius: float, color: Color, energy: float, haze: float, shade: float) -> void:
	if _used >= MAX_LIGHTS or energy <= 0.01 or not _area.grow(radius).has_point(at):
		return
	_spots[_used] = Vector4(at.x, at.y, radius, shade)
	_tints[_used] = Vector4(color.r * energy, color.g * energy, color.b * energy, haze)
	_used += 1


func _add_heroes() -> void:
	var tone := Color(1.0, 0.96, 0.88) if quality() != OFF else Color.WHITE
	for n: Node in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players"):
		var mine: bool = n.is_in_group("player")
		var at: Vector2 = (n as Node2D).global_position + Vector2(0.0, -8.0)
		if _dark:
			_put(at, HERO_LIGHT if mine else ALLY_LIGHT, tone, 0.86, 0.0, 0.0)
		else:
			_put(at, 150.0, tone, 0.24, 0.0, 0.0)


func _add_hazards() -> void:
	for i: int in range(_hazards.size() - 1, -1, -1):
		var layer: HazardLayer = _hazards[i]
		if not is_instance_valid(layer):
			_hazards.remove_at(i)
			continue
		for h: Dictionary in layer.warnings:
			_hazard_light(h, 0.34 + 0.30 * clampf(float(h["elapsed"]) / maxf(0.05, float(h["duration"])), 0.0, 1.0))
		for h: Dictionary in layer.zones:
			_hazard_light(h, 0.42)
		for im: Dictionary in layer.impacts():
			_hazard_light(im, 1.0 - float(im["age"]) / HazardLayer.IMPACT_TIME)


func _hazard_light(h: Dictionary, energy: float) -> void:
	var at: Vector2 = h["pos"] as Vector2
	var reach: float = float(h["radius"])
	match str(h.get("shape", "circle")):
		"line":
			reach = float(h["len"]) * 0.5
			at += Vector2.from_angle(float(h["dir"])) * reach
		"cone":
			reach *= 0.7
			at += Vector2.from_angle(float(h["dir"])) * reach
	_put(at, clampf(reach * 1.4, 40.0, 240.0), h["color"] as Color, energy, 0.25, 0.0)


func _add_flashes(delta: float) -> void:
	for i: int in range(_flashes.size() - 1, -1, -1):
		var f: _Flash = _flashes[i]
		f.age += delta
		if f.age >= f.life:
			_flashes.remove_at(i)
			continue
		var left: float = 1.0 - f.age / f.life
		if _used < MAX_MOVING:
			_put(f.at, f.radius * (0.80 + 0.20 * left), f.color, 0.95 * left * left * f.color.a, 0.5, 0.8)


func _add_glows() -> void:
	for i: int in range(_glows.size() - 1, -1, -1):
		var g: _Glow = _glows[i]
		var node: Node2D = instance_from_id(g.id) as Node2D
		if node == null or node.is_queued_for_deletion():
			_glows.remove_at(i)
		elif _used < MAX_MOVING and node.is_visible_in_tree():
			_put(node.global_position + g.offset, g.radius, g.color, 0.62 + 0.08 * sin(_time * 9.0 + g.phase), 0.4, 0.8)


# Lo que apenas cambia: luces fijas a la vista, las más cercanas primero, y si hay jefe despierto.
func _look_around() -> void:
	_seen.clear()
	var wide: Rect2 = _area.grow(48.0)
	for s: LightSources.Source in _fixed:
		if wide.grow(s.radius).has_point(s.at):
			_seen.append(s)
	for n: Node in get_tree().get_nodes_in_group("interactables"):
		if n.is_queued_for_deletion() or not wide.grow(90.0).has_point((n as Node2D).global_position):
			continue
		var s: LightSources.Source = LightSources.of_interactable(n as Node2D, _dark)
		if s != null:
			_seen.append(s)
	for n: Node in get_tree().get_nodes_in_group("loot_drops"):
		var power: float = float(n.get("_glow_power"))
		if power >= 0.7 and wide.has_point((n as Node2D).global_position):
			_seen.append(LightSources.make((n as Node2D).global_position, 34.0 + 22.0 * power, n.get("_glow_color") as Color, 0.5 * power, 0.5, "lamp"))
	if _dark:
		for n: Node in get_tree().get_nodes_in_group("enemies"):
			var foe: Enemy = n as Enemy
			if foe != null and foe.is_guardian() and wide.has_point(foe.global_position):
				_seen.append(LightSources.make(foe.global_position + Vector2(0.0, -12.0), 92.0, Color("#ffd9a0"), 0.7, 0.0, "lamp"))
	var mid: Vector2 = _area.get_center()
	_seen.sort_custom(func(a: LightSources.Source, b: LightSources.Source) -> bool: return a.at.distance_squared_to(mid) < b.at.distance_squared_to(mid))
	_seen.resize(mini(_seen.size(), MAX_FIXED))
	_boss_near = get_tree().get_nodes_in_group("boss").any(func(b: Node) -> bool:
		return b.get("_activated") == true and _area.grow(160.0).has_point((b as Node2D).global_position))


# La viñeta aprieta con un jefe despierto y se enrojece con poca vida, sin llegar a tapar nada.
func _set_edge(delta: float) -> void:
	var worst: float = 0.35 if _boss_near else 0.0
	var life: float = 1.0
	if GameState.computed_stats != null:
		life = GameState.current_hp / maxf(1.0, GameState.computed_stats.max_hp)
	var hurt: float = clampf((0.35 - life) / 0.30, 0.0, 1.0)
	worst = maxf(worst, hurt)
	_tension = move_toward(_tension, worst, delta * 1.5)
	var strength: float = 0.0
	if quality() != OFF:
		strength = 0.50 + 0.16 * _tension + 0.05 * hurt * sin(_time * 5.0)
	var tone: Color = (_mood[3] as Color).lerp(Color("#5a0a12"), hurt * _tension * 0.75)
	_mix_mat.set_shader_parameter("edge", Vector4(tone.r, tone.g, tone.b, strength))
