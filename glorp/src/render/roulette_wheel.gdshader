shader_type canvas_item;
// Rotor de la ruleta: gira una textura polar (x = ángulo, y = radio) y la aplasta en perspectiva.
// Calcula por píxel del juego, no de pantalla, para que siga siendo pixel art a cualquier tamaño.

uniform sampler2D strip : filter_nearest, repeat_enable;
uniform vec2 grid = vec2(162.0, 102.0); // tamaño del rectángulo en píxeles del juego
uniform float radius = 81.0;
uniform float squash = 0.62;
uniform float cone = 44.0;
uniform float spin = 0.0;
uniform float blur = 0.0; // radianes que recorre la estela

const vec2 LAMP = vec2(-0.55, -0.835);

void fragment() {
	vec2 p = floor(UV * grid) + 0.5 - grid * 0.5;
	p.y /= squash;
	float r = length(p);
	if (r >= radius) {
		COLOR = vec4(0.0);
	} else {
		float at = atan(p.y, p.x);
		float turn = (at - spin) / TAU;
		vec3 col = textureLod(strip, vec2(turn, r / radius), 0.0).rgb;
		if (blur > 0.004) {
			float s = blur / TAU;
			for (int i = 1; i < 5; i++) {
				col += textureLod(strip, vec2(turn + s * float(i) * 0.25, r / radius), 0.0).rgb;
			}
			col *= 0.2;
		}
		float lit;
		if (r < cone) {
			// Cono de ocho gajos: cada cara brilla al pasar bajo la lámpara
			float face = (floor(fract(turn) * 8.0) + 0.5) / 8.0 * TAU + spin;
			lit = 0.92 + 0.34 * dot(vec2(cos(face), sin(face)), LAMP);
		} else {
			lit = 0.96 + 0.20 * dot(vec2(cos(at), sin(at)), LAMP);
		}
		lit = floor(lit * 12.0 + 0.5) / 12.0;
		COLOR = vec4(min(col * lit, vec3(1.0)), 1.0);
	}
}
