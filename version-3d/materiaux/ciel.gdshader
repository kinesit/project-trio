// Ciel en dégradé : horizon, milieu, haut.
shader_type sky;

uniform vec3 horizon : source_color = vec3(1.0, 0.8, 0.55);
uniform vec3 milieu : source_color = vec3(0.96, 0.47, 0.45);
uniform vec3 haut : source_color = vec3(0.33, 0.22, 0.55);
uniform vec3 soleil : source_color = vec3(1.0, 0.94, 0.75);
uniform vec3 direction_soleil = vec3(-0.15, 0.17, -1.0);

void sky() {
	float h = EYEDIR.y;
	COLOR = mix(mix(horizon, milieu, smoothstep(0.0, 0.16, h)), haut, smoothstep(0.12, 0.5, h));
	COLOR = mix(COLOR, soleil, step(0.9965, dot(EYEDIR, normalize(direction_soleil))));
}
