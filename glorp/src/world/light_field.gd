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
## Tope de cada clase, para que un combate cargado no apague las antorchas ni al revés. Los avisos
## del suelo van siempre primero.
const MAX_FIXED: int = 24
const MIN_FIXED: int = 10
const MAX_HAZARDS: int = 12
const MAX_FLASHES: int = 10
const MAX_EMBERS: int = 4
## Luces pegadas a la vez, y las que caben además mientras se apagan.
const MAX_MOVING: int = 20
const SPARE: int = 3
## Las que se atienden en cada calidad: con los efectos apagados una caverna sigue teniendo luz, pero
## la justa.
const MOVING_AT: Array[int] = [6, 13, 20]
const FLASHES_AT: Array[int] = [3, 6, 10]
const MAX_GLOWS: int = 160
## Cada cuánto se reparte, y ventaja de la que ya estaba encendida: sin ella, dos luces parecidas se
## quitarían el sitio una y otra vez.
const SHARE_EVERY: float = 0.07
const KEEP_BONUS: float = 1.5
## Lo que tarda en apagarse la estela de un proyectil que ya no está.
const TRAIL_FADE: float = 0.30
const MARGIN: float = 8.0
const SCAN_EVERY: float = 0.2
## Las luces se recolocan como mucho 75 veces por segundo; la cámara, en todos los fotogramas.
const MOVE_EVERY: float = 1.0 / 75.0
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
	"glass_dunes": [Color(0.90, 0.79, 0.82), 1.06, 0.55, Color("#1c0a12")],
	"amber_hive": [Color(0.86, 0.77, 0.66), 1.05, 0.75, Color("#170a02")],
	"endless_archive": [Color(0.77, 0.77, 0.88), 1.02, 0.55, Color("#060818")],
	"dungeon_boss": [Color(0.79, 0.74, 0.87), 1.04, 0.65, Color("#0e0418")],
}

