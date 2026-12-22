// Fait vivre l'image du village : le portail tourne, l'eau brille, les fenêtres et la forge vacillent.
shader_type canvas_item;

// En pixels de l'image (1672 x 941).
uniform vec2 centre = vec2(998.0, 458.0);
uniform vec2 rayon = vec2(92.0, 98.0);
const vec2 TAILLE = vec2(1672.0, 941.0);

vec3 tourbillon(sampler2D image, vec2 d, float k) {
	// Le milieu tourne plus vite que le bord ; le bord ne bouge pas, pour rester collé à la pierre.
	float a = k * 2.2 * smoothstep(1.0, 0.1, length(d));
	vec2 r = vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
	return textureLod(image, (centre + r * rayon) / TAILLE, 0.0).rgb;
}

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	vec2 p = UV * TAILLE;
	vec2 d = (p - centre) / rayon;
	if (length(d) < 1.0) {
		// Deux tours décalés, fondus l'un dans l'autre, pour tourner sans fin.
		float k = fract(TIME * 0.16);
		c = mix(tourbillon(TEXTURE, d, k - 0.5), tourbillon(TEXTURE, d, fract(k + 0.5) - 0.5), abs(k * 2.0 - 1.0));
		c *= 1.06 + 0.08 * sin(TIME * 2.0 - length(d) * 6.0);
	}
	float chaud = smoothstep(0.75, 0.95, c.r) * smoothstep(0.62, 0.3, c.b) * step(p.y, 700.0) * step(170.0, p.y);
	c *= 1.0 + chaud * 0.09 * (sin(TIME * 7.0 + p.x * 0.01) * sin(TIME * 4.3 + p.x * 0.02) - 0.2);
	COLOR = vec4(c, 1.0);
}
