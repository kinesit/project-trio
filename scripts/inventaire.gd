extends Node2D
## L'inventaire : le héros au centre, ses cases d'équipement autour, ses six cases runiques à gauche, le sac à droite.

const FOND := preload("res://images/fonds/village.webp")
## Le dessin de Yacine, réduit à cette échelle.
const DESSIN := preload("res://images/interface/inventaire.webp")
const CORPS := Rect2(12, 84, 748, 476)
const TEXTES := Rect2(12, 566, 748, 142)
const SAC := Rect2(952, 84, 316, 624)
## Où est chaque case, en pixels du dessin d'origine (1572 x 1001).
const PLACES := {
	"rune_1": Rect2(82, 81, 149, 129), "rune_2": Rect2(82, 220, 149, 128), "rune_3": Rect2(82, 359, 149, 126), "rune_4": Rect2(82, 493, 149, 127), "rune_5": Rect2(82, 628, 149, 125), "rune_6": Rect2(82, 761, 149, 126),
	"cape": Rect2(334, 85, 217, 204), "coiffe": Rect2(694, 129, 182, 171), "arme": Rect2(1014, 85, 212, 204),
	"anneau_1": Rect2(370, 337, 157, 154), "amulette": Rect2(670, 323, 232, 175), "anneau_2": Rect2(1048, 337, 157, 154),
	"ceinture": Rect2(680, 524, 211, 168), "bottes": Rect2(675, 710, 220, 189),
	"chapeau": Rect2(1308, 85, 194, 176), "etendard": Rect2(1311, 282, 191, 180), "tenue": Rect2(1311, 482, 192, 174), "lanterne": Rect2(1311, 678, 193, 187),
}
const FILTRES := [["Tout", ""], ["Équipement", "objet"], ["Runes", "rune"]]

var _choisi := 0
## Case choisie : le sac ne montre que ce qui va dedans. "" = tout.
var _case := ""
var _filtre := ""
var _heros: Heros2D
var _corps := Control.new()
var _onglets := HBoxContainer.new()
var _grille := GridContainer.new()
var _filtres := HBoxContainer.new()
var _nom: Label
var _detail: Label
var _stats: Label
var _compte: Label
var _vide: Label
var _echelle := CORPS.size.x / DESSIN.get_width()
var _pods := Panel.new()
var _pods_texte: Label


func _ready() -> void:
	_choisi = clampi(Partie.heros_choisi, 0, Partie.equipe.size() - 1)
	var fond := Sprite2D.new()
	fond.texture = FOND
	fond.centered = false
	fond.scale = Vector2.ONE * 1280.0 / FOND.get_width()
	add_child(fond)
	var voile := ColorRect.new()
	voile.color = Color(Style.NUIT, 0.6)
	voile.size = Vector2(1280, 720)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	var titre := Style.label("Inventaire", 36, Style.OR, true)
	titre.position = Vector2(28, 18)
	add_child(titre)
	_onglets.position = Vector2(290, 24)
	_onglets.add_theme_constant_override("separation", 8)
	add_child(_onglets)
	for b in [["Aventure", "aventure", 912], ["Retour au village", "accueil", 1064]]:
		var r := Style.bouton(b[0])
		r.position = Vector2(b[2], 22)
		r.custom_minimum_size.x = 140 if b[1] == "aventure" else 192
		r.pressed.connect(func() -> void:
			Partie.sauver()
			Partie.onglet = 0
			Partie.aller(b[1]))
		add_child(r)
	_socle()
	var dessin := Sprite2D.new()
	dessin.texture = DESSIN
	dessin.centered = false
	dessin.position = CORPS.position
	dessin.scale = Vector2.ONE * _echelle
	dessin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(dessin)
	_pods.position = CORPS.position + Vector2(1009, 896) * _echelle
	_pods.add_theme_stylebox_override("panel", Style.boite(Color("f08a34"), Color("ffb45e"), 0, 8))
	add_child(_pods)
	var pods := Style.label("Pods", 18, Color("ecd9ae"))
	pods.position = CORPS.position + Vector2(1094, 832) * _echelle
	add_child(pods)
	_pods_texte = Style.label("", 13, Color("ecd9ae"))
	_pods_texte.position = CORPS.position + Vector2(1150, 890) * _echelle
	_pods_texte.size = Vector2(66, 18)
	_pods_texte.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_pods_texte)
	_cadre(TEXTES)
	_corps.position = CORPS.position
	_corps.size = CORPS.size
	_corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corps)
	_stats = Style.label("", 17)
	_stats.position = TEXTES.position + Vector2(478, 18)
	_stats.add_theme_constant_override("line_spacing", -2)
	add_child(_stats)
	_cote_sac()
	_actualiser()


func _cadre(r: Rect2) -> void:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel", Style.cadre())
	add_child(p)


## Lumière derrière le héros et cercle sous ses pieds.
func _socle() -> void:
	for s in [[Vector2(856, 380), Vector2(2.6, 5.0), 0.3], [Vector2(856, 586), Vector2(2.3, 0.5), 0.6]]:
		var l := Sprite2D.new()
		l.texture = Effets.halo_doux()
		l.modulate = Color(Style.OR, s[2])
		l.position = s[0]
		l.scale = s[1]
		add_child(l)


