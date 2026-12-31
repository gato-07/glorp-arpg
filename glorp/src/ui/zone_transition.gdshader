shader_type canvas_item;

// Transiciones de pantalla completa en rejilla de 640x360 (sin antialias ni degradados suaves).
// u_motif: 0=hub, 1=overworld, 2=ashen_foundry, 3=crystal_glacier,
//          4=volt_marsh, 5=bone_clockwork, 6=dungeon_boss, 7=death,
//          8=ashfrost_pass, 9=drowned_rails, 10=cave,
//          11=glass_dunes, 12=amber_hive, 13=endless_archive
// u_kind:  0=portal, 1=waypoint, 2=death, 3=cave
// u_phase: 0=closing, 1=covered, 2=revealing

uniform int u_motif = 0;
uniform int u_kind = 0;
uniform int u_phase = 0;
uniform float u_progress = 0.0;
uniform float u_time = 0.0;
uniform vec2 u_origin = vec2(0.5, 0.5);
uniform vec4 u_accent : source_color = vec4(0.941, 0.792, 0.455, 1.0);

const vec2 GRID = vec2(640.0, 360.0);
const float PI_VAL = 3.14159265359;
const float TAU_VAL = 6.28318530718;

// Matriz Bayer 4x4 sin arreglos locales (compatible con cualquier backend de Godot 4)
float bayer4(vec2 px) {
	int x = int(px.x) & 3;
	int y = int(px.y) & 3;
	int a = x ^ y;
	int val = ((a & 1) << 3) | ((y & 1) << 2) | (((a >> 1) & 1) << 1) | ((y >> 1) & 1);
	return (float(val) + 0.5) / 16.0;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
	float n = hash21(p);
	return vec2(n, hash21(p + n + 19.19));
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// Voronoi: devuelve vec3(dist_min, dist_edge, cell_hash)
vec3 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float md = 8.0;
	float md2 = 8.0;
	float cid = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md) {
				md2 = md;
				md = d;
				cid = hash21(n + g + vec2(7.3, 13.1));
			} else if (d < md2) {
				md2 = d;
			}
		}
	}
	float d1 = sqrt(md);
	float d2 = sqrt(md2);
	return vec3(d1, d2 - d1, cid);
}

// Selecciona en una paleta de 5 pasos usando tramado Bayer (sin degradados suaves)
vec3 quantize5(float t, float b, vec3 c0, vec3 c1, vec3 c2, vec3 c3, vec3 c4) {
	float v = clamp(t, 0.0, 1.0) * 4.0;
	int idx = int(floor(v)) + (fract(v) > b ? 1 : 0);
	idx = clamp(idx, 0, 4);
	if (idx == 0) return c0;
	if (idx == 1) return c1;
	if (idx == 2) return c2;
	if (idx == 3) return c3;
	return c4;
}

// --- 0: HUB (Bastion de Petrichor) - Engranajes de laton como iris mecanico ---
void eval_hub(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	vec2 c = (uv - vec2(0.5, 0.5)) * aspect;
	float r = length(c);
	float ang = atan(c.y, c.x);

	// 8 hojas de iris que giran y cierran desde el exterior hacia el centro
	float spin = (1.0 - p) * 1.15 + u_time * 0.20;
	float blade_idx = floor(mod((ang + spin + PI_VAL) / TAU_VAL * 8.0, 8.0));
	float blade_ang = mod(ang + spin + PI_VAL, TAU_VAL / 8.0) - (PI_VAL / 8.0);
	float blade_edge = r + blade_ang * 0.14;
	cov_val = clamp(1.0 - blade_edge / 1.04, 0.02, 0.96);

	vec3 dark_iron = vec3(0.055, 0.047, 0.086);
	vec3 bronze_dk = vec3(0.24, 0.18, 0.09);
	vec3 brass_mid = vec3(0.45, 0.34, 0.15);
	vec3 brass_hi  = vec3(0.76, 0.60, 0.28);
	vec3 brass_gl  = vec3(0.95, 0.82, 0.48);
	vec3 tesla     = vec3(0.26, 0.96, 0.90);

	// Engranajes concentricos girando en sentidos opuestos
	float tooth1 = step(0.5, fract((ang + u_time * 0.45) / TAU_VAL * 28.0));
	float ring1 = step(0.44, r) * step(r, 0.50 + tooth1 * 0.032);
	float tooth2 = step(0.5, fract((ang - u_time * 0.65) / TAU_VAL * 20.0));
	float ring2 = step(0.26, r) * step(r, 0.31 + tooth2 * 0.028);
	float tooth3 = step(0.5, fract((ang + u_time * 0.30) / TAU_VAL * 40.0));
	float ring3 = step(0.68, r) * step(r, 0.74 + tooth3 * 0.035);

	float shade = 0.28 + 0.20 * sin(blade_idx * (TAU_VAL / 8.0) + 0.6) + 0.20 * (1.0 - clamp(r, 0.0, 1.0));
	col = quantize5(shade, b, dark_iron, bronze_dk, brass_mid, brass_hi, brass_gl);

	if (ring1 > 0.5 || ring2 > 0.5 || ring3 > 0.5) {
		float g_hi = 0.55 + 0.35 * sin(ang * 2.0 + r * 10.0);
		col = quantize5(g_hi, b, bronze_dk, brass_mid, brass_hi, brass_gl, brass_gl);
	}

	// Costuras entre las 8 hojas del iris
	float seam = abs(blade_ang) * r;
	if (seam < 0.008 && r > 0.06) {
		col = dark_iron;
	} else if (seam < 0.014 && blade_ang > 0.0 && r > 0.08) {
		col = brass_gl;
	}

	// Remaches a lo largo de los anillos
	float riv_a = mod(ang + spin, TAU_VAL / 16.0) - (TAU_VAL / 32.0);
	float riv_d1 = length(vec2(riv_a * 0.58, r - 0.58));
	float riv_d2 = length(vec2(riv_a * 0.37, r - 0.37));
	if (riv_d1 < 0.013 || riv_d2 < 0.011) {
		col = brass_gl;
	} else if (riv_d1 < 0.018 || riv_d2 < 0.016) {
		col = dark_iron;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.035) {
		col = front_dist < 0.014 ? tesla : brass_gl;
	}
}

