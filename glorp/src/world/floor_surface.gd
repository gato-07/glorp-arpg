class_name FloorSurface
extends RefCounted
## Acabado del suelo de una zona, encima del dibujo de FloorPainter y sin tocar el mapa: redondea y
## desgasta los bordes entre terrenos, da volumen a las masas de muro, varía el tono en grande y
## mueve el agua, la lava y la bruma de los fosos. Es solo dibujo: las colisiones siguen por baldosas.

enum { ROOF, FLOOR, PATH, ACCENT, GAP, FACE }

## Lo que falta en una zona se toma de aquí.
## rock/shore/ground: cuánto se desgasta el borde del muro, de la orilla y del camino (0 = recto).
## roof/rim: color de la masa de muro y de su canto. warm/cool: tintes de las manchas grandes.
## flow: 0 quieto, 1 agua, 2 lava, 3 vacío. clouds: sombra de nubes que pasan.
const BASE: Dictionary = {
	"rock": 0.0, "shore": 0.0, "ground": 0.0, "roof": Color("#14141c"), "rim": Color("#3a3a4c"),
	"warm": Color(1.06, 1.03, 0.98), "cool": Color(0.92, 0.95, 1.0), "flow": 3, "shine": Color("#6a5488"), "clouds": 0.0,
}
const LOOKS: Dictionary = {
	GameEnums.ZoneType.HUB: {
		"roof": Color("#171a26"), "rim": Color("#4a4e63"), "warm": Color(1.08, 1.03, 0.95), "cool": Color(0.91, 0.94, 1.02),
	},
	GameEnums.ZoneType.OVERWORLD: {
		"rock": 1.0, "shore": 1.0, "ground": 1.0, "roof": Color("#0d1f1d"), "rim": Color("#3d6650"),
		"warm": Color(1.20, 1.14, 0.88), "cool": Color(0.84, 0.94, 1.02), "flow": 1, "shine": Color("#6fd8c4"), "clouds": 0.16,
	},
	GameEnums.ZoneType.ASHEN_FOUNDRY: {
		"rock": 0.5, "roof": Color("#150f0f"), "rim": Color("#5a3d30"),
		"warm": Color(1.14, 1.00, 0.92), "cool": Color(0.86, 0.87, 0.92), "flow": 2, "shine": Color("#ffc65a"),
	},
	GameEnums.ZoneType.CRYSTAL_GLACIER: {
		"rock": 0.9, "shore": 0.9, "roof": Color("#0e1b30"), "rim": Color("#6f9cc0"),
		"warm": Color(1.08, 1.07, 1.05), "cool": Color(0.82, 0.90, 1.03), "flow": 1, "shine": Color("#7cc4ec"), "clouds": 0.12,
	},
	GameEnums.ZoneType.VOLT_MARSH: {
		"rock": 1.0, "shore": 1.0, "roof": Color("#0f1a18"), "rim": Color("#45603a"),
		"warm": Color(1.14, 1.12, 0.86), "cool": Color(0.82, 0.93, 0.98), "flow": 1, "shine": Color("#5fb8a8"), "clouds": 0.14,
	},
	GameEnums.ZoneType.BONE_CLOCKWORK: {
		"rock": 0.4, "roof": Color("#18130f"), "rim": Color("#6a5a42"),
		"warm": Color(1.10, 1.02, 0.90), "cool": Color(0.88, 0.89, 0.95), "shine": Color("#b98f3e"),
	},
	GameEnums.ZoneType.ASHFROST_PASS: {
		"rock": 1.0, "shore": 0.8, "ground": 1.0, "roof": Color("#10141d"), "rim": Color("#5a6f86"),
		"warm": Color(1.12, 1.04, 0.98), "cool": Color(0.85, 0.92, 1.05), "shine": Color("#74d2f0"), "clouds": 0.14,
	},
	GameEnums.ZoneType.DROWNED_RAILS: {
		"rock": 0.9, "shore": 1.0, "roof": Color("#0f1a1c"), "rim": Color("#476660"),
		"warm": Color(1.14, 1.04, 0.92), "cool": Color(0.84, 0.95, 0.98), "flow": 1, "shine": Color("#6fc2b0"), "clouds": 0.12,
	},
	GameEnums.ZoneType.GLASS_DUNES: {
		"rock": 1.0, "shore": 0.8, "ground": 1.0, "roof": Color("#543840"), "rim": Color("#c89a86"),
		"warm": Color(1.18, 1.05, 0.90), "cool": Color(0.92, 0.86, 1.06), "flow": 1, "shine": Color("#8cf0e4"), "clouds": 0.10,
	},
	GameEnums.ZoneType.AMBER_HIVE: {
		"rock": 0.5, "shore": 0.7, "ground": 0.4, "roof": Color("#28160a"), "rim": Color("#b47c30"),
		"warm": Color(1.18, 1.06, 0.80), "cool": Color(0.92, 0.82, 0.84), "flow": 1, "shine": Color("#ffc848"),
	},
	GameEnums.ZoneType.ENDLESS_ARCHIVE: {
		"roof": Color("#171420"), "rim": Color("#6c5040"),
		"warm": Color(1.12, 1.04, 0.90), "cool": Color(0.84, 0.89, 1.08), "shine": Color("#6a80d8"),
	},
	GameEnums.ZoneType.DUNGEON_BOSS: {
		"roof": Color("#120c1e"), "rim": Color("#54427a"),
		"warm": Color(1.10, 0.98, 1.00), "cool": Color(0.86, 0.90, 1.06), "shine": Color("#9a6bff"),
	},
}
## En las cavernas mandan la roca y lo que brilla; el color de la masa sale de BiomeFloors.
const CAVES: Dictionary = {
	GameEnums.ZoneType.OVERWORLD: [1, Color("#3f9a7c")],
	GameEnums.ZoneType.ASHEN_FOUNDRY: [2, Color("#f07834")],
	GameEnums.ZoneType.CRYSTAL_GLACIER: [1, Color("#4f9ccc")],
	GameEnums.ZoneType.VOLT_MARSH: [1, Color("#4f9a94")],
	GameEnums.ZoneType.BONE_CLOCKWORK: [3, Color("#b98f3e")],
	GameEnums.ZoneType.DUNGEON_BOSS: [3, Color("#b46bff")],
	GameEnums.ZoneType.GLASS_DUNES: [1, Color("#4fd8c8")],
	GameEnums.ZoneType.AMBER_HIVE: [1, Color("#ffb52e")],
	GameEnums.ZoneType.ENDLESS_ARCHIVE: [3, Color("#6a80ff")],
}