const MAP_CODE: String = "shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform vec4 lights[48]; // x, y, radio, sombra de los muros (0 = los atraviesa)
uniform vec4 tints[48]; // color con su fuerza y neblina
uniform vec4 tails[48]; // tramo: vector desde la luz, alcance total al cuadrado y fuerza que le queda al final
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
		vec4 tail = tails[i];
		vec2 off = p - l.xy - tail.xy * 0.5;
		if (dot(off, off) >= tail.z) { continue; } // fuera del círculo que la encierra entera
		vec2 d = l.xy - p;
		vec4 t = tints[i];
		float soft = t.a > 0.0 ? 0.02 : 0.34;
		float far = length(d * vec2(1.0, 1.18));
		float f = 1.0 - smoothstep(soft, 1.0, far / l.z);
		float along = dot(tail.xy, tail.xy);
		if (along > 1.0) { // luz alargada: el foco o el punto más cercano del tramo, lo que más dé
			float u = clamp(-dot(d, tail.xy) / along, 0.0, 1.0);
			vec2 back = d + tail.xy * u;
			float near = length(back * vec2(1.0, 1.18));
			float g = mix(1.0, tail.w, u) * (1.0 - smoothstep(soft, 1.0, near / (l.z * mix(0.58, 1.0, tail.w))));
			if (g > f) { f = g; d = back; far = near; }
		}
		if (f <= 0.0) { continue; }
		if (rich) {
			if (l.w > 0.0 && far > 24.0 && f > 0.05) {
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
				float beam = 0.3;
				if (tail.w >= 1.0) { // los haces son de lo que está quieto, no de un proyectil
					float turn = atan(d.y, d.x) / 6.2832;
					beam = texture(fog, vec2(turn, l.x * 0.0137 + l.y * 0.0071 + time * 0.018)).r;
					beam = smoothstep(0.42, 0.66, beam);
				}
				air += f * max(t.r, max(t.g, t.b)) * t.a * (0.16 + 0.50 * mist + 0.55 * beam * smoothstep(4.0, 30.0, far) * (1.0 - 0.6 * far / l.z));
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
	float base = dot(c, vec3(0.299, 0.587, 0.114));
	c = c * lit + veil * (1.0 - clamp(max(lit.r, max(lit.g, lit.b)), 0.0, 1.0));
	// El suelo toma el color de la luz aunque sea de otro: se nota lo que pasa cerca. Con tope
	vec3 hue = light - vec3(min(light.r, min(light.g, light.b)));
	c += hue * min(0.03 + base * 0.55, 0.22) * (vec3(1.0) - c);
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
	## Tramo que alumbra desde "at" (rayos y tajos); cero = un punto.
	var tail: Vector2 = Vector2.ZERO

	func power() -> float:
		var left: float = 1.0 - age / life
		return 1.05 * left * sqrt(left) * color.a


class _Glow:
	extends RefCounted

	var id: int = 0
	var radius: float = 30.0
	var color: Color = Color.WHITE
	var offset: Vector2 = Vector2.ZERO
	var phase: float = 0.0
	## Pulso (LightSources.BEATS); -1 = respira apenas.
	var beat: int = -1
	var energy: float = 0.62
	## Largo máximo de la estela, en píxeles; 0 = sin ella.
	var trail: float = 0.0
	## El nodo dice su forma con light_shape().
	var shaped: bool = false
	var at: Vector2 = Vector2.INF
	var tail: Vector2 = Vector2.ZERO
	var power: float = 1.0
	var fade: float = 0.0
	## Lo encendida que está (0..1) y si le toca sitio.
	var gain: float = 1.0
	var want: bool = true
	var seen: bool = false
	var score: float = 0.0
	## 0 si no tiene muros a tiro.
	var shade: float = 0.8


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
var _since: float = 0.0
## Sin ventana (pruebas) se calcula siempre.
var _pace: float = 0.0 if DisplayServer.get_name() == "headless" else MOVE_EVERY
var _time: float = 0.0
var _tension: float = 0.0
var _boss_near: bool = false
var _spots: PackedVector4Array = PackedVector4Array()
var _tints: PackedVector4Array = PackedVector4Array()
var _tails: PackedVector4Array = PackedVector4Array()
## Por baldosa, píxeles libres hasta el muro más cercano: una luz que no llega a ninguno no gasta
## tiempo en sombras.
var _clear: PackedFloat32Array = PackedFloat32Array()
var _clear_width: int = 0
var _share: float = 0.0
## Sitio que se guarda para las luces fijas.
var _kept: int = 0
var _used: int = 0
var _area: Rect2 = Rect2()
## Lo que se ve y un poco más: donde está una luz pegada que aún puede asomar.
var _wide: Rect2 = Rect2()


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

## Fogonazo breve; con `tail` alumbra todo el tramo desde world_pos. No hace nada si no hay capa de
## luz en el árbol.
static func flash(node_in_tree: Node, world_pos: Vector2, radius: float, color: Color,
		life: float, tail: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(_live) or node_in_tree == null or not node_in_tree.is_inside_tree():
		return
	if radius <= 1.0 or life <= 0.0 or not world_pos.is_finite() or not tail.is_finite():
		return
	var weakest: int = 0
	for i: int in range(_live._flashes.size()):
		var old: _Flash = _live._flashes[i]
		# Varios a la vez en el mismo sitio (una salva, un golpe con dos efectos) son uno solo
		if old.age < 0.05 and tail == Vector2.ZERO and old.tail == Vector2.ZERO and old.at.distance_squared_to(world_pos) < 144.0:
			var mine: float = radius * color.a
			var theirs: float = old.radius * old.color.a
			old.color = Color(old.color.lerp(color, mine / maxf(0.01, mine + theirs)), maxf(old.color.a, color.a))
			old.radius = maxf(old.radius, minf(radius, 260.0))
			old.life = maxf(old.life, life)
			return
		if old.power() * old.radius < _live._flashes[weakest].power() * _live._flashes[weakest].radius:
			weakest = i
	var f := _Flash.new()
	f.at = world_pos
	f.radius = minf(radius, 260.0)
	f.color = color
	f.life = life
	f.tail = tail.limit_length(700.0)
	if _live._flashes.size() < MAX_FLASHES:
		_live._flashes.append(f)
	elif f.power() * f.radius > _live._flashes[weakest].power() * _live._flashes[weakest].radius:
		_live._flashes[weakest] = f # el más apagado deja sitio


## Luz pegada a un nodo mientras exista y se vea. `style` es su pulso (LightSources.BEATS) y `trail`
## el largo de la estela. Si el nodo tiene light_shape(), manda él: [desplazamiento, tramo,
## fuerza] y, si cambia, el color.
static func glow(node: Node2D, radius: float, color: Color, offset: Vector2 = Vector2.ZERO,
		style: String = "", energy: float = 0.62, trail: float = 0.0) -> void:
	if not is_instance_valid(_live) or node == null or _live._glows.size() >= MAX_GLOWS:
		return
	var g := _Glow.new()
	g.id = node.get_instance_id()
	g.radius = radius
	g.color = color
	g.offset = offset
	g.phase = float(g.id % 628) * 0.01
	g.beat = LightSources.BEATS.find(style)
	g.energy = energy
	g.trail = trail
	g.shaped = node.has_method("light_shape")
	_live._glows.append(g)
	_live._share = 0.0


## Cambia la luz ya pegada a un nodo: color (transparente = el que tenía) y tamaño.
static func tune(node: Node2D, color: Color = Color.TRANSPARENT, grow: float = 1.0) -> void:
	if not is_instance_valid(_live) or node == null:
		return
	var id: int = node.get_instance_id()
	for i: int in range(_live._glows.size() - 1, -1, -1):
		var g: _Glow = _live._glows[i]
		if g.id == id:
			if color.a > 0.0:
				g.color = color
			g.radius = minf(g.radius * grow, 200.0)
			return


## Proyectiles de fuego y de rayo a la vista, para que FxParticles los haga soltar brasas y chispas:
## [sitio, tipo, color].
static func shedding() -> Array[Array]:
	var out: Array[Array] = []
	if is_instance_valid(_live) and _live.is_processing() and quality() != OFF:
		for g: _Glow in _live._glows:
			if g.trail > 0.0 and g.want and g.seen and g.fade <= 0.0 and (g.beat == 0 or g.beat == 1):
				out.append([g.at, LightSources.BEATS[g.beat], g.color])
				if out.size() >= 8:
					break
	return out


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
	_tails.resize(MAX_LIGHTS)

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
	_glows = _glows.filter(func(g: _Glow) -> bool: return g.fade <= 0.0 and is_instance_id_valid(g.id))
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
	_measure_walls(img)
	_map_mat.set_shader_parameter("walls", ImageTexture.create_from_image(img))
	_map_mat.set_shader_parameter("walls_size", Vector2(zone.width, zone.height) * float(ZoneData.TILE_SIZE))
	_apply_quality()
	if is_inside_tree():
		_process(0.0)


# Distancia al muro en dos barridos.
func _measure_walls(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var solid: PackedByteArray = img.get_data()
	var d := PackedFloat32Array()
	d.resize(w * h)
	for y: int in range(h):
		for x: int in range(w):
			var i: int = y * w + x
			if solid[i] > 0:
				continue
			d[i] = minf(d[i - 1] if x > 0 else 0.0, d[i - w] if y > 0 else 0.0) + 1.0
	for y: int in range(h - 1, -1, -1):
		for x: int in range(w - 1, -1, -1):
			var i: int = y * w + x
			d[i] = minf(d[i], minf(d[i + 1] if x < w - 1 else 0.0, d[i + w] if y < h - 1 else 0.0) + 1.0)
	_clear = d
	_clear_width = w


# ¿Hay algún muro a tiro de esta luz? Los barridos cuentan pasos en cruz: en diagonal, 0,7 de cada uno.
func _near_wall(at: Vector2, radius: float) -> bool:
	var x: int = int(at.x) / ZoneData.TILE_SIZE
	var i: int = int(at.y) / ZoneData.TILE_SIZE * _clear_width + x
	if x < 0 or x >= _clear_width or i < 0 or i >= _clear.size():
		return true
	return (_clear[i] - 1.0) * float(ZoneData.TILE_SIZE) * 0.7 < radius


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
	_wide = _area.grow(80.0)

	_since += delta
	if _since >= _pace or delta <= 0.0:
		_gather(_since)
		_since = 0.0

	_map_mat.set_shader_parameter("origin", origin)
	_map_mat.set_shader_parameter("cell", cell)
	_map_mat.set_shader_parameter("time", fposmod(_time, 1000.0))
	_mix_mat.set_shader_parameter("origin", origin)
	_mix_mat.set_shader_parameter("cell", cell)
	_mix_mat.set_shader_parameter("view", get_viewport_rect().size)
	_set_edge(delta)
	last_usec = Time.get_ticks_usec() - from


# Junta las luces que tocan ahora, por orden de importancia.
func _gather(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN_EVERY
		_look_around()
	_used = 0
	_kept = mini(_seen.size(), MIN_FIXED)
	_add_heroes()
	_add_hazards()
	_add_flashes(delta)
	_add_embers()
	_add_glows(delta)
	_add_fixed(delta)

	_map_mat.set_shader_parameter("lights", _spots)
	_map_mat.set_shader_parameter("tints", _tints)
	_map_mat.set_shader_parameter("tails", _tails)
	_map_mat.set_shader_parameter("count", _used)


# `tail`: tramo que alumbra desde "at", entero.
func _put(at: Vector2, radius: float, color: Color, energy: float, haze: float, shade: float, tail: Vector2 = Vector2.ZERO) -> bool:
	if _used >= MAX_LIGHTS or energy <= 0.01 or not _in_sight(at, radius, tail):
		return false
	if shade > 0.0 and not _near_wall(at, radius + tail.length()):
		shade = 0.0
	_spots[_used] = Vector4(at.x, at.y, radius, shade)
	_tints[_used] = Vector4(color.r * energy, color.g * energy, color.b * energy, haze)
	var reach: float = radius + tail.length() * 0.5
	_tails[_used] = Vector4(tail.x, tail.y, reach * reach, 1.0)
	_used += 1
	return true


func _in_sight(at: Vector2, radius: float, tail: Vector2) -> bool:
	var near: Rect2 = _area.grow(radius)
	if near.has_point(at):
		return true
	return tail != Vector2.ZERO and near.intersects(Rect2(at, tail).abs())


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
	var top: int = _used + MAX_HAZARDS
	for i: int in range(_hazards.size() - 1, -1, -1):
		var layer: HazardLayer = _hazards[i]
		if not is_instance_valid(layer):
			_hazards.remove_at(i)
			continue
		for h: Dictionary in layer.warnings:
			_hazard_light(h, 0.34 + 0.30 * clampf(float(h["elapsed"]) / maxf(0.05, float(h["duration"])), 0.0, 1.0), top)
		for h: Dictionary in layer.zones:
			_hazard_light(h, 0.42 + 0.05 * sin(_time * 7.0 + float(h.get("seed", 0))), top)
		for im: Dictionary in layer.impacts():
			var left: float = 1.0 - float(im["age"]) / HazardLayer.IMPACT_TIME
			_hazard_light(im, 1.15 * left * left, top)


func _hazard_light(h: Dictionary, energy: float, top: int) -> void:
	if _used >= top:
		return
	var at: Vector2 = h["pos"] as Vector2
	var reach: float = float(h["radius"])
	var tail := Vector2.ZERO
	match str(h.get("shape", "circle")):
		"line":
			tail = Vector2.from_angle(float(h["dir"])) * float(h["len"])
			reach = 14.0 + float(h["half"]) * 1.7
		"cone":
			reach *= 0.7
			at += Vector2.from_angle(float(h["dir"])) * reach
	_put(at, clampf(reach * 1.4, 40.0, 240.0), h["color"] as Color, energy, 0.25, 0.0, tail)


func _add_flashes(delta: float) -> void:
	var top: int = _used + FLASHES_AT[quality()]
	for i: int in range(_flashes.size() - 1, -1, -1):
		var f: _Flash = _flashes[i]
		f.age += delta
		if f.age >= f.life:
			_flashes.remove_at(i)
		elif _used < top:
			_put(f.at, f.radius * (0.80 + 0.20 * (1.0 - f.age / f.life)), f.color, f.power(), 0.5, 0.8, f.tail)


# Las brasas y chispas de un mismo golpe alumbran juntas, desde donde estén.
func _add_embers() -> void:
	if quality() == OFF:
		return
	var top: int = _used + MAX_EMBERS
	for e: FxParticles.Puff in FxParticles.embers():
		if _used >= top:
			return
		_put(e.at, e.radius, e.color, e.power, 0.35, 0.6)


func _add_glows(delta: float) -> void:
	var lag: float = exp(-delta * 2.6)
	_share -= delta
	var turn: bool = _share <= 0.0
	for i: int in range(_glows.size() - 1, -1, -1):
		var one: _Glow = _glows[i]
		# Las que esperan sitio apagadas solo se miran cuando toca repartir
		if (turn or one.want or one.gain > 0.0) and not _follow(one, delta, lag):
			_glows.remove_at(i)
	if turn:
		_share = SHARE_EVERY
		_share_out()
	var top: int = mini(MAX_LIGHTS - _kept, _used + MAX_MOVING + SPARE)
	for g: _Glow in _glows:
		if not g.seen:
			g.gain = 1.0 if g.want else 0.0 # vuelve a la vista ya en su sitio
			continue
		if not g.want:
			g.gain = maxf(0.0, g.gain - delta * 5.0)
			if g.gain <= 0.0:
				continue
		elif g.gain < 1.0:
			g.gain = minf(1.0, g.gain + delta * 9.0)
		if _used >= top:
			continue
		var beat: float = 1.0 + 0.12 * sin(_time * 9.0 + g.phase) if g.beat < 0 else LightSources.beat(g.beat, g.phase, _time)
		# Lo mismo que _put, sin volver a mirar si se ve: son las más numerosas
		var force: float = g.energy * g.power * beat * g.gain
		var c: Color = g.color * force
		_spots[_used] = Vector4(g.at.x, g.at.y, g.radius, g.shade)
		_tints[_used] = Vector4(c.r, c.g, c.b, 0.4)
		var reach: float = g.radius + g.tail.length() * 0.5
		_tails[_used] = Vector4(g.tail.x, g.tail.y, reach * reach, 0.10 if g.trail > 0.0 else 1.0)
		_used += 1


# Pone la luz donde está su nodo. Devuelve false si ya no pinta nada.
func _follow(g: _Glow, delta: float, lag: float) -> bool:
	if g.fade > 0.0: # el proyectil ya no está: su estela se recoge y se apaga
		g.fade -= delta
		g.power = maxf(0.0, g.fade / TRAIL_FADE) * 0.8
		g.tail *= maxf(0.0, 1.0 - delta * 4.0)
		return g.fade > 0.0
	var node: Node2D = instance_from_id(g.id) as Node2D
	if node == null or node.is_queued_for_deletion():
		if g.trail <= 0.0 or not g.seen:
			return false
		g.fade = TRAIL_FADE
		return true
	g.seen = node.is_visible_in_tree()
	if not g.seen:
		return true
	var here: Vector2 = node.global_position + g.offset
	if g.trail > 0.0:
		var from: Vector2 = here
		if g.at.is_finite() and g.at.distance_squared_to(here) < 14400.0: # más lejos es un salto, no un vuelo
			from = here + (g.at + g.tail - here) * lag
		g.tail = (from - here).limit_length(g.trail) if _quality != OFF else Vector2.ZERO
	elif g.shaped:
		var shape: Array = node.call("light_shape")
		here += shape[0] as Vector2
		g.tail = shape[1]
		g.power = shape[2]
		if shape.size() > 3:
			g.color = shape[3]
	g.at = here
	g.seen = g.power > 0.0 and (_wide.has_point(here) or g.tail != Vector2.ZERO and _in_sight(here, g.radius, g.tail))
	return true


# Quién alumbra cuando no caben todas: las más fuertes y cercanas al centro, con ventaja para las que
# ya lo hacían. El cambio se funde en vez de saltar.
func _share_out() -> void:
	var room: int = MOVING_AT[quality()]
	room = maxi(4, mini(room, MAX_LIGHTS - _kept - SPARE - _used))
	var mid: Vector2 = _area.get_center()
	var scores := PackedFloat64Array() # con 32 bits, el redondeo deja pasar a la del corte
	for g: _Glow in _glows:
		if g.seen:
			g.score = g.radius * g.energy * g.power * (KEEP_BONUS if g.want else 1.0) / (1.0 + mid.distance_squared_to(g.at) / 40000.0) * (1.0 + g.phase * 0.001) # la fase deshace los empates
			scores.append(g.score)
			g.shade = 0.8 if _near_wall(g.at, g.radius + g.tail.length() + 12.0) else 0.0
	var cut: float = -1.0
	if scores.size() > room:
		scores.sort()
		cut = scores[scores.size() - room - 1] # la primera que se queda fuera
	for g: _Glow in _glows:
		if g.seen:
			g.want = g.score > cut


# Las fijas se quedan con lo que sobra, y nunca con menos de MIN_FIXED.
func _add_fixed(delta: float) -> void:
	var room: int = clampi(MAX_LIGHTS - _used, MIN_FIXED, MAX_FIXED)
	for i: int in range(_seen.size()):
		var s: LightSources.Source = _seen[i]
		# Dos de margen: con el reparto justo, la última no va y viene
		if i < room - 2:
			s.want = true
		elif i >= room:
			s.want = false
		s.gain = move_toward(s.gain, 1.0 if s.want else 0.0, delta * 3.0)
		if s.gain > 0.0:
			_put(s.at, s.radius, s.color, s.energy * s.gain * LightSources.flicker(s.style, s.phase, _time), s.haze, 0.8)


# Lo que apenas cambia: luces fijas a la vista, las más cercanas primero, y si hay jefe despierto.
func _look_around() -> void:
	var before: Array[LightSources.Source] = _seen.duplicate()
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
	# Las de interactuables y botín se rehacen en cada batida: heredan lo encendidas que estaban
	for s: LightSources.Source in _seen:
		if s.fixed:
			continue
		for old: LightSources.Source in before:
			if not old.fixed and old.at.distance_squared_to(s.at) < 100.0:
				s.gain = old.gain
				s.want = old.want
				break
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
