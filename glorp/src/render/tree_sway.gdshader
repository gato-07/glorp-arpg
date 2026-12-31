shader_type canvas_item;
// Balanceo de copa por filas enteras de píxeles: nítido, sin fotogramas de más. El pie no se mueve.

uniform float reach = 1.0;
varying flat float phase;
varying vec4 tint;

void vertex() {
	phase = MODEL_MATRIX[3].x * 0.031 + MODEL_MATRIX[3].y * 0.017;
	tint = COLOR;
}

void fragment() {
	float high = smoothstep(0.62, 0.10, UV.y);
	float row = floor(UV.y / TEXTURE_PIXEL_SIZE.y / 5.0);
	float gust = sin(TIME * 0.9 + phase) + 0.45 * sin(TIME * 2.1 + phase * 1.7 + row * 0.35);
	vec2 uv = UV + vec2(floor(gust * high * reach + 0.5) * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	if (uv.x < 0.0 || uv.x > 1.0) {
		c.a = 0.0;
	}
	COLOR = c * tint;
}
