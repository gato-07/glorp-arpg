shader_type canvas_item;
// Chorretón de glorp en celdas de 2 px. k: 0 descubierto, 1 tapado.
// falling = 0: el frente baja tapando. falling = 1: la cola baja y destapa.
// still = 1: sin desplazamiento, el glorp cuaja por celdas.

uniform float k = 0.0;
uniform float falling = 0.0;
uniform float still = 0.0;
uniform float seed = 0.0;
uniform float clock = 0.0;

const vec2 GRID = vec2(320.0, 180.0);
const float REACH = 66.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7)) + seed * 7.3) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Cuánto cuelga cada columna: olas anchas con goterones redondeados encima
float hang(float x, float salt) {
	float wave = noise(vec2(x / 34.0, salt)) * 0.45;
	float id = floor(x / 15.0);
	float u = fract(x / 15.0) * 2.0 - 1.0;
	float w = 0.34 + 0.40 * hash(vec2(id, salt + 5.0));
	// Goterón de punta redonda; el hombro lo funde con la ola
	float drop = sqrt(max(0.0, 1.0 - u * u / (w * w))) * 0.16 + step(abs(u), w) * 0.55 * hash(vec2(id, salt));
	float neck = 0.10 * smoothstep(1.0, 0.3, abs(u));
	return clamp(wave + drop + neck, 0.0, 1.0);
}

float inside(vec2 c) {
	if (still > 0.5) {
		float n = noise(c / 11.0) * 0.93 + hash(c) * 0.07;
		return (k * 1.1 - 0.05 - n) * 24.0;
	}
	if (falling < 0.5) {
		return k * (GRID.y + REACH + 3.0) - REACH * (1.0 - hang(c.x, 3.0)) - c.y - 1.0;
	}
	return c.y - ((1.0 - k) * (GRID.y + REACH + 3.0) - REACH * (1.0 - hang(c.x, 11.0))) + 1.0;
}

void fragment() {
	vec2 c = floor(UV * GRID);
	float d = inside(c);
	if (d <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		float side = min(inside(c + vec2(-1.0, 0.0)), inside(c + vec2(1.0, 0.0)));
		float flow = noise(vec2(c.x / 7.0, c.y / 46.0 - clock * 2.6)) * 0.62 + noise(vec2(c.x / 21.0, c.y / 70.0 - clock * 1.7)) * 0.38;
		float dith = mod(c.x + c.y, 2.0) * 0.05;
		vec3 col = vec3(0.043, 0.145, 0.141);
		if (flow + dith > 0.42) { col = vec3(0.055, 0.227, 0.200); }
		if (flow + dith > 0.58) { col = vec3(0.078, 0.349, 0.282); }
		if (flow + dith > 0.74) { col = vec3(0.106, 0.522, 0.396); }
		// Burbujas atrapadas
		vec2 b = c / 24.0 + vec2(0.0, -clock * 1.1);
		vec2 cell = floor(b);
		vec2 at = vec2(hash(cell), hash(cell + 9.0)) * 0.6 + 0.2;
		float r = length((fract(b) - at) * 24.0) - (1.5 + 3.0 * hash(cell + 4.0));
		if (hash(cell + 2.0) > 0.55 && abs(r) < 0.8) { col = vec3(0.247, 0.839, 0.541); }
		if (d < 9.0) { col = mix(col, vec3(0.106, 0.561, 0.420), 0.75); }
		if (d < 5.0) { col = vec3(0.247, 0.839, 0.541); }
		if (still < 0.5) {
			// Lo que mira arriba brilla; lo que cuelga lleva el brillo en el costado
			if (falling > 0.5 && d < 2.6) { col = vec3(0.769, 1.0, 0.851); }
			if (falling < 0.5 && inside(c + vec2(-2.0, 0.0)) <= 0.0 && d > 4.0) { col = vec3(0.490, 0.961, 0.706); }
		}
		if (d < 1.5 || side <= 0.0) { col = vec3(0.043, 0.027, 0.063); }
		COLOR = vec4(col, 1.0);
	}
}