const CODE: String = "shader_type canvas_item;
uniform sampler2D tiles : filter_nearest, repeat_disable; // r: clase * 32, g: distancia al suelo * 32
uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec3 wear; // muro, orilla, camino
uniform vec3 roof;
uniform vec3 rim;
uniform vec3 warm;
uniform vec3 cool;
uniform vec3 shine;
uniform int flow = 0;
uniform float clouds = 0.0;

float bayer(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int m[16] = int[16](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i.x + i.y * 4]) + 0.5) / 16.0;
}

vec4 cell(ivec2 t) {
	return texelFetch(tiles, clamp(t, ivec2(0), textureSize(tiles, 0) - 1), 0);
}

int kind(vec4 c) { return int(c.r * 255.0 / 32.0 + 0.5); }
float is_wall(int k) { return (k == 0 || k == 5) ? 1.0 : 0.0; }

// Baldosa vecina de donde sacar el dibujo al cambiar de terreno: la más cercana que valga
vec2 borrow(vec2 p, vec2 side, vec2 gap, bool h, bool v, bool d) {
	vec2 q = p;
	if (h && (gap.x <= gap.y || !v)) { q.x += side.x * (gap.x * 2.0); }
	else if (v) { q.y += side.y * (gap.y * 2.0); }
	else if (d) { q += side * (gap * 2.0); }
	return q;
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 p = floor(UV * size) + 0.5;
	ivec2 t = ivec2(p / 16.0);
	vec2 f = fract(p / 16.0) - 0.5;
	vec2 side = vec2(f.x < 0.0 ? -1.0 : 1.0, f.y < 0.0 ? -1.0 : 1.0);
	vec2 a = abs(f);
	vec2 gap = (0.5 - a) * 16.0;
	ivec2 s = ivec2(side);
	vec4 c0 = cell(t);
	vec4 ch = cell(t + ivec2(s.x, 0));
	vec4 cv = cell(t + ivec2(0, s.y));
	vec4 cd = cell(t + s);
	int k = kind(c0);
	int kh = kind(ch);
	int kv = kind(cv);
	int kd = kind(cd);
	vec4 w = vec4((1.0 - a.x) * (1.0 - a.y), a.x * (1.0 - a.y), (1.0 - a.x) * a.y, a.x * a.y);
	float dots = bayer(floor(p));
	float rough = texture(grain, p / 90.0).r - 0.5 + (texture(grain, p.yx / 37.0 + 0.3).r - 0.5) * 0.6;
	float solid = dot(w, vec4(is_wall(k), is_wall(kh), is_wall(kv), is_wall(kd))) + rough * 0.42 * wear.x;
	vec2 q = p;
	int now = k;

	// Muro contra suelo. Las caras de los muros y las losas marcadas no se tocan
	if (wear.x > 0.0 && k != 5 && k != 3) {
		if (k == 0 && solid < 0.5) {
			bool h = is_wall(kh) < 0.5 && kh != 3;
			bool v = is_wall(kv) < 0.5 && kv != 3;
			bool d = is_wall(kd) < 0.5 && kd != 3;
			q = borrow(p, side, gap, h, v, d);
		} else if (k != 0 && solid >= 0.5) {
			q = borrow(p, side, gap, kh == 0, kv == 0, kd == 0);
		}
		now = kind(cell(ivec2(q / 16.0)));
	}
	// Orilla y borde del camino
	float wet = dot(w, vec4(k == 4 ? 1.0 : 0.0, kh == 4 ? 1.0 : 0.0, kv == 4 ? 1.0 : 0.0, kd == 4 ? 1.0 : 0.0));
	if (q == p && now != 0 && now != 5 && now != 3) {
		float shore = wet + rough * 0.40 * wear.y;
		if (wear.y > 0.0 && now == 4 && shore < 0.5) {
			q = borrow(p, side, gap, kh == 1 || kh == 2, kv == 1 || kv == 2, kd == 1 || kd == 2);
		} else if (wear.y > 0.0 && now != 4 && shore >= 0.5) {
			q = borrow(p, side, gap, kh == 4, kv == 4, kd == 4);
		} else if (wear.z > 0.0 && now != 4) {
			float road = dot(w, vec4(k == 2 ? 1.0 : 0.0, kh == 2 ? 1.0 : 0.0, kv == 2 ? 1.0 : 0.0, kd == 2 ? 1.0 : 0.0));
			road += (rough * 0.62 + (dots - 0.5) * 0.10) * wear.z;
			if (now == 2 && road < 0.5) { q = borrow(p, side, gap, kh == 1, kv == 1, kd == 1); }
			else if (now == 1 && road >= 0.5) { q = borrow(p, side, gap, kh == 2, kv == 2, kd == 2); }
		}
		now = kind(cell(ivec2(q / 16.0)));
	}

	vec3 col = texture(TEXTURE, q / size).rgb;
	float big = texture(grain, p / 410.0).r * 0.65 + texture(grain, p.yx / 173.0 + 0.6).r * 0.35;

	if (now == 0) {
		// Masa de muro: canto iluminado, roca con bultos cerca del borde y negrura hacia dentro
		float deep = dot(w, vec4(c0.g, k == 0 ? ch.g : c0.g, cv.g, cd.g)) * 255.0 / 32.0;
		float lump = texture(grain, p / vec2(61.0, 47.0) + 0.17).r + (dots - 0.5) * 0.10;
		float tone = lump > 0.60 ? 1.55 : (lump > 0.46 ? 1.22 : 1.0);
		float fade = clamp(1.0 - (deep - 0.6) / 2.6, 0.0, 1.0);
		col = roof * mix(0.72, tone, fade);
		float in_px = (solid - 0.5) * 16.0;
		if (is_wall(kh) + is_wall(kv) + is_wall(kd) < 3.0 || k != 0) {
			if (in_px < 1.1) { col = mix(roof, rim, 0.95); }
			else if (in_px < 2.6 + rough * 2.0) { col = mix(roof, rim, 0.52); }
			else if (in_px < 4.4 + rough * 5.0) { col = mix(roof, rim, 0.24); }
		}
	} else if (now == 4) {
		float beat = floor(TIME * 7.0) / 7.0;
		bool bank = kind(cell(ivec2(p / 16.0) + ivec2(0, -1))) != 4 && fract(p.y / 16.0) < 0.42;
		if (flow == 1 && !bank) {
			// Olas: la línea fina donde se cruzan dos ruidos aplastados, y solo a ratos
			float ripple = texture(grain, vec2(p.x / 210.0 + beat * 0.010, p.y / 58.0 - beat * 0.016)).r * 0.5
				+ texture(grain, vec2(p.x / 133.0 - beat * 0.014, p.y / 41.0 + beat * 0.009)).r * 0.5;
			float calm = texture(grain, p / vec2(190.0, 120.0) + vec2(beat * 0.006, 0.4)).r;
			col *= 0.90 + big * 0.24;
			if (abs(ripple - 0.5) < 0.016 && calm > 0.44) { col = mix(col, shine, calm > 0.60 ? 0.42 : 0.22); }
			float edge = (wet - 0.5) * 16.0 - 1.6 - sin(beat * 1.1 + big * 22.0) * 1.1;
			if (wet < 0.99 && abs(edge) < 0.6 && rough > -0.16) { col = mix(col, shine, 0.55); }
		} else if (flow == 2 && !bank) {
			float melt = texture(grain, p / vec2(120.0, 80.0) + vec2(beat * 0.014, beat * 0.008)).r * 0.6
				+ texture(grain, p / vec2(47.0, 39.0) - vec2(beat * 0.010, -beat * 0.013)).r * 0.4;
			melt += (dots - 0.5) * 0.05;
			// Costra oscura a la deriva con las vetas vivas entre placa y placa
			if (abs(melt - 0.50) < 0.022) { col = mix(col, shine, 0.55); }
			else if (abs(melt - 0.50) < 0.060) { col = mix(col, shine, 0.20); }
			else if (melt < 0.40) { col *= 0.66; }
			else if (melt > 0.62) { col *= 0.80; }
		} else if (flow == 3 && !bank) {
			float haze = texture(grain, p / vec2(170.0, 90.0) + vec2(beat * 0.012, -beat * 0.005)).r + (dots - 0.5) * 0.34;
			col = mix(col, shine, haze > 0.66 ? 0.11 : (haze > 0.52 ? 0.05 : 0.0));
		}
	} else if (now != 5) {
		// Manchas grandes de tono, a tres pasos y tramadas, en vez del mismo color de punta a punta
		float zone = clamp((big - 0.5) * 3.4 + (dots - 0.5) * 0.55, -1.0, 1.0);
		zone = floor(zone * 2.0 + 0.5) * 0.5;
		float amount = now == 1 ? 1.0 : 0.6;
		col *= mix(vec3(1.0), zone > 0.0 ? warm : cool, abs(zone) * amount);
		// Pie del muro: la sombra se va perdiendo en vez de cortarse
		if (kind(cell(t + ivec2(0, -1))) == 5) {
			float foot = fract(p.y / 16.0) * 16.0 + (dots - 0.5) * 5.0;
			col *= foot < 4.0 ? 0.74 : (foot < 9.0 ? 0.87 : 1.0);
		}
		float near = (solid - 0.5) * 16.0;
		if (wear.x > 0.0 && near > -2.4 + rough * 2.0) { col *= 0.72; }
		if (wear.y > 0.0 && flow == 1 && (wet + rough * 0.40 * wear.y - 0.5) * 16.0 > -2.2) { col *= 0.80; }
	}
	if (clouds > 0.0 && now != 0) {
		float shade = texture(grain, p / 760.0 + vec2(TIME * 0.0065, TIME * 0.0024)).r + (dots - 0.5) * 0.07;
		col *= 1.0 - clouds * (shade > 0.58 ? 1.0 : (shade > 0.52 ? 0.5 : 0.0));
	}
	COLOR.rgb = col;
}
"

