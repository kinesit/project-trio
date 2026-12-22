// L'aura du niveau 100 : des flammes de lumière qui montent derrière le héros.
shader_type canvas_item;
render_mode blend_premul_alpha;

uniform vec4 couleur : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float phase = 0.0;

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
	// x : de -1 à 1. y : 0 aux pieds, 1 en haut.
	float x = UV.x * 2.0 - 1.0;
	float y = 1.0 - UV.y;
	float n = bruit(vec2(x * 4.0, y * 5.0 - t * 2.2)) * 0.6 + bruit(vec2(x * 9.0 + 7.0, y * 11.0 - t * 3.8)) * 0.4;
	// Une flamme large en bas, qui se resserre vers le haut et dont le bord danse.
	float large = mix(0.72, 0.3, smoothstep(0.15, 1.0, y)) * smoothstep(-0.05, 0.12, y);
	float bord = abs(x) / max(large, 0.01) + (n - 0.5) * 1.1 * (0.35 + y);
	float flamme = smoothstep(1.15, 0.35, bord) * smoothstep(1.0, 0.55, y + (n - 0.5) * 0.45);
	// Un liseré plus vif au bord des flammes.
	float vif = smoothstep(0.25, 0.0, abs(bord - 0.9)) * smoothstep(0.95, 0.5, y) * smoothstep(0.0, 0.1, y);
	float pouls = 0.88 + 0.12 * sin(t * 2.4);
	// Des langues de feu bien séparées plutôt qu'un brouillard.
	float langues = smoothstep(0.4, 0.75, n);
	float a = clamp(flamme * (0.16 + 0.42 * langues) + vif * 0.55, 0.0, 0.9) * pouls;
	vec3 c = mix(couleur.rgb, vec3(1.0), vif * 0.3);
	// À moitié lumière, à moitié peinture : reste coloré même sur un fond clair.
	COLOR = vec4(c * a, a * 0.7);
}