// --- 1: OVERWORLD (Paramo de Esporas) - Esporas y micelio que cubren la pantalla ---
void eval_overworld(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	vec2 c = (uv - vec2(0.5, 0.5)) * aspect;
	float r = length(c);
	vec3 vor = voronoi(uv * vec2(11.0, 6.5) + vec2(0.0, u_time * 0.06));
	float hyphae = 1.0 - smoothstep(0.0, 0.16, vor.y);
	float n = fbm(uv * vec2(8.0, 4.5) + vec2(sin(u_time * 0.25) * 0.3, u_time * 0.12));
	float edge_bias = clamp(1.0 - r / 1.02, 0.0, 1.0);

	cov_val = clamp(edge_bias * 0.58 + n * 0.32 + (1.0 - hyphae) * 0.14 - 0.04, 0.02, 0.96);

	vec3 c_abyss  = vec3(0.031, 0.067, 0.071);
	vec3 c_moss   = vec3(0.075, 0.175, 0.145);
	vec3 c_fungal = vec3(0.145, 0.355, 0.255);
	vec3 c_spore  = vec3(0.424, 0.851, 0.482);
	vec3 c_cyan   = vec3(0.259, 0.961, 0.902);

	float shade = n * 0.52 + hyphae * 0.48 * (0.65 + 0.35 * sin(u_time * 3.0 + vor.z * TAU_VAL));
	col = quantize5(shade, b, c_abyss, c_moss, c_fungal, c_spore, c_cyan);

	float pulse = 0.5 + 0.5 * sin(u_time * 3.8 + vor.z * 18.0);
	if (vor.x < 0.10 + pulse * 0.04) {
		col = (vor.z > 0.55) ? c_cyan : c_spore;
	} else if (vor.x < 0.14) {
		col = c_fungal;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.055) {
		col = (front_dist < 0.020) ? c_cyan : c_spore;
	}
}

// --- 2: ASHEN FOUNDRY (Forja Cenicienta) - Lava/escoria que cae y se enfria ---
void eval_foundry(vec2 uv, float p, float b, out float cov_val, out vec3 col) {
	float col_wave =
		sin(uv.x * 19.0 + 0.7) * 0.065 +
		sin(uv.x * 41.0 - 1.3) * 0.038 +
		vnoise(vec2(uv.x * 24.0, 2.0)) * 0.095;
	float drip = uv.y - col_wave;
	if (u_phase == 2) {
		vec3 vc = voronoi(uv * vec2(12.0, 7.0));
		cov_val = clamp((1.0 - uv.y) * 0.62 + vc.z * 0.30 + 0.04, 0.02, 0.96);
	} else {
		cov_val = clamp(drip * 0.84 + 0.06, 0.02, 0.96);
	}

	vec3 vor = voronoi(uv * vec2(10.0, 6.0) + vec2(0.0, -u_time * 0.08));
	float crack = 1.0 - smoothstep(0.0, 0.11, vor.y);
	float heat_pulse = 0.55 + 0.45 * sin(u_time * 4.2 + vor.z * 12.0);
	float rock_n = fbm(uv * vec2(14.0, 9.0));

	vec3 c_basalt  = vec3(0.067, 0.043, 0.055);
	vec3 c_slag    = vec3(0.165, 0.095, 0.115);
	vec3 c_crimson = vec3(0.720, 0.170, 0.115);
	vec3 c_molten  = vec3(1.000, 0.478, 0.220);
	vec3 c_white   = vec3(1.000, 0.941, 0.627);

	// Solo se ve incandescente justo en el filo real del frente de lava (evita manchas amarillas al mezclar con portal)
	float front_band = p - cov_val;
	float cooling = (front_band >= 0.0 && front_band < 0.14 && u_phase != 1) ? (1.0 - front_band / 0.14) : 0.0;

	float heat = max(cooling * 0.90, crack * heat_pulse * 0.78);
	if (heat > 0.24) {
		col = quantize5(heat, b, c_slag, c_crimson, c_molten, c_molten, c_white);
	} else {
		col = quantize5(rock_n * 0.45, b, c_basalt, c_slag, c_slag, c_crimson, c_molten);
	}

	if (p < 0.99 && front_band >= 0.0 && front_band < 0.032) {
		col = front_band < 0.012 ? c_white : c_molten;
	}
}

