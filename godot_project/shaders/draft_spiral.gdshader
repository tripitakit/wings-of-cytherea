// Nastro a spirale delle correnti ascensionali e discensionali. Trasparenza dai colori dei
// vertici (bordi ed estremita' sfumati), svanisce vicino alla camera (near_fade_*).
// Nebbia calcolata qui, ridotta a fog_reach di quella della scena: con la scala 3x le colonne
// sono larghe piu' di un km e la nebbia della scena le cancellerebbe oltre ~450 m.
// Rumore voronoi agganciato alle UV (metri lungo e attraverso il nastro): il nastro sta fermo
// e le celle scorrono lungo il filo a flow_ms (positivo = verso la cima), cosi' si vede se la
// corrente sale o scende.
// Banchi di nubi: il nastro si disegna sempre dopo (render_priority) e senza depth buffer;
// la parte oltre un banco rispetto alla camera e' attenuata qui di deck_block.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 ribbon_color : source_color = vec4(0.95, 0.3, 0.2, 0.5);
uniform float near_fade_min = 15.0;
uniform float near_fade_max = 60.0;
uniform vec4 fog_color : source_color = vec4(0.8, 0.5, 0.2, 1.0);
uniform float fog_density = 0.0;
uniform float fog_reach = 0.3;
uniform float noise_cell_m = 40.0;
uniform float flow_ms = 0.0;
uniform vec4 deck_y = vec4(0.0);
uniform vec4 deck_block = vec4(0.0);
uniform float deck_fade_distance = 8400.0;
uniform float deck_soft_m = 60.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// x = distanza dal centro piu' vicino, y = distanza dal bordo della cella (F2 - F1),
// z = valore casuale della cella.
vec3 voronoi(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash2(cell + g);
			float d = length(g + o - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash2(cell + g + vec2(17.0, 5.0)).x;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d1, d2 - d1, id);
}

// Quanto i banchi tra camera e frammento lo coprono: 1 = libero, 0 = nascosto.
float deck_visibility(vec3 cam, vec3 frag) {
	float vis = 1.0;
	for (int i = 0; i < 4; i++) {
		if (deck_block[i] <= 0.0) {
			continue;
		}
		float dy = deck_y[i];
		// Lato del banco in [0, 1], sfumato sullo spessore del rilievo.
		float sc = smoothstep(-deck_soft_m, deck_soft_m, cam.y - dy);
		float sf = smoothstep(-deck_soft_m, deck_soft_m, frag.y - dy);
		float across = sc * (1.0 - sf) + (1.0 - sc) * sf;
		// Il banco svanisce lontano dalla camera (come nel suo shader): si guarda dove il
		// raggio lo attraversa.
		float t = clamp((dy - cam.y) / (frag.y - cam.y + 0.0001), 0.0, 1.0);
		float d = length(mix(cam.xz, frag.xz, t) - cam.xz);
		float far_fade = 1.0 - smoothstep(deck_fade_distance * 0.6, deck_fade_distance, d);
		vis *= 1.0 - across * deck_block[i] * far_fade;
	}
	return vis;
}

void fragment() {
	float dist = length(VERTEX);
	float near = smoothstep(near_fade_min, near_fade_max, dist);
	float fogf = 1.0 - exp(-fog_density * fog_reach * dist);
	vec2 flow_uv = vec2(UV.x - flow_ms * TIME, UV.y);
	vec3 vor = voronoi(flow_uv / max(noise_cell_m, 0.001));
	// Bordi delle celle scuri e trasparenti, cuori chiari: ogni cella ha una sua intensita'.
	float edge = smoothstep(0.0, 0.45, vor.y);
	float body = mix(0.6, 1.0, vor.z) * mix(0.8, 1.15, 1.0 - vor.x);
	vec3 col = ribbon_color.rgb * mix(0.7, 1.0, edge) * body;
	ALBEDO = mix(col, fog_color.rgb, fogf);
	float a = ribbon_color.a * COLOR.a * mix(0.45, 1.0, edge) * mix(0.6, 1.0, vor.z);
	vec3 frag_world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	a *= deck_visibility(CAMERA_POSITION_WORLD, frag_world);
	ALPHA = clamp(a * near * (1.0 - 0.6 * fogf), 0.0, 1.0);
}
