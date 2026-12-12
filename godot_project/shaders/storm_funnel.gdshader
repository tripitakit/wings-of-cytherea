// Imbuto di un vortice di tempesta: un guscio di nuvola scura che gira, sale o scende e si
// contorce. Bande di rumore fBm 3D su coordinate cilindriche (si chiudono senza cuciture),
// attorcigliate con l'altezza. Piu' denso sulla sagoma, sfumato in cima, in fondo e vicino
// alla camera (sotto near_fade il frammento si scarta prima del rumore: costo basso da dentro).
// Nebbia calcolata qui, ridotta a fog_reach di quella della scena.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 storm_color : source_color = vec4(0.2, 0.15, 0.22, 1.0);
uniform vec4 rim_color : source_color = vec4(0.42, 0.36, 0.4, 1.0);
uniform float opacity : hint_range(0.0, 1.0) = 0.5;
// Rotazione delle bande (rad/s) e scorrimento verticale (altezze/s, + = sale).
uniform float swirl_speed = 0.1;
uniform float rise_speed = 0.0;
// Giri delle bande dal fondo alla cima.
uniform float twist = 1.5;
uniform float seed = 0.0;
// Rigonfiamenti (frazione del raggio) e ondeggiamento dell'asse (unita' locali, cresce salendo).
uniform float wobble = 0.08;
uniform float sway = 20.0;
uniform float shell_scale = 1.0;
uniform float near_fade = 40.0;
uniform float flash = 0.0;
// Nebbia propria, piu' leggera di quella della scena (fog_reach): il vortice si legge da lontano.
uniform vec4 fog_color : source_color = vec4(0.8, 0.5, 0.2, 1.0);
uniform float fog_density = 0.0;
uniform float fog_reach = 0.35;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
			mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
			mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v / 0.875;
}

varying float v_height;
varying float v_angle;

void vertex() {
	float ang = UV.x * TAU;
	float h = UV.y;
	v_height = h;
	v_angle = ang;
	float bulge = 1.0 + wobble * sin(h * 9.0 - TIME * 1.3 + ang * 3.0 + seed)
		+ wobble * 0.6 * sin(h * 17.0 + TIME * 2.1 - ang * 5.0 + seed * 2.0);
	VERTEX.xz *= bulge;
	// Asse che serpeggia: fermo in fondo, ampio in cima, uguale per tutti i gusci nel mondo.
	vec2 s = vec2(sin(TIME * 0.35 + h * 2.5), cos(TIME * 0.27 + h * 2.0));
	VERTEX.xz += s * sway * h / max(shell_scale, 0.01);
}

void fragment() {
	float dist = length(VERTEX);
	float near = smoothstep(near_fade * 0.4, near_fade, dist);
	if (near <= 0.0) {
		discard;
	}
	float ang = v_angle - TIME * swirl_speed + v_height * twist * TAU;
	vec3 q = vec3(cos(ang) * 2.2, sin(ang) * 2.2, v_height * 7.0 - TIME * rise_speed * 7.0 + seed);
	float n = fbm(q);
	float bands = smoothstep(0.3, 0.75, n);
	float facing = abs(dot(normalize(NORMAL), VIEW));
	float rim = 0.3 + 0.7 * (1.0 - facing * facing);
	float ends = smoothstep(0.0, 0.15, v_height) * (1.0 - smoothstep(0.88, 1.0, v_height));
	ALPHA = clamp(opacity * (0.2 + 0.8 * bands) * rim * ends * near, 0.0, 1.0);
	vec3 col = mix(storm_color.rgb, rim_color.rgb, clamp(n * 0.8 + (1.0 - facing) * 0.3, 0.0, 1.0));
	col += vec3(0.75, 0.78, 1.0) * flash * (0.35 + 0.65 * n);
	float fogf = 1.0 - exp(-fog_density * fog_reach * dist);
	ALBEDO = mix(col, fog_color.rgb, fogf);
}
