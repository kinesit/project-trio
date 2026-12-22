// Rendu cartoon : la lumière tombe en trois aplats. Les couleurs viennent des sommets du modèle.
shader_type spatial;
render_mode specular_disabled;

uniform sampler2D motif : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

void fragment() {
	ALBEDO = COLOR.rgb * texture(motif, UV).rgb;
}

void light() {
	float n = dot(NORMAL, LIGHT);
	float aplat = n > 0.33 ? 1.0 : (n > -0.33 ? 0.745 : 0.47);
	DIFFUSE_LIGHT += aplat * ATTENUATION * LIGHT_COLOR / PI;
}
