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
// De quel côté de la ligne « coupe » on se trouve : 0 = corps, 1 = bras. Entre les deux, le filet est étiré.
varying float cote;

// --- Le pantin : l'image est posée sur un filet, que l'on plie autour des épaules et de la taille. ---
// Tous les points sont en pixels de l'illustration (1000 de haut).
uniform vec2 taille = vec2(800.0, 1000.0);
// Pour chaque bras : épaule (xy) et main (zw), puis les deux bouts de l'arme.
uniform vec4 bras_a;
uniform vec4 arme_a;
uniform vec4 bras_b;
uniform vec4 arme_b;
uniform float angle_a = 0.0;
uniform float angle_b = 0.0;
// Bras A levé près du visage : tout ce qui est à droite de la ligne x = coupe.x + coupe.y * y le suit,
// rien de ce qui est à gauche. 0 = pas de ligne.
uniform vec2 coupe = vec2(0.0);
// Le buste se penche (positif = vers l'avant), les genoux fléchissent.
uniform float buste = 0.0;
uniform float flexion = 0.0;

float pres(vec2 p, vec4 s, float rayon) {
	vec2 d = s.zw - s.xy;
	float l = max(dot(d, d), 1.0);
	float k = clamp(dot(p - s.xy, d) / l, 0.0, 1.0);
	return 1.0 - smoothstep(rayon, rayon + 75.0, distance(p, s.xy + d * k));
}

vec2 tourner(vec2 p, vec2 c, float a) {
	vec2 v = p - c;
	return c + vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a));
}

vec2 plier(vec2 p, vec4 bras, vec4 a, float angle, vec2 ligne) {
	// Rien ne bouge à l'épaule, tout bouge à partir du coude.
	float long_bras = max(distance(bras.xy, bras.zw), 1.0);
	float w = max(pres(p, bras, 42.0) * smoothstep(0.0, 0.55, distance(p, bras.xy) / long_bras), pres(p, a, 48.0));
	if (ligne.x > 0.0) {
		w = max(w, smoothstep(300.0, 245.0, p.y)) * step(ligne.x + ligne.y * p.y, p.x);
	}
	return tourner(p, bras.xy, angle * w);
}

void vertex() {
	teinte = COLOR;
	vec2 p = UV * taille;
	cote = step(coupe.x + coupe.y * p.y, p.x);
	p = plier(p, bras_a, arme_a, angle_a, coupe);
	p = plier(p, bras_b, arme_b, angle_b, vec2(0.0));
	// Au-dessus de la taille, le corps tourne autour du bassin ; plus on monte, plus il suit.
	vec2 bassin = vec2(taille.x * 0.5, 560.0);
	p = tourner(p, bassin, buste * smoothstep(620.0, 260.0, p.y));
	p.y += flexion * smoothstep(960.0, 620.0, p.y);
	p.x += flexion * 0.35 * sin(clamp((p.y - 560.0) / 420.0, 0.0, 1.0) * PI);
	VERTEX = p - vec2(taille.x * 0.5, taille.y);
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
	// Rien à voir entre le visage et le bras tendu : on efface la partie étirée.
	if (coupe.x > 0.0 && abs(angle_a) > 0.15 && UV.y * taille.y < 236.0 && cote > 0.02 && cote < 0.98) {
		c.a = 0.0;
	}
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