func _cote_sac() -> void:
	_cadre(SAC)
	_compte = Style.label("", 22, Style.OR, true)
	_compte.position = SAC.position + Vector2(24, 14)
	add_child(_compte)
	var mieux := Style.bouton("Équiper au mieux", true)
	mieux.add_theme_font_size_override("font_size", 18)
	mieux.custom_minimum_size = Vector2(176, 48)
	mieux.position = Vector2(768, 640)
	mieux.pressed.connect(func() -> void:
		Partie.equiper_au_mieux(Partie.equipe[_choisi])
		Sons.jouer("parade")
		_actualiser()
		_heros.eclair())
	add_child(mieux)
	_filtres.position = SAC.position + Vector2(20, 54)
	_filtres.add_theme_constant_override("separation", 6)
	add_child(_filtres)
	var d := ScrollContainer.new()
	d.position = SAC.position + Vector2(20, 104)
	d.size = Vector2(284, 500)
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(d)
	_grille.columns = 4
	_grille.add_theme_constant_override("h_separation", 5)
	_grille.add_theme_constant_override("v_separation", 5)
	d.add_child(_grille)
	_vide = Style.label("", 18, Style.PALE)
	_vide.position = SAC.position + Vector2(26, 118)
	_vide.size = Vector2(266, 200)
	_vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_vide)
	_nom = Style.label("", 21)
	_nom.position = TEXTES.position + Vector2(30, 18)
	add_child(_nom)
	_detail = Style.label("", 17, Style.PALE)
	_detail.position = TEXTES.position + Vector2(30, 48)
	_detail.size = Vector2(430, 80)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_detail)


func _actualiser() -> void:
	Partie.heros_choisi = _choisi
	var id := Partie.equipe[_choisi]
	for n in _onglets.get_children() + _filtres.get_children() + _corps.get_children() + _grille.get_children():
		n.queue_free()
	for i in Partie.equipe.size():
		var b := Style.bouton(Partie.classe(Partie.equipe[i]).nom, i == _choisi)
		if i != _choisi:
			b.add_theme_stylebox_override("normal", Style.boite(Color(Style.NUIT, 0.75), Color(Style.OR, 0.5), 12))
		b.pressed.connect(func() -> void:
			_choisi = i
			Sons.jouer("clic")
			_actualiser())
		_onglets.add_child(b)
	if _heros == null or _heros.get_meta("classe") != id:
		if _heros:
			_heros.queue_free()
		_heros = Heros2D.creer(id, Combat.HAUTEURS.get(id, 330.0) * 1.12)
		_heros.set_meta("classe", id)
		_heros.position = Vector2(856, 590)
		add_child(_heros)
		# Derrière les cadres : sa cape peut dépasser.
		move_child(_heros, 4)
	_heros.habiller(Partie.fiche(id))
	var niveau := Style.label("Niveau %d" % Partie.niveau_de(id), 20, Color("ecd9ae"))
	niveau.position = Vector2(266, 872) * _echelle
	niveau.size.x = 302 * _echelle
	niveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_corps.add_child(niveau)
	_pods.size = Vector2(maxf(8.0, 288.0 * Partie.sac.size() / Partie.SAC_MAX) * _echelle, 34 * _echelle)
	_pods_texte.text = "%d / %d" % [Partie.sac.size(), Partie.SAC_MAX]
	var porte := Partie.porte(id)
	for c: String in PLACES:
		_corps.add_child(_case_heros(c, porte.get(c), id))
	_remplir_sac(id)
	_remplir_stats(id)
	_montrer({})


func _case_heros(c: String, o: Variant, id: String) -> Button:
	var rune := c.begins_with("rune")
	var piece := "rune" if rune else c.get_slice("_", 0)
	var r: Rect2 = PLACES[c].grow(3)
	var b := _bouton(o if o else {}, id, r.size * _echelle, c == _case)
	b.position = r.position * _echelle
	if not o:
		# Case vide : l'objet attendu, à peine visible.
		var f := Icone.piece(piece, id, 10)
		f.modulate = Color(0.55, 0.45, 0.35, 0.16)
		_caler(f, b.size)
		b.add_child(f)
	b.mouse_entered.connect(func() -> void:
		if o:
			_montrer(o, "Clique pour choisir la case, encore une fois pour l'enlever." if c != _case else "Clique encore pour l'enlever.")
		else:
			_nom.text = Partie.NOMS_PIECES[piece]
			_nom.add_theme_color_override("font_color", Style.OR)
			_detail.text = "Case vide. Les objets runiques ne se gagnent que sur les dragons." if rune else "Case vide. Clique pour voir ce qui va dedans.")
	b.pressed.connect(func() -> void:
		Sons.jouer("clic")
		if o and c == _case:
			Partie.equiper(o, id)
		_case = c
		_filtre = ""
		_actualiser())
	return b


