class_name Style
## Couleurs et boîtes communes à tous les écrans.

const OR := Color("e8c27a")
const CLAIR := Color("f4ecdf")
const PALE := Color("a99fb4")
const NUIT := Color("120c1a")
const TITRE := preload("res://polices/Cinzel.ttf")
const TEXTE := preload("res://polices/AlegreyaSans-Bold.ttf")


static func boite(fond: Color, bord := Color.TRANSPARENT, marge := 14, rond := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.set_corner_radius_all(rond)
	s.set_content_margin_all(marge)
	if bord.a > 0:
		s.set_border_width_all(1)
		s.border_color = bord
	return s


static func label(texte: String, taille: int, couleur := CLAIR, titre := false) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", titre_gras() if titre else TEXTE)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


static func titre_gras() -> FontVariation:
	var f := FontVariation.new()
	f.base_font = TITRE
	f.variation_opentype = {"wght": 700}
	return f


static func bouton(texte: String, principal := false) -> Button:
	var b := Button.new()
	b.text = texte
	b.add_theme_font_override("font", TEXTE)
	b.add_theme_font_size_override("font_size", 20)
	var fond := OR if principal else Color(1, 1, 1, 0.07)
	b.add_theme_stylebox_override("normal", boite(fond, Color(OR, 0.5), 12))
	b.add_theme_stylebox_override("hover", boite(fond.lightened(0.2) if principal else Color(OR, 0.22), OR, 12))
	b.add_theme_stylebox_override("pressed", boite(Color(OR, 0.35), OR, 12))
	b.add_theme_stylebox_override("focus", boite(Color.TRANSPARENT, CLAIR, 12))
	b.add_theme_stylebox_override("disabled", boite(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.1), 12))
	b.add_theme_color_override("font_disabled_color", Color(PALE, 0.5))
	b.add_theme_color_override("font_color", NUIT if principal else CLAIR)
	b.add_theme_color_override("font_hover_color", NUIT if principal else CLAIR)
	return b