static var _shader: Shader = null
static var _grain: ImageTexture = null


static func look_of(zone: ZoneData) -> Dictionary:
	var look: Dictionary = BASE.duplicate()
	look.merge(LOOKS.get(zone.zone_type, {}) as Dictionary, true)
	if zone.underground:
		var tones: Array[Color] = BiomeFloors.cave_wall_tones(zone.zone_type)
		var own: Array = CAVES.get(zone.zone_type, [3, Color("#6a5488")])
		look.merge({"rock": 1.0, "shore": 0.9, "ground": 0.7, "roof": tones[0], "rim": tones[1], "flow": own[0], "shine": own[1], "clouds": 0.0}, true)
	return look


static func material_for(zone: ZoneData) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var look: Dictionary = look_of(zone)
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("tiles", ImageTexture.create_from_image(tile_map(zone)))
	mat.set_shader_parameter("grain", _noise())
	mat.set_shader_parameter("wear", Vector3(look["rock"], look["shore"], look["ground"]))
	for key: String in ["roof", "rim", "warm", "cool", "shine"]:
		var c: Color = look[key]
		mat.set_shader_parameter(key, Vector3(c.r, c.g, c.b))
	mat.set_shader_parameter("flow", int(look["flow"]))
	mat.set_shader_parameter("clouds", float(look["clouds"]))
	return mat


