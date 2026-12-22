// Donne aux tissus rouges d'une icône la couleur de l'objet, sans toucher à l'or.
shader_type canvas_item;

uniform vec4 couleur : source_color = vec4(1.0);
// Part de la teinte donnée à toute l'icône.
uniform float partout = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	// Rouge : le vert et le bleu sont bas tous les deux. Dans l'or, le vert suit le rouge.
	float rouge = smoothstep(0.62, 0.42, c.g / max(c.r, 0.001)) * smoothstep(0.75, 0.5, c.b / max(c.r, 0.001)) * smoothstep(0.08, 0.2, c.r);
	float clarte = max(c.r, max(c.g, c.b));
	vec3 teint = couleur.rgb * clarte * 1.15 + vec3(min(c.g, c.b)) * 0.4;
	vec3 lavis = mix(c.rgb, couleur.rgb * (clarte * 1.1 + 0.05), partout);
	c.rgb = mix(lavis, teint, rouge);
	COLOR = c;
}
