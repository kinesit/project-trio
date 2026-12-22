extends Node2D
## Maquette du combat : sert à valider le style avant de brancher les règles.

const EQUIPE := [["guerrier", "Guerrier", Vector2(168, 500), 330.0, "c8202f"], ["mage", "Mage", Vector2(330, 588), 370.0, "8a4be0"], ["chevalier_mage", "Chevalier mage", Vector2(570, 540), 390.0, "d9a441"]]
const MONSTRES := [["gelee_des_pres", "Gelée des prés", Vector2(850, 470), 0.21, 0.55], ["gelee_dombre", "Gelée d'ombre", Vector2(1100, 545), 0.3, 1.0]]


func _ready() -> void:
	var fond := Sprite2D.new()
	fond.texture = load("res://images/fonds/cite_blanche_soir.webp")
	fond.centered = false
	fond.scale = Vector2.ONE * 1330.0 / fond.texture.get_width()
	fond.position = Vector2(-25, -14)
	add_child(fond)
	for m in MONSTRES:
		_ombre(m[2], 420.0 * m[3])
		var s := Sprite2D.new()
		s.texture = load("res://images/monstres/%s.png" % m[0])
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.offset = Vector2(0, -370)
		s.scale = Vector2.ONE * m[3]
		s.position = m[2]
		add_child(s)
		var a := create_tween().set_loops()
		a.tween_property(s, "scale", Vector2(m[3] * 1.05, m[3] * 0.94), 0.7).set_trans(Tween.TRANS_SINE)
		a.tween_property(s, "scale", Vector2(m[3] * 0.97, m[3] * 1.04), 0.7).set_trans(Tween.TRANS_SINE)
		_plaque(m[1], m[2] + Vector2(-80, -800 * m[3] - 56), 160, m[4], Color("e0483e"))
	for i in [0, 2, 1]:
		var h: Array = EQUIPE[i]
		_ombre(h[2] + Vector2(0, -6), 130)
		var n := Heros2D.creer(h[0], h[3])
		n.position = h[2]
		add_child(n)
		if i == 1:
			n.porter("contour", Color("b98aff", 0.75))
	for i in 3:
		_carte(EQUIPE[i], i)
	_ordre()
	_menu()


func _ombre(p: Vector2, r: float) -> void:
	for k in 3:
		var o := Polygon2D.new()
		var l := PackedVector2Array()
		for i in 40:
			l.append(p + Vector2(cos(i * TAU / 40) * r * (1.0 - k * 0.2), sin(i * TAU / 40) * r * 0.17 * (1.0 - k * 0.2)))
		o.polygon = l
		o.color = Color(0.05, 0.02, 0.1, 0.24)
		add_child(o)


func _plaque(nom: String, p: Vector2, l: float, part: float, couleur: Color) -> void:
	var n := Style.label(nom, 18)
	n.position = p
	n.size.x = l
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(n)
	_barre(p + Vector2(0, 27), l, part, couleur)


func _barre(p: Vector2, l: float, part: float, couleur: Color, h := 7.0) -> void:
	for c in [[l, Color(0, 0, 0, 0.65)], [l * part, couleur]]:
		var r := ColorRect.new()
		r.position = p
		r.size = Vector2(c[0], h)
		r.color = c[1]
		add_child(r)


func _carte(h: Array, i: int) -> void:
	var p := Vector2(24 + i * 176, 632)
	var actif := i == 1
	var f := Panel.new()
	f.position = p
	f.size = Vector2(166, 70)
	f.add_theme_stylebox_override("panel", Style.boite(Color(Style.NUIT, 0.88), Style.OR if actif else Color(Style.OR, 0.25)))
	add_child(f)
	var n := Style.label(h[1], 18, Style.OR if actif else Style.CLAIR)
	n.position = p + Vector2(12, 6)
	add_child(n)
	_barre(p + Vector2(12, 33), 142, [0.82, 0.64, 1.0][i], Color("7ec46a"))
	var v := Style.label(["123 / 150 PV", "58 / 90 PV", "125 / 125 PV"][i], 15, Style.PALE)
	v.position = p + Vector2(12, 44)
	add_child(v)


func _ordre() -> void:
	var x := 24.0
	for e in [["Mage", "8a4be0"], ["Chevalier mage", "d9a441"], ["Gelée d'ombre", "5a2a50"], ["Guerrier", "c8202f"], ["Gelée des prés", "5a2a50"]]:
		var l := Style.label(e[0], 16)
		var s := Style.boite(Color(Color(e[1]).darkened(0.35), 0.92), Style.OR if x < 30 else Color.TRANSPARENT, 7)
		s.content_margin_left = 13
		s.content_margin_right = 13
		l.add_theme_stylebox_override("normal", s)
		l.position = Vector2(x, 18)
		add_child(l)
		x += l.get_minimum_size().x + 6


func _menu() -> void:
	var f := PanelContainer.new()
	f.position = Vector2(700, 566)
	f.size = Vector2(556, 136)
	f.add_theme_stylebox_override("panel", Style.boite(Color(Style.NUIT, 0.9), Color(Style.OR, 0.5), 12))
	add_child(f)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	f.add_child(g)
	for s in [["Trait d'arcane", 2], ["Boule de feu", 3], ["Givre", 4], ["Potion", 1], ["Plume", 2], ["Finir le tour", 0]]:
		var b := Style.bouton(s[0], s[1] == 0)
		b.custom_minimum_size = Vector2(173, 50)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT if s[1] else HORIZONTAL_ALIGNMENT_CENTER
		g.add_child(b)
		if s[1]:
			var c := Style.label("%d PA" % s[1], 16, Style.OR)
			c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			c.offset_right = -10
			c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.add_child(c)
