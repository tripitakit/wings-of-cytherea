shader_type spatial;
// Bagliori bioluminescenti dalla superficie di Venere (sotto 46 km): chiazze organiche in
// coordinate del mondo (non scivolano col pilota), fucsia e arancio, pulsazione lenta per chiazza.
// Sopra, scariche elettromagnetiche di profondita': saette orizzontali ramificate e brevi, decise
// da AtmosphereVisuals (bolt_*), con lo stesso inviluppo di surface_bolt_envelope().
// Additivo e con nebbia propria piu' leggera: quella del mondo li cancellerebbe oltre ~1 km.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform float glow = 0.0;
uniform vec3 color_a : source_color = vec3(1.0, 0.16, 0.72);
uniform vec3 color_b : source_color = vec3(1.0, 0.42, 0.06);
uniform vec3 bolt_color : source_color = vec3(1.0, 0.82, 0.98);
uniform vec2 bolt_a[3];
uniform vec2 bolt_b[3];
uniform float bolt_seed[3];
uniform float bolt_age[3];
uniform float bolt_duration = 0.7;
uniform float bolt_width_m = 7.0;
uniform float bolt_glow_m = 70.0;
uniform float bolt_halo_m = 700.0;
uniform float cell_m = 520.0;
uniform float fade_radius = 3800.0;
uniform float brightness = 1.3;
uniform float halo = 0.45;
uniform float fog_density = 0.0;
uniform float fog_reach = 0.12;

varying vec3 world_pos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), u.x),
		mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	float u = f * f * (3.0 - 2.0 * f);
	return mix(hash12(vec2(i, 3.7)), hash12(vec2(i + 1.0, 3.7)), u);
}

// Spostamento laterale frastagliato lungo la saetta, nullo agli estremi.
float jag(float t, float s) {
	float n = noise1(t * 7.0 + s) * 0.6 + noise1(t * 19.0 + s * 1.7) * 0.28 + noise1(t * 47.0 + s * 2.3) * 0.12;
	return (n - 0.5) * sin(3.14159 * t);
}

// Distanza (m) da un tratto a->b frastagliato; amp = ampiezza laterale in frazione della lunghezza.
float bolt_dist(vec2 p, vec2 a, vec2 b, float s, float amp) {
	vec2 ab = b - a;
	float len = max(length(ab), 1.0);
	vec2 dir = ab / len;
	vec2 nrm = vec2(-dir.y, dir.x);
	float t = dot(p - a, dir) / len;
	float tc = clamp(t, 0.0, 1.0);
	vec2 q = a + ab * tc + nrm * jag(tc, s) * len * amp;
	return length(p - q);
}

float bolt_env(float age) {
	if (age < 0.0 || age >= bolt_duration) {
		return 0.0;
	}
	return clamp(exp(-3.5 * age) * (0.6 + 0.4 * cos(age * 45.0)), 0.0, 1.0);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 w = world_pos.xz / cell_m;
	vec2 ci = floor(w);
	// Bordo organico: la posizione viene deformata da un rumore lento.
	vec2 warp = vec2(vnoise(w * 1.7 + TIME * 0.03), vnoise(w * 1.7 + 17.0 - TIME * 0.025)) - 0.5;
	vec2 q = w + warp * 0.45;
	vec3 acc = vec3(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = ci + vec2(float(x), float(y));
			if (hash12(c + 21.0) < 0.3) {
				continue;   // celle vuote: le chiazze restano sparse
			}
			vec2 center = c + 0.2 + 0.6 * hash22(c);
			float r = 0.2 + 0.3 * hash12(c + 7.1);
			float d = length(q - center);
			// Nucleo morbido piu' alone largo: bagliore, non macchia netta.
			float core = smoothstep(r, 0.0, d);
			float blob = core * core + halo * exp(-d * d / (r * r * 1.8));
			float pick = hash12(c + 13.7);
			vec3 col = mix(color_a, color_b, smoothstep(0.35, 0.65, pick));
			float pulse = 0.5 + 0.5 * sin(TIME * (0.35 + 0.7 * hash12(c + 3.3)) + 6.2832 * hash12(c + 9.9));
			acc += col * blob * (0.35 + 0.65 * pulse);
		}
	}
	// Scariche: saetta principale piu' BRANCHES rami che partono lungo il percorso.
	vec2 p = world_pos.xz;
	vec3 bolts = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float e = bolt_env(bolt_age[i]);
		if (e <= 0.0) {
			continue;
		}
		vec2 a = bolt_a[i];
		vec2 b = bolt_b[i];
		float s = bolt_seed[i];
		vec2 ab = b - a;
		float len = max(length(ab), 1.0);
		vec2 dir = ab / len;
		vec2 nrm = vec2(-dir.y, dir.x);
		float d = bolt_dist(p, a, b, s, 0.14);
		float line = exp(-d / bolt_width_m) + 0.35 * exp(-d / bolt_glow_m);
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float t0 = 0.2 + 0.22 * fk + 0.1 * hash12(vec2(s, fk));
			vec2 start = a + ab * t0 + nrm * jag(t0, s) * len * 0.14;
			float side = hash12(vec2(fk, s + 5.0)) < 0.5 ? -1.0 : 1.0;
			float ang = side * (0.45 + 0.5 * hash12(vec2(s + 9.0, fk)));
			vec2 bdir = dir * cos(ang) + nrm * sin(ang);
			vec2 end = start + bdir * len * (0.22 + 0.2 * hash12(vec2(fk + 3.0, s)));
			float db = bolt_dist(p, start, end, s + 11.0 * (fk + 1.0), 0.18);
			line += 0.6 * exp(-db / (bolt_width_m * 0.7)) + 0.2 * exp(-db / (bolt_glow_m * 0.7));
		}
		// Lampo: alone largo attorno al centro della scarica.
		float halo_d = length(p - (a + b) * 0.5);
		bolts += e * (bolt_color * line * 2.2 + color_a * 0.45 * exp(-halo_d / (bolt_halo_m + len * 0.3)));
	}
	// Le scariche non scalano con la rampa: nascono solo con i bagliori accesi (AtmosphereVisuals).

	float dist = length(world_pos - CAMERA_POSITION_WORLD);
	float fog_k = exp(-dist * fog_density * fog_reach);
	float edge = 1.0 - smoothstep(fade_radius * 0.6, fade_radius, length(world_pos.xz - NODE_POSITION_WORLD.xz));
	ALBEDO = (acc * glow + bolts) * brightness * edge * fog_k;
}
