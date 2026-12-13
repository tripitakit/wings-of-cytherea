// Nastro a spirale delle correnti ascensionali e discensionali. Trasparenza dai colori dei
// vertici (bordi ed estremita' sfumati), svanisce vicino alla camera (near_fade_*).
// Nebbia calcolata qui, ridotta a fog_reach di quella della scena: con la scala 3x le colonne
// sono larghe piu' di un km e la nebbia della scena le cancellerebbe oltre ~450 m.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled, fog_disabled;

uniform vec4 ribbon_color : source_color = vec4(0.95, 0.3, 0.2, 0.5);
uniform float near_fade_min = 15.0;
uniform float near_fade_max = 60.0;
uniform vec4 fog_color : source_color = vec4(0.8, 0.5, 0.2, 1.0);
uniform float fog_density = 0.0;
uniform float fog_reach = 0.3;

void fragment() {
	float dist = length(VERTEX);
	float near = smoothstep(near_fade_min, near_fade_max, dist);
	float fogf = 1.0 - exp(-fog_density * fog_reach * dist);
	ALBEDO = mix(ribbon_color.rgb, fog_color.rgb, fogf);
	ALPHA = clamp(ribbon_color.a * COLOR.a * near * (1.0 - 0.6 * fogf), 0.0, 1.0);
}
