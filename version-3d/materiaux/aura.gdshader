// Flammes d'énergie de l'aura du niveau maximum, sur un cône ouvert autour du héros.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 couleur : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float vitesse = 1.0;
uniform float force = 0.6;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Bruit qui se raccorde tout autour du cône (« tour » cases).
float bruit(vec2 p, float tour) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, tour);
	float x1 = mod(i.x + 1.0, tour);
	return mix(mix(hasard(vec2(x0, i.y)), hasard(vec2(x1, i.y)), f.x), mix(hasard(vec2(x0, i.y + 1.0)), hasard(vec2(x1, i.y + 1.0)), f.x), f.y);
}

void fragment() {
	float haut = 1.0 - UV.y;
	float t = TIME * vitesse;
	float n = bruit(vec2(UV.x * 12.0, UV.y * 3.0 + t * 2.2), 12.0) * 0.65 + bruit(vec2(UV.x * 24.0, UV.y * 6.0 + t * 3.6), 24.0) * 0.35;
	// Deux aplats nets, comme le reste du dessin.
	float flamme = n - haut * 0.72;
	float a = smoothstep(0.0, 0.05, flamme) * 0.45 + smoothstep(0.2, 0.25, flamme) * 0.55;
	ALBEDO = mix(couleur.rgb, vec3(1.0), 0.25 * smoothstep(0.24, 0.3, flamme));
	ALPHA = a * force * smoothstep(0.0, 0.06, haut);
}
