// Couleur vive qui ne reçoit pas d'ombre : yeux, fenêtres éclairées, lanternes.
shader_type spatial;
render_mode unshaded, shadows_disabled;

void fragment() {
	ALBEDO = COLOR.rgb;
}
