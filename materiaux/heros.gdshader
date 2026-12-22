// Anime l'illustration d'un héros et change la couleur des pièces équipées.
// Le masque dit où est chaque pièce : rouge = arme, vert = cape, bleu = tenue.
shader_type canvas_item;

uniform sampler2D masque : filter_linear;
// rgb : couleur de la pièce. a : 0 = dessin d'origine, 1 = pièce équipée.
uniform vec4 arme : source_color = vec4(0.0);
uniform vec4 cape : source_color = vec4(0.0);
uniform vec4 tenue : source_color = vec4(0.0);
// Contour lumineux du héros. a : intensité.
uniform vec4 contour : source_color = vec4(0.0);
uniform float eclat = 0.0; // éclair blanc quand il est touché
uniform float gris = 0.0; // à terre
uniform float phase = 0.0;
varying vec4 teinte;

void vertex() {
	teinte = COLOR;
}

// Garde les ombres et les plis du dessin, remplace la teinte.
vec3 teindre(vec3 c, vec3 but, float clarte) {
	float v = dot(c, vec3(0.3, 0.55, 0.15));
	v = clamp(v * clarte, 0.0, 1.0);
	vec3 sombre = but * v * 1.9;
	return mix(sombre, vec3(1.0), smoothstep(0.55, 1.0, v) * 0.75);
}

// Pour un tissu déjà coloré : la partie vive prend la nouvelle teinte, les reflets restent.
vec3 reteindre(vec3 c, vec3 but) {
	float vif = max(c.r, max(c.g, c.b));
	float blanc = min(c.r, min(c.g, c.b));
	return but * pow(vif, 0.8) * 1.25 + vec3(blanc * 0.45);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME + phase;
	// La cape et l'écharpe flottent à gauche, le haut du corps respire.
	float vent = smoothstep(0.42, 0.0, uv.x) * (1.0 - smoothstep(0.42, 0.62, uv.y));
	uv.y += sin(t * 2.1 + uv.x * 11.0) * 0.016 * vent;
	uv.x += cos(t * 1.7 + uv.y * 8.0) * 0.008 * vent;
	uv.y += sin(t * 1.8) * 0.0035 * (1.0 - uv.y);
	vec4 c = texture(TEXTURE, uv);
	vec3 m = smoothstep(0.05, 0.6, texture(masque, uv).rgb);
	c.rgb = mix(c.rgb, teindre(c.rgb, tenue.rgb, 1.0), m.b * tenue.a);
	c.rgb = mix(c.rgb, reteindre(c.rgb, cape.rgb), m.g * cape.a);
	vec3 lame = teindre(c.rgb, arme.rgb, 1.15) + arme.rgb * (0.3 + 0.14 * sin(t * 4.0 + uv.y * 26.0));
	c.rgb = mix(c.rgb, lame, m.r * arme.a);
	c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.33))) * 0.6, gris);
	c.rgb = mix(c.rgb, vec3(1.0), eclat);
	if (contour.a > 0.0) {
		float autour = 0.0;
		for (int i = 0; i < 12; i++) {
			float a = float(i) * TAU / 12.0;
			vec2 d = vec2(cos(a), sin(a)) * TEXTURE_PIXEL_SIZE;
			autour += texture(TEXTURE, uv + d * 5.0).a + texture(TEXTURE, uv + d * 13.0).a;
		}
		autour /= 24.0;
		float lueur = autour * (1.0 - c.a) * contour.a * (0.85 + 0.15 * sin(t * 3.0));
		c.rgb = mix(c.rgb, contour.rgb, step(c.a, 0.02) + (1.0 - step(c.a, 0.02)) * (1.0 - c.a));
		c.a = max(c.a, lueur);
	}
	COLOR = c * teinte;
}
