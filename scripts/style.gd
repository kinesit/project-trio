class_name Style
## Couleurs et boîtes communes à tous les écrans.

const OR := Color("e6b566")
const CLAIR := Color("f5e8cf")
const PALE := Color("b5a48c")
const NUIT := Color("120d0a")
const TITRE := preload("res://polices/Cinzel.ttf")
const TEXTE := preload("res://polices/texte.tres")
const CADRE := preload("res://images/interface/cadre.png")
const CASE := preload("res://images/interface/case.png")


static func boite(fond: Color, bord := Color.TRANSPARENT, marge := 14, rond := 7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.set_corner_radius_all(rond)
	# Coins coupés en biais, comme sur les cases de Yacine.
	s.corner_detail = 1
	s.set_content_margin_all(marge)
	if bord.a > 0:
		s.set_border_width_all(1)
		s.border_color = bord
	return s


## Le grand cadre doré aux coins ouvragés, pour les panneaux.
static func cadre(marge := 20) -> StyleBoxTexture:
	var s := _image(CADRE, 42, marge)
	s.set_expand_margin_all(7)
	return s


## Le cadre d'une case d'inventaire.
static func case(teinte := Color.WHITE) -> StyleBoxTexture:
	var s := _image(CASE, 14, 5)
	s.modulate_color = teinte
	return s


static func _image(t: Texture2D, bord: int, marge: int) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = t
	s.set_texture_margin_all(bord)
	s.set_content_margin_all(marge)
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
	var fond := Color("e58f34") if principal else Color("1a1310", 0.92)
	b.add_theme_stylebox_override("normal", boite(fond, Color("ffd9a0") if principal else Color("b07a3c"), 12))
	b.add_theme_stylebox_override("hover", boite(fond.lightened(0.2) if principal else Color("4a3018"), OR, 12))
	b.add_theme_stylebox_override("pressed", boite(Color(OR, 0.35), OR, 12))
	b.add_theme_stylebox_override("focus", boite(Color.TRANSPARENT, CLAIR, 12))
	b.add_theme_stylebox_override("disabled", boite(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.1), 12))
	b.add_theme_color_override("font_disabled_color", Color(PALE, 0.5))
	b.add_theme_color_override("font_color", NUIT if principal else CLAIR)
	b.add_theme_color_override("font_hover_color", NUIT if principal else CLAIR)
	return b