// --- 3: CRYSTAL GLACIER (Paramo Cristalino) - Escarcha desde bordes y se resquebraja ---
void eval_glacier(vec2 uv, float p, float b, out float cov_val, out vec3 col) {
	vec2 d = abs(uv - vec2(0.5, 0.5)) * 2.0;
	float border_dist = max(d.x, d.y);
	vec3 vor = voronoi(uv * vec2(11.0, 6.5));
	float needles = abs(sin(atan(uv.y - 0.5, uv.x - 0.5) * 12.0 + vor.x * 5.0)) * 0.10;

	if (u_phase == 2) {
		// Al revelar: se resquebraja en placas de hielo individuales
		cov_val = clamp(vor.z * 0.62 + (1.0 - border_dist) * 0.28 + 0.05, 0.02, 0.96);
	} else {
		// Al cerrar: la escarcha avanza desde los 4 bordes hacia el centro
		cov_val = clamp((1.0 - border_dist) * 0.78 + vor.x * 0.16 - needles + 0.06, 0.02, 0.96);
	}

	vec3 c_abyss   = vec3(0.035, 0.075, 0.155);
	vec3 c_mid     = vec3(0.085, 0.195, 0.375);
	vec3 c_crystal = vec3(0.180, 0.470, 0.745);
	vec3 c_cyan    = vec3(0.424, 0.831, 1.000);
	vec3 c_white   = vec3(0.920, 0.985, 1.000);

	float facet = fract(vor.z * 3.7 + sin(u_time * 1.4 + vor.z * 9.0) * 0.08);
	float shade = 0.20 + facet * 0.55;
	col = quantize5(shade, b, c_abyss, c_mid, c_crystal, c_cyan, c_white);

	float crack_w = (u_phase == 2) ? (0.045 + (1.0 - p) * 0.12) : 0.032;
	if (vor.y < crack_w) {
		col = (u_phase == 2 && vor.y < crack_w * 0.45) ? c_abyss : c_white;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.026) {
		col = front_dist < 0.011 ? c_white : c_cyan;
	}
}

// --- 4: VOLT MARSH (Cienaga Voltaica) - Agua con arcos electricos ---
void eval_marsh(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	float wave =
		sin(uv.x * 16.0 + u_time * 5.0) * 0.045 +
		sin(uv.x * 33.0 - u_time * 8.0) * 0.022;
	float rise = (1.0 - uv.y) + wave;
	cov_val = clamp(rise * 0.88 + 0.04, 0.02, 0.96);

	vec3 c_abyss = vec3(0.027, 0.067, 0.055);
	vec3 c_bog   = vec3(0.060, 0.155, 0.120);
	vec3 c_teal  = vec3(0.115, 0.285, 0.205);
	vec3 c_volt  = vec3(0.784, 0.941, 0.275);
	vec3 c_spark = vec3(0.925, 1.000, 0.955);

	vec2 c = (uv - vec2(0.5, 0.5)) * aspect;
	float rip = sin(length(c) * 34.0 - u_time * 6.5) * 0.5 + 0.5;
	float w_n = vnoise(vec2(uv.x * 18.0 + u_time * 1.6, uv.y * 10.0));
	col = quantize5(w_n * 0.35 + rip * 0.22, b, c_abyss, c_bog, c_teal, c_volt, c_spark);

	float tick = floor(u_time * 15.0);
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float band_y = 0.20 + fk * 0.30 + (hash21(vec2(tick, fk * 5.1)) - 0.5) * 0.10;
		float seg_x = floor(uv.x * 26.0);
		float j1 = (hash21(vec2(seg_x, tick + fk * 17.0)) - 0.5) * 0.09;
		float j2 = (hash21(vec2(seg_x + 1.0, tick + fk * 17.0)) - 0.5) * 0.09;
		float bolt_y = band_y + mix(j1, j2, fract(uv.x * 26.0));
		float dy = abs(uv.y - bolt_y);
		if (dy < 0.006) {
			col = c_spark;
		} else if (dy < 0.014) {
			col = c_volt;
		}
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.045) {
		col = front_dist < 0.016 ? c_spark : c_volt;
	}
}