## Un píxel por baldosa: su clase y, en los muros, a cuántas baldosas queda el suelo (hasta 7).
static func tile_map(zone: ZoneData) -> Image:
	var w: int = zone.width
	var h: int = zone.height
	var kinds := PackedByteArray()
	kinds.resize(w * h)
	var far := PackedByteArray()
	far.resize(w * h)
	far.fill(7)
	var ring := PackedInt32Array()
	for i: int in range(w * h):
		match zone.tiles[i]:
			ZoneData.TileType.WALL, ZoneData.TileType.VOID:
				var below: int = zone.tiles[i + w] if i + w < w * h else ZoneData.TileType.VOID
				var face: bool = zone.tiles[i] == ZoneData.TileType.WALL and below != ZoneData.TileType.WALL and below != ZoneData.TileType.VOID
				kinds[i] = FACE if face else ROOF
				continue
			ZoneData.TileType.FLOOR:
				kinds[i] = FLOOR
			ZoneData.TileType.PATH:
				kinds[i] = PATH
			ZoneData.TileType.ACCENT:
				kinds[i] = ACCENT
			_:
				kinds[i] = GAP
		far[i] = 0
		ring.append(i)
	for step: int in range(1, 7):
		var next := PackedInt32Array()
		for i: int in ring:
			var x: int = i % w
			var y: int = i / w
			for n: int in [i - 1 if x > 0 else i, i + 1 if x < w - 1 else i, i - w if y > 0 else i, i + w if y < h - 1 else i]:
				if far[n] == 7:
					far[n] = step
					next.append(n)
		ring = next
	var data := PackedByteArray()
	data.resize(w * h * 2)
	for i: int in range(w * h):
		data[i * 2] = kinds[i] * 32
		data[i * 2 + 1] = far[i] * 32
	return Image.create_from_data(w, h, false, Image.FORMAT_RG8, data)


