// Formes lumineuses des sorts, dessinées par calcul sur un simple rectangle.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 couleur : source_color = vec4(1.0);
uniform int forme = 0; // 0 plein, 1 anneau, 2 cercle magique, 3 entaille, 4 colonne

float trait(float d, float e) {
	return 1.0 - smoothstep(e * 0.6, e, abs(d));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = 1.0;
	float blanc = 0.0;
	if (forme == 1) {
		a = trait(r - 0.88, 0.09);
	} else if (forme == 2) {
		float ang = atan(p.y, p.x) + TIME * 1.5;
		a = max(trait(r - 0.94, 0.04), trait(r - 0.76, 0.03));
		a = max(a, trait(r - 0.85, 0.05) * step(0.5, fract(ang * 12.0 / TAU)));
		for (int i = 0; i < 2; i++) {
			float b = mod(ang + float(i) * TAU / 6.0, TAU / 3.0) - TAU / 6.0;
			a = max(a, trait(r * cos(b) - 0.38, 0.03) * step(r, 0.76));
		}
		a = max(a, 0.22 * (1.0 - smoothstep(0.0, 1.0, r)));
	} else if (forme == 3) {
		float d = length(p - vec2(-0.45, 0.0)) ;
		float bord = 1.0 - smoothstep(0.9, 1.0, r);
		a = bord * smoothstep(0.93, 1.02, d);
		blanc = smoothstep(1.05, 1.3, d);
	} else if (forme == 4) {
		a = pow(UV.y, 1.5);
	}
	ALBEDO = mix(couleur.rgb, vec3(1.0), blanc * 0.8);
	ALPHA = a * couleur.a;
}