// --- 5: BONE CLOCKWORK (Osario Mecanico) - Costillas y agujas de reloj que barren ---
void eval_bone(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	vec2 c = (uv - vec2(0.5, 0.5)) * aspect;
	float r = length(c);
	float clk_ang = fract((atan(c.x, -c.y)) / TAU_VAL);

	// 5 pares de costillas curvadas organicamente hacia el centro (sin aspecto plano)
	float sx = abs(uv.x - 0.5); // 0 en centro, 0.5 en bordes
	float sy = uv.y - 0.5;
	float curve_y = sy - sx * sx * 0.55;
	float rib_phase = curve_y * 10.5 + 0.5;
	float rib_local = fract(rib_phase) - 0.5;
	float rib_width = mix(0.17, 0.24, sx * 2.0);
	float rib_tip = 0.23 + abs(sy) * 0.16;
	float inside_rib = step(abs(rib_local), rib_width) * step(rib_tip, sx) * step(abs(sy), 0.46);
	float rib_outline = step(abs(rib_local), rib_width + 0.05) * step(rib_tip - 0.012, sx) * step(abs(sy), 0.47);

	float side_dist = sx * 2.0;
	float rib_cov = clamp((1.0 - side_dist) * 0.86 + (1.0 - inside_rib) * 0.08, 0.02, 0.96);
	float sweep_cov = clamp(clk_ang * 0.90 + 0.04, 0.02, 0.96);
	cov_val = min(sweep_cov, rib_cov + 0.14);

	vec3 c_crypt  = vec3(0.055, 0.043, 0.067);
	vec3 c_bronze = vec3(0.200, 0.155, 0.115);
	vec3 c_brass  = vec3(0.455, 0.355, 0.210);
	vec3 c_bone   = vec3(0.745, 0.655, 0.495);
	vec3 c_ivory  = vec3(0.935, 0.875, 0.720);

	// Esfera del reloj y anillos concentricos
	float ring = step(abs(r - 0.43), 0.015) + step(abs(r - 0.27), 0.010) + step(abs(r - 0.16), 0.008);
	float bg_n = vnoise(uv * vec2(16.0, 9.0)) * 0.14;
	col = quantize5(bg_n + ring * 0.42, b, c_crypt, c_bronze, c_brass, c_bone, c_ivory);

	// 12 marcas horarias y dientes del engranaje interior
	float tick_a = abs(fract(clk_ang * 12.0 + 0.5) - 0.5);
	if (r > 0.33 && r < 0.42 && tick_a < 0.085) {
		col = c_ivory;
	}
	// Vertebras a lo largo del eje central
	float vert = step(sx, 0.026) * step(0.18, sin(uv.y * 54.0));
	if (vert > 0.5 && r > 0.16) {
		col = quantize5(0.45 + (1.0 - sx / 0.026) * 0.45, b, c_crypt, c_bronze, c_brass, c_bone, c_ivory);
	}

	// Costillas sombreadas con volumen cilindrico y borde oscuro
	if (inside_rib > 0.5) {
		float cyl = 1.0 - abs(rib_local + 0.04) / max(0.05, rib_width);
		float tip_fade = clamp((sx - rib_tip) * 7.0, 0.25, 1.0);
		col = quantize5(0.28 + cyl * 0.62 * tip_fade, b, c_bronze, c_brass, c_bone, c_bone, c_ivory);
	} else if (rib_outline > 0.5) {
		col = c_crypt;
	}

	// Aguja principal barriendo el frente de la transicion
	float hand_ang = clamp(p, 0.0, 1.0);
	float da = abs(clk_ang - hand_ang);
	da = min(da, 1.0 - da);
	if (p > 0.02 && p < 0.99 && da * max(r, 0.06) < 0.013 && r < 0.95) {
		col = (da * max(r, 0.06) < 0.006) ? c_ivory : c_brass;
	}
}

// --- 6: DUNGEON BOSS (Catedral de la Bobina Oscura) - Vidriera oscura y telon ---
void eval_dungeon(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	float side = abs(uv.x - 0.5) * 2.0;
	float arch = abs(sin(uv.y * PI_VAL * 2.0)) * 0.08;
	cov_val = clamp((1.0 - side) * 0.88 + arch, 0.02, 0.96);

	vec3 c_lead   = vec3(0.032, 0.020, 0.052);
	vec3 c_velvet = vec3(0.110, 0.055, 0.195);
	vec3 c_purple = vec3(0.285, 0.120, 0.445);
	vec3 c_violet = vec3(0.680, 0.400, 0.980);
	vec3 c_cyan   = vec3(0.259, 0.961, 0.902);
	vec3 c_ruby   = vec3(0.560, 0.120, 0.300);

	vec2 c = (uv - vec2(0.5, 0.5)) * aspect;
	float r = length(c);
	float ang = atan(c.y, c.x);

	// Vidriera emplomada en rombos diagonales autenticos y columnas ojivales
	vec2 rp = vec2(uv.x * 16.0 + uv.y * 9.0, uv.x * 16.0 - uv.y * 9.0);
	vec2 rf = abs(fract(rp) - 0.5);
	float diamond_lead = step(0.43, max(rf.x, rf.y));
	float mullion = step(abs(fract(uv.x * 8.0) - 0.5), 0.032);
	float arch_rib = step(abs(fract(uv.y * 3.0) - 0.5 + abs(fract(uv.x * 8.0) - 0.5) * 0.55), 0.030);

	float pane_hash = hash21(floor(rp));
	float shimmer = 0.55 + 0.45 * sin(u_time * 2.8 + pane_hash * TAU_VAL);

	if (r < 0.38) {
		float petal = abs(fract((ang + PI_VAL) / TAU_VAL * 12.0) - 0.5);
		float ring_lead = step(abs(r - 0.37), 0.012) + step(abs(r - 0.24), 0.010) + step(abs(r - 0.12), 0.009);
		float spoke_lead = step(petal * r, 0.007);
		if (ring_lead > 0.5 || spoke_lead > 0.5) {
			col = c_lead;
		} else {
			int seg = int(floor(mod((ang + PI_VAL) / TAU_VAL * 12.0, 12.0)));
			if (r < 0.12) {
				col = (shimmer > 0.55) ? c_cyan : c_violet;
			} else if ((seg & 1) == 0) {
				col = quantize5(0.45 + shimmer * 0.4, b, c_velvet, c_purple, c_violet, c_violet, c_cyan);
			} else {
				col = quantize5(0.35 + shimmer * 0.4, b, c_lead, c_velvet, c_ruby, c_purple, c_violet);
			}
		}
	} else if (diamond_lead > 0.5 || mullion > 0.5 || arch_rib > 0.5) {
		col = c_lead;
	} else {
		float tone = 0.18 + pane_hash * 0.42 + shimmer * 0.16;
		col = (pane_hash > 0.80) ? c_ruby : quantize5(tone, b, c_lead, c_velvet, c_purple, c_violet, c_violet);
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.036) {
		col = front_dist < 0.014 ? c_violet : c_cyan;
	}
}