## Ruido de valor que se repite sin costura, hecho a mano para que esté listo en el primer cuadro.
static func _noise() -> ImageTexture:
	if _grain != null:
		return _grain
	const N: int = 128
	var data := PackedByteArray()
	data.resize(N * N)
	for y: int in range(N):
		for x: int in range(N):
			var v: float = 0.0
			var part: float = 0.62
			var cells: int = 8
			for octave: int in range(2):
				var step: int = N / cells
				var u: float = smoothstep(0.0, 1.0, float(x % step) / float(step))
				var r: float = smoothstep(0.0, 1.0, float(y % step) / float(step))
				var gx: int = x / step
				var gy: int = y / step
				var top: float = lerpf(_dot(gx, gy, cells), _dot(gx + 1, gy, cells), u)
				var low: float = lerpf(_dot(gx, gy + 1, cells), _dot(gx + 1, gy + 1, cells), u)
				v += lerpf(top, low, r) * part
				part = 0.38
				cells *= 2
			data[y * N + x] = int(clampf((v - 0.5) * 1.35 + 0.5, 0.0, 1.0) * 255.0)
	_grain = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_L8, data))
	return _grain


static func _dot(x: int, y: int, cells: int) -> float:
	return float(PixelArtFactory._hash2(posmod(x, cells), posmod(y, cells), 90 + cells) & 255) / 255.0
