// Le feu d'un dragon : des langues nettes, dessinées en trois tons comme sur une illustration.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform vec4 bord : source_color = vec4(0.8, 0.12, 0.02, 1.0);
uniform vec4 couleur : source_color = vec4(1.0, 0.42, 0.1, 1.0);
uniform vec4 coeur : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float phase = 0.0;
// Hauteur des flammes au bord et au milieu, en part de l'image.
uniform float bas = 0.25;
uniform float haut = 0.8;
uniform float sol = 0.1;
// Plus grand : des langues plus fines.
uniform float serre = 11.0;
uniform float force = 1.0;

float hasard(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float bruit(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hasard(i), hasard(i + vec2(1, 0)), f.x), mix(hasard(i + vec2(0, 1)), hasard(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float t = TIME + phase;
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float dome = sqrt(max(0.0, 1.0 - x * x));
	// Le pied du feu suit un arrondi au sol, pour ne pas finir en ligne droite.
	y -= sol * (1.0 - dome);
	// Les langues ondulent en montant.
	float ox = x + (bruit(vec2(x * 3.0, y * 3.0 - t * 1.3)) - 0.5) * 0.3 * y + sin(y * 11.0 - t * 4.0 + x * 5.0) * 0.025 * y;
	float n = bruit(vec2(ox * serre, y * 2.4 - t * 1.7)) * 0.62 + bruit(vec2(ox * serre * 2.3 + 9.0, y * 6.0 - t * 3.2)) * 0.38;
	float h = mix(bas, haut, dome * dome);
	// Feu : positif dans la flamme. Les creux du bruit descendent presque jusqu'au sol et séparent les langues.
	float feu = (n - 0.2) * 1.7 - y / max(h, 0.01);
	feu -= smoothstep(0.75, 1.0, abs(x)) * 1.2;
	float a = smoothstep(0.0, 0.07, feu) * smoothstep(0.0, 0.05, y);
	vec3 c = mix(bord.rgb, couleur.rgb, smoothstep(0.1, 0.24, feu));
	c = mix(c, coeur.rgb, smoothstep(0.55, 0.85, feu) * 0.85);
	// Plus transparent en haut : le feu éclaire la scène sans la cacher.
	float opaque = a * mix(0.85, 0.4, smoothstep(0.0, 0.8, y)) * force;
	COLOR = vec4(c * opaque, opaque * 0.7);
}