// --- 7: DEATH - Eclipse oscuro con grietas carmesi, distinto de todas las zonas ---
void eval_death(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	vec2 c = (uv - vec2(0.5, 0.5)) * aspect;
	float r = length(c);
	float ang = atan(c.y, c.x);

	// Coordenadas periodicas (cos, sin) para evitar costura en ang = +/-PI
	vec2 dir = vec2(cos(ang), sin(ang));
	float tendrils = fbm(dir * 2.4 + vec2(r * 2.8 - u_time * 0.45, 3.7)) * 0.22;
	cov_val = clamp(1.0 - (r + tendrils) / 1.12, 0.02, 0.96);

	vec3 c_void  = vec3(0.018, 0.012, 0.028);
	vec3 c_abyss = vec3(0.048, 0.028, 0.062);
	vec3 c_blood = vec3(0.340, 0.055, 0.115);
	vec3 c_crims = vec3(0.680, 0.115, 0.195);
	vec3 c_ash   = vec3(0.580, 0.520, 0.580);

	vec3 vor = voronoi(uv * vec2(8.0, 5.0));
	float vein = (1.0 - smoothstep(0.0, 0.075, vor.y)) * smoothstep(0.22, 0.78, r);
	float pulse = 0.5 + 0.5 * sin(u_time * 3.0 + vor.z * 8.0);
	col = quantize5(vein * 0.55 * pulse + r * 0.10, b, c_void, c_abyss, c_blood, c_crims, c_ash);

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.048) {
		col = (front_dist < 0.016) ? c_crims : c_blood;
	}
}

// --- 8: ASHFROST PASS (Cumbre de los Refrigeradores) - Ventisca de ceniza, basalto y brasas heladas ---
void eval_ashfrost(vec2 uv, float p, float b, out float cov_val, out vec3 col) {
	// Barrido diagonal de ventisca helada y ceniza
	float diag = uv.x * 0.62 + uv.y * 0.38;
	vec3 vor = voronoi(uv * vec2(12.0, 7.0) + vec2(-u_time * 0.14, u_time * 0.08));
	float gust = fbm(uv * vec2(9.0, 5.0) + vec2(-u_time * 0.6, u_time * 0.3)) * 0.16;
	if (u_phase == 2) {
		cov_val = clamp((1.0 - diag) * 0.64 + vor.z * 0.28 + 0.04, 0.02, 0.96);
	} else {
		cov_val = clamp(diag * 0.78 + gust + vor.x * 0.10 - 0.04, 0.02, 0.96);
	}

	vec3 c_basalt = vec3(0.055, 0.067, 0.098);
	vec3 c_ash    = vec3(0.165, 0.188, 0.235);
	vec3 c_frost  = vec3(0.420, 0.545, 0.655);
	vec3 c_ice    = vec3(0.745, 0.885, 0.960);
	vec3 c_ember  = vec3(0.950, 0.480, 0.210);
	vec3 c_hot    = vec3(1.000, 0.910, 0.580);

	float rock = fbm(uv * vec2(13.0, 8.0));
	float crack = 1.0 - smoothstep(0.0, 0.10, vor.y);
	float pulse = 0.5 + 0.5 * sin(u_time * 3.6 + vor.z * 14.0);
	col = quantize5(rock * 0.55 + vor.z * 0.28, b, c_basalt, c_ash, c_ash, c_frost, c_ice);

	// Grietas con brasas atrapadas bajo escarcha
	if (crack > 0.35 && vor.z > 0.42) {
		col = (crack * pulse > 0.65) ? c_hot : c_ember;
	} else if (vor.y < 0.04) {
		col = c_ice;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.040) {
		col = (front_dist < 0.015) ? c_ice : c_ember;
	}
}