func _remplir_sac(id: String) -> void:
	for f in FILTRES:
		var b := Style.bouton(f[0], _case == "" and _filtre == f[1])
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(func() -> void:
			_case = ""
			_filtre = f[1]
			Sons.jouer("clic")
			_actualiser())
		_filtres.add_child(b)
	var piece := "" if _case == "" else ("rune" if _case.begins_with("rune") else _case.get_slice("_", 0))
	var niveau := Partie.niveau_de(id)
	var liste := Partie.sac.filter(func(o: Dictionary) -> bool:
		if o.porteur == id:
			return false
		if piece:
			return o.piece == piece
		return _filtre == "" or (o.piece == "rune") == (_filtre == "rune"))
	# Les runes d'abord, puis du plus fort au plus faible.
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a.piece == "rune") != (b.piece == "rune"):
			return a.piece == "rune"
		return Partie.bonus(a, niveau) > Partie.bonus(b, niveau))
	_compte.text = "Sac" if piece == "" else Partie.NOMS_PIECES[piece]
	_vide.text = "" if liste else ("Aucun objet runique pour l'instant. Bats le boss d'une zone pour réveiller son dragon." if piece == "rune" or _filtre == "rune" else "Rien ici pour l'instant. Chaque victoire donne des objets.")
	for o in liste:
		var b := _bouton(o, id, Vector2(66, 66), false)
		if o.porteur:
			b.modulate = Color(1, 1, 1, 0.45)
		elif Partie.gain(o, id) > 0.001:
			# Mieux que ce que le héros porte.
			var plus := Style.label("+", 24, Color("a4f59a"))
			plus.position = Vector2(50, -6)
			b.add_child(plus)
		b.mouse_entered.connect(_montrer.bind(o, "Porté par : %s. Clique pour le lui prendre." % Partie.classe(o.porteur).nom if o.porteur else "Clique pour l'équiper."))
		b.pressed.connect(func() -> void:
			Partie.equiper(o, id)
			Sons.jouer("parade")
			_actualiser()
			_heros.eclair())
		_grille.add_child(b)


func _remplir_stats(id: String) -> void:
	var s := Partie.stats(id)
	_stats.text = "Dégâts +%d %%\nPoints de vie +%d %%\nVitesse +%d %%" % [roundi(s.degats * 100), roundi(s.pv * 100), roundi(s.vitesse * 100)]
	var l := []
	if s.vol:
		l.append("Vol de vie %d %%" % roundi(s.vol * 100))
	if s.critique:
		l.append("Critique %d %%" % roundi(s.critique * 100))
	if s.pa:
		l.append("+%d PA" % s.pa)
	_stats.text += "\n" + ", ".join(l)


func _bouton(o: Dictionary, id: String, taille: Vector2, choisi: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = taille
	b.size = taille
	for etat in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(etat, Style.case(Color(1.5, 1.4, 1.2) if choisi or etat == "hover" else Color.WHITE))
	if o:
		var i := Icone.creer(o, id, 10)
		_caler(i, taille, 3.0 if o.piece == "rune" else 6.0)
		b.add_child(i)
		# Un fin liseré dit la rareté.
		var l := Panel.new()
		l.position = Vector2(3, 3)
		l.size = taille - Vector2(6, 6)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_stylebox_override("panel", Style.boite(Color.TRANSPARENT, Color(Partie.couleur_objet(o), 0.8 if o.rarete or o.piece == "rune" else 0.25), 0, 5))
		b.add_child(l)
		if o.piece == "rune":
			var rang := Style.label(Partie.ROMAINS[int(o.niveau)], 14, Style.CLAIR)
			rang.add_theme_constant_override("outline_size", 6)
			rang.add_theme_color_override("font_outline_color", Style.NUIT)
			rang.position = Vector2(8, taille.y - 23)
			b.add_child(rang)
	return b


func _caler(i: Icone, taille: Vector2, marge := 6.0) -> void:
	i.custom_minimum_size = Vector2.ZERO
	i.position = Vector2.ONE * marge
	i.size = taille - Vector2.ONE * marge * 2


## Écrit sous l'inventaire ce que fait un objet.
func _montrer(o: Dictionary, aide := "") -> void:
	if not o:
		_nom.text = ""
		_detail.text = "Passe la souris sur un objet pour lire ce qu'il fait."
		return
	var id := Partie.equipe[_choisi]
	_nom.text = Partie.nom_objet(o, id)
	_nom.add_theme_color_override("font_color", Partie.couleur_objet(o))
	var t := Partie.texte_bonus(o, Partie.niveau_de(id))
	if o.piece != "rune":
		t += ". %s, niveau %d" % [Partie.RARETES[o.rarete].capitalize(), o.niveau]
	if o.porteur != id:
		var g := Partie.gain(o, id)
		if Partie.stat_objet(o) != "pa" and absf(g - Partie.bonus(o, Partie.niveau_de(id))) > 0.001:
			t += ". %+d %% par rapport à l'actuel" % roundi(g * 100)
	_detail.text = t + ".\n" + aide
