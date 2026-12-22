// Flamme qui vacille. UV.x : décalage de chaque flamme, UV.y : hauteur au-dessus de sa base.
shader_type spatial;
render_mode unshaded, shadows_disabled;

void vertex() {
	VERTEX.y += UV.y * 0.22 * sin(TIME * 9.0 + UV.x);
	VERTEX.x += UV.y * 0.08 * sin(TIME * 6.0 + UV.x);
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