// --- 9: DROWNED RAILS (Vias Anegadas) - Agua turbia sobre traviesas y railes convergentes ---
void eval_rails(vec2 uv, float p, float b, out float cov_val, out vec3 col) {
	float wave =
		sin(uv.x * 14.0 + u_time * 4.2) * 0.036 +
		sin(uv.x * 29.0 - u_time * 6.5) * 0.018;
	cov_val = clamp((1.0 - uv.y) * 0.88 + wave + 0.04, 0.02, 0.96);

	vec3 c_deep  = vec3(0.035, 0.075, 0.090);
	vec3 c_murk  = vec3(0.075, 0.165, 0.190);
	vec3 c_teal  = vec3(0.145, 0.310, 0.325);
	vec3 c_rust  = vec3(0.455, 0.280, 0.175);
	vec3 c_steel = vec3(0.580, 0.635, 0.675);
	vec3 c_sig   = vec3(0.435, 0.760, 0.660);
	vec3 c_amber = vec3(0.910, 0.720, 0.350);

	float n = vnoise(vec2(uv.x * 16.0 + u_time * 0.9, uv.y * 10.0));
	col = quantize5(n * 0.42 + (1.0 - uv.y) * 0.16, b, c_deep, c_murk, c_teal, c_teal, c_sig);

	// Via en perspectiva hacia el centro superior (traviesas + dos railes de acero)
	float persp = mix(0.28, 1.0, clamp(uv.y, 0.05, 1.0));
	float dx = abs(uv.x - 0.5) / persp;
	float tie_band = step(0.56, fract(uv.y * 14.0 / persp * 0.45));
	if (dx < 0.24 && tie_band > 0.5) {
		col = mix(c_deep, c_rust, 0.55);
	}
	float rail_d = abs(dx - 0.16);
	if (rail_d < 0.018) {
		col = (rail_d < 0.007) ? c_steel : c_rust;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.042) {
		col = (front_dist < 0.016) ? c_amber : c_sig;
	}
}

// --- 10: CAVE (Bajar a la caverna) - Pozo de roca concentrico y peldanos hacia la penumbra ---
void eval_cave(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	vec2 c = (uv - vec2(0.5, 0.5)) * aspect;
	float r = length(c);
	float ang = atan(c.y, c.x);
	vec2 dir = vec2(cos(ang), sin(ang));
	float jag = fbm(dir * 3.2 + vec2(r * 3.0, 1.7)) * 0.18;
	cov_val = clamp(1.0 - (r + jag) / 1.10, 0.02, 0.96);

	vec3 c_pit   = vec3(0.024, 0.020, 0.036);
	vec3 c_rock0 = vec3(0.075, 0.068, 0.095);
	vec3 c_rock1 = vec3(0.145, 0.135, 0.175);
	vec3 c_rock2 = vec3(0.240, 0.225, 0.275);
	vec3 c_glow  = mix(c_rock2, u_accent.rgb, 0.80);

	// Anillos de roca escalonada que sugieren bajar por un pozo
	float step_ring = fract(r * 9.0 + u_time * 0.65);
	float ridge = step(0.84, step_ring) * smoothstep(0.12, 0.65, r);
	vec3 vor = voronoi(uv * vec2(10.0, 6.0));
	float vein = (1.0 - smoothstep(0.0, 0.08, vor.y)) * smoothstep(0.25, 0.80, r);
	float pulse = 0.5 + 0.5 * sin(u_time * 2.8 + vor.z * 10.0);
	col = quantize5(r * 0.28 + ridge * 0.34 + vor.z * 0.16, b, c_pit, c_rock0, c_rock1, c_rock2, c_glow);
	if (vein * pulse > 0.58) {
		col = c_glow;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.042) {
		col = (front_dist < 0.015) ? c_glow : c_rock2;
	}
}

// --- 11: GLASS DUNES (Dunas de Vidrio) - Olas de arena que suben y vidrio fundido por el rayo ---
void eval_dunes(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	vec3 c_dark  = vec3(0.190, 0.110, 0.160);
	vec3 c_sand0 = vec3(0.420, 0.270, 0.290);
	vec3 c_sand1 = vec3(0.640, 0.440, 0.410);
	vec3 c_sand2 = vec3(0.850, 0.650, 0.540);
	vec3 c_glass = vec3(0.310, 0.850, 0.790);
	vec3 c_white = vec3(0.880, 1.000, 0.970);

	float crest = sin(uv.x * 7.0 + 1.3) * 0.10 + fbm(vec2(uv.x * 5.0, 3.1)) * 0.22;
	cov_val = clamp((1.0 - uv.y) * 0.80 + crest, 0.02, 0.96);

	// Dunas por capas: cara clara, sombra detras de la cresta
	float layer = uv.y * 6.0 + sin(uv.x * 9.0 + floor(uv.y * 6.0) * 2.1 + u_time * 0.35) * 0.55;
	float f = fract(layer);
	col = quantize5((1.0 - f) * 0.72 + uv.y * 0.12, b, c_dark, c_sand0, c_sand1, c_sand2, c_sand2);
	// Rayo hecho vidrio, de arriba abajo
	float row = floor(uv.y * 18.0);
	float zig = mix(hash21(vec2(row, 7.0)), hash21(vec2(row + 1.0, 7.0)), fract(uv.y * 18.0));
	for (int i = 0; i < 2; i++) {
		float at = (i == 0 ? 0.20 : 0.79) + (zig - 0.5) * (i == 0 ? 0.13 : -0.12);
		float d = abs(uv.x - at) * aspect.x;
		if (d < 0.020) {
			float run = fract(uv.y * 1.4 - u_time * 0.9 + float(i) * 0.5);
			col = (d < 0.007 || run > 0.88) ? c_white : c_glass;
		}
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.042) {
		col = (front_dist < 0.015) ? c_white : c_glass;
	}
}

