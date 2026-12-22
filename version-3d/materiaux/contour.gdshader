// Trait noir autour des modèles : une copie légèrement gonflée, vue par l'intérieur.
// L'épaisseur est dans l'alpha des couleurs, la direction (normale lissée) dans UV2.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform vec3 couleur : source_color = vec3(0.09, 0.04, 0.13);
uniform float epaisseur = 0.05;

void vertex() {
	vec3 n = vec3(UV2, 1.0 - abs(UV2.x) - abs(UV2.y));
	if (n.z < 0.0) {
		n.xy = (1.0 - abs(n.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
	}
	// Sans trait, les sommets se rejoignent en un point : rien n'est dessiné.
	VERTEX = COLOR.a < 0.01 ? vec3(0.0) : VERTEX + normalize(n) * COLOR.a * epaisseur;
}

void fragment() {
	ALBEDO = couleur;
}
