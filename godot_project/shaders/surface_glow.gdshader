shader_type spatial;
// Bagliori bioluminescenti dalla superficie di Venere (sotto 42 km): chiazze organiche in
// coordinate del mondo (non scivolano col pilota), tre toni, pulsazione lenta per chiazza.
// Additivo e con nebbia propria piu' leggera: quella del mondo li cancellerebbe oltre ~1 km.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform float glow = 0.0;
uniform vec3 color_a : source_color = vec3(0.25, 1.0, 0.45);
uniform vec3 color_b : source_color = vec3(1.0, 0.2, 0.85);
uniform vec3 color_c : source_color = vec3(0.85, 1.0, 0.15);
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
			vec3 col = pick < 0.34 ? color_a : (pick < 0.67 ? color_b : color_c);
			float pulse = 0.5 + 0.5 * sin(TIME * (0.35 + 0.7 * hash12(c + 3.3)) + 6.2832 * hash12(c + 9.9));
			acc += col * blob * (0.35 + 0.65 * pulse);
		}
	}
	float dist = length(world_pos - CAMERA_POSITION_WORLD);
	float fog_k = exp(-dist * fog_density * fog_reach);
	float edge = 1.0 - smoothstep(fade_radius * 0.6, fade_radius, length(world_pos.xz - NODE_POSITION_WORLD.xz));
	ALBEDO = acc * brightness * glow * edge * fog_k;
}