// --- 12: AMBER HIVE (Colmena de Ambar) - Celdillas que se llenan de miel una a una ---
void eval_hive(vec2 uv, vec2 aspect, float p, float b, out float cov_val, out vec3 col) {
	vec3 c_dark  = vec3(0.130, 0.065, 0.025);
	vec3 c_brown = vec3(0.360, 0.190, 0.060);
	vec3 c_wax   = vec3(0.780, 0.520, 0.200);
	vec3 c_honey = vec3(0.940, 0.560, 0.060);
	vec3 c_gold  = vec3(1.000, 0.830, 0.420);

	// Rejilla hexagonal
	vec2 h = uv * aspect * 7.0;
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a0 = mod(h, s) - s * 0.5;
	vec2 a1 = mod(h - s * 0.5, s) - s * 0.5;
	vec2 g = dot(a0, a0) < dot(a1, a1) ? a0 : a1;
	vec2 id = floor((h - g) * 2.0 + 0.5);
	vec2 ag = abs(g);
	float edge = 0.5 - max(ag.x, ag.x * 0.5 + ag.y * 0.8660254);
	float rnd = hash21(id);

	vec2 mid = (h - g) / 7.0 - vec2(0.5) * aspect;
	cov_val = clamp(length(mid) / 1.12 + (rnd - 0.5) * 0.28 - edge * 0.10, 0.02, 0.96);

	float level = 0.35 + 0.35 * sin(u_time * 1.4 + rnd * 12.0);
	bool full = g.y > 0.40 - level;
	col = quantize5(edge * 0.8 + rnd * 0.28, b, c_dark, c_brown, c_brown, c_brown, c_brown);
	if (full) {
		col = (g.y < 0.45 - level) ? c_gold : ((rnd > 0.6) ? c_honey : c_honey * 0.78);
	}
	if (edge < 0.075) {
		col = (g.y < 0.0) ? c_wax : c_wax * 0.62;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.045) {
		col = (front_dist < 0.016) ? vec3(1.0, 0.95, 0.75) : c_gold;
	}
}

// --- 13: ENDLESS ARCHIVE (Archivo sin Fondo) - Paginas que tapan la pantalla y tinta que las cala ---
void eval_archive(vec2 uv, float p, float b, out float cov_val, out vec3 col) {
	vec3 c_ink   = vec3(0.060, 0.070, 0.160);
	vec3 c_blue  = vec3(0.200, 0.250, 0.500);
	vec3 c_shade = vec3(0.560, 0.480, 0.390);
	vec3 c_paper = vec3(0.830, 0.760, 0.620);
	vec3 c_light = vec3(0.970, 0.920, 0.800);

	// Hojas en damero desplazado, cada una con su turno
	vec2 q = uv * vec2(9.0, 5.0);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 cell = floor(q);
	vec2 f = fract(q);
	float rnd = hash21(cell + 3.7);
	float order = (cell.x + cell.y * 1.5) / 16.5;
	cov_val = clamp(order * 0.70 + rnd * 0.22 + f.x * 0.05, 0.02, 0.96);

	col = (rnd > 0.55) ? c_paper : c_paper * 0.90;
	if (f.x < 0.03 || f.y < 0.04) col = c_light;
	if (f.x > 0.96 || f.y > 0.94) col = c_shade;
	// Renglones que se escriben solos
	float line = floor(f.y * 9.0);
	float len = 0.45 + 0.42 * hash21(cell * 7.0 + line);
	float pen = clamp(fract(u_time * 0.35 + rnd) * 12.0 - line, 0.0, 1.0);
	if (line >= 1.0 && line <= 7.0 && fract(f.y * 9.0) > 0.62 && f.x > 0.12 && f.x < 0.12 + (len - 0.10) * pen) {
		col = (hash21(floor(vec2(f.x * 26.0, line)) + cell) > 0.22) ? c_blue : col;
	}
	// Mancha de tinta desde las esquinas
	float blot = fbm(uv * 5.0 + 2.0) + distance(uv, vec2(0.5)) * 0.75;
	if (blot > 0.94 + (b - 0.5) * 0.05) {
		col = (blot < 0.97) ? c_blue : c_ink;
	}

	float front_dist = p - cov_val;
	if (p < 0.99 && front_dist >= 0.0 && front_dist < 0.040) {
		col = (front_dist < 0.014) ? c_light : c_blue;
	}
}

