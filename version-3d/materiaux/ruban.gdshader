// Cheveux et écharpes qui flottent. Le maillage est un simple rectangle : tout se passe ici.
shader_type spatial;
render_mode specular_disabled, cull_disabled;

uniform vec3 couleur : source_color = vec3(0.8, 0.2, 0.2);
uniform vec3 bord : source_color = vec3(0.4, 0.1, 0.1);
uniform vec3 attache;
uniform float longueur = 1.0;
uniform float largeur = 0.2;
uniform float cote = 0.0;
uniform float montee = 0.0;
uniform float chute = 0.4;
uniform float decalage = 0.0;

void vertex() {
	float k = UV.x;
	float j = 1.0 - 2.0 * UV.y;
	float w = largeur * (0.55 + 0.6 * sin(min(1.0, k * 1.5) * 1.57));
	if (k > 0.9) {
		w *= 1.0 - (k - 0.9) * 5.0;
	}
	float f = sin(TIME * 3.1 + decalage - k * 5.0) * 0.13 * k * longueur;
	VERTEX = attache + vec3(
		cote * k * longueur + f * 0.5,
		montee * sin(k * 2.4) * longueur - chute * k * k * longueur + f + j * w * 0.5,
		-k * longueur);
}

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float trait = step(min(UV.y, 1.0 - UV.y), 0.08) + step(0.98, UV.x);
	ALBEDO = mix(couleur, bord, clamp(trait, 0.0, 1.0));
}

void light() {
	float n = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += (n > 0.2 ? 1.0 : 0.745) * ATTENUATION * LIGHT_COLOR / PI;
}