void fragment() {
	if (u_progress <= 0.001) {
		discard;
	}

	vec2 px = floor(UV * GRID);
	vec2 uv = (px + 0.5) / GRID;
	vec2 aspect = vec2(GRID.x / GRID.y, 1.0);
	float b = bayer4(px);
	float p = clamp(u_progress, 0.0, 1.0);

	float cov_val = 0.5;
	vec3 col = vec3(0.04);

	if (u_motif == 0) {
		eval_hub(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 1) {
		eval_overworld(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 2) {
		eval_foundry(uv, p, b, cov_val, col);
	} else if (u_motif == 3) {
		eval_glacier(uv, p, b, cov_val, col);
	} else if (u_motif == 4) {
		eval_marsh(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 5) {
		eval_bone(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 6) {
		eval_dungeon(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 7) {
		eval_death(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 8) {
		eval_ashfrost(uv, p, b, cov_val, col);
	} else if (u_motif == 9) {
		eval_rails(uv, p, b, cov_val, col);
	} else if (u_motif == 11) {
		eval_dunes(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 12) {
		eval_hive(uv, aspect, p, b, cov_val, col);
	} else if (u_motif == 13) {
		eval_archive(uv, p, b, cov_val, col);
	} else {
		eval_cave(uv, aspect, p, b, cov_val, col);
	}

	// Modulacion segun kind: portal (vortice desde la posicion del jugador) vs waypoint (columna de luz)
	bool portal_rim = false;
	bool waypoint_beam = false;
	vec3 fx_col = u_accent.rgb;

	if (u_kind == 0 && u_motif != 7) {
		vec2 dp = (uv - u_origin) * aspect;
		float vr = length(dp);
		float vang = atan(dp.y, dp.x);
		float max_vr = max(
			max(length((vec2(0.0, 0.0) - u_origin) * aspect), length((vec2(1.0, 0.0) - u_origin) * aspect)),
			max(length((vec2(0.0, 1.0) - u_origin) * aspect), length((vec2(1.0, 1.0) - u_origin) * aspect))
		);
		float rn = clamp(vr / max(0.001, max_vr), 0.0, 1.0);
		float spiral = sin(vang * 5.0 - vr * 22.0 + u_time * 10.0) * 0.055;
		float vortex_val = clamp(rn + spiral, 0.02, 0.96);

		if (u_phase == 0) {
			cov_val = min(cov_val, vortex_val);
			float vdist = p - vortex_val;
			if (p < 0.98 && vdist >= 0.0 && vdist < 0.065) {
				portal_rim = true;
				fx_col = (vdist < 0.024) ? vec3(0.26, 0.96, 0.90) : u_accent.rgb;
			}
		} else if (u_phase == 2) {
			float inv_v = 1.0 - vortex_val;
			cov_val = mix(cov_val, inv_v, 0.55);
			float vdist = p - cov_val;
			if (p < 0.98 && vdist >= 0.0 && vdist < 0.055) {
				portal_rim = true;
				fx_col = (vdist < 0.022) ? vec3(0.26, 0.96, 0.90) : u_accent.rgb;
			}
		}
	} else if (u_kind == 1 && u_motif != 7) {
		float dx = abs(uv.x - u_origin.x);
		float beam_half = 0.018 + p * 0.20;
		float stripe = step(0.45, fract(px.x / 6.0));
		if (u_phase == 0) {
			float col_val = clamp(dx * 1.15 + uv.y * 0.10 - 0.02, 0.02, 0.96);
			cov_val = min(cov_val, col_val);
			if (p < 0.97 && dx < beam_half) {
				float core = 1.0 - dx / max(0.001, beam_half);
				if (core > 0.72 || (core > 0.35 && stripe > 0.5) || core > b) {
					waypoint_beam = true;
					fx_col = (core > 0.65) ? vec3(1.0, 0.97, 0.84) : u_accent.rgb;
				}
			}
		} else if (u_phase == 2) {
			float inv_col = 1.0 - clamp(dx * 1.15, 0.02, 0.96);
			cov_val = mix(cov_val, inv_col, 0.45);
			float reveal_beam = p * 0.14;
			if (p < 0.97 && dx < reveal_beam) {
				float core = 1.0 - dx / max(0.001, reveal_beam);
				if (core > 0.55 || core > b) {
					waypoint_beam = true;
					fx_col = (core > 0.62) ? vec3(1.0, 0.97, 0.84) : u_accent.rgb;
				}
			}
		}
	}

	// Cobertura 100% garantizada cuando p >= 0.995 o en fase tapada (u_phase == 1)
	bool covered = (p >= 0.995) || (u_phase == 1) || (p >= cov_val);

	if (!covered && p < 0.995) {
		float dither_band = (cov_val - p) / 0.045;
		if (dither_band < 1.0 && (1.0 - dither_band) > b) {
			covered = true;
		}
	}

	if (!covered) {
		if (waypoint_beam) {
			COLOR = vec4(fx_col, 1.0);
		} else {
			discard;
		}
	} else {
		if (portal_rim || waypoint_beam) {
			col = fx_col;
		}
		COLOR = vec4(col, 1.0);
	}
}
