extends Node2D
## L'inventaire : le héros au centre, ses cases d'équipement autour, ses six cases runiques à gauche, le sac à droite.

const FOND := preload("res://images/fonds/village.webp")
const CORPS := Rect2(24, 84, 730, 616)
const SAC := Rect2(770, 84, 486, 616)
const TAILLE := 80.0
## Où est chaque case, à partir du coin du cadre de gauche.
const PLACES := {
	"rune_1": Vector2(22, 54), "rune_2": Vector2(22, 142), "rune_3": Vector2(22, 230), "rune_4": Vector2(22, 318), "rune_5": Vector2(22, 406), "rune_6": Vector2(22, 494),
	"coiffe": Vector2(146, 54), "amulette": Vector2(146, 162), "anneau_1": Vector2(146, 270), "anneau_2": Vector2(146, 378),
	"arme": Vector2(628, 54), "tenue": Vector2(628, 152), "cape": Vector2(628, 250), "ceinture": Vector2(628, 348), "bottes": Vector2(628, 446),
}
const FILTRES := [["Tout", ""], ["Dégâts", "degats"], ["Vie", "pv"], ["Vitesse", "vitesse"], ["Runes", "rune"]]
const RUNE := Color("c07aff")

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
		r.add_theme_stylebox_override("normal", Style.boite(Color(Style.NUIT, 0.75), Color(Style.OR, 0.5), 12))
		r.position = Vector2(b[2], 22)
		r.custom_minimum_size.x = 140 if b[1] == "aventure" else 192
		r.pressed.connect(func() -> void:
			Partie.sauver()
			Partie.onglet = 0
			Partie.aller(b[1]))
		add_child(r)
	_cadre(CORPS)
	_socle()
	_corps.position = CORPS.position
	_corps.size = CORPS.size
	_corps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corps)
	_stats = Style.label("", 17)
	_stats.position = CORPS.position + Vector2(130, 556)
	_stats.size = Vector2(596, 50)
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_stats)
	_cote_sac()
	_actualiser()


func _cadre(r: Rect2) -> void:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	p.add_theme_stylebox_override("panel", Style.boite(Color(Style.NUIT, 0.88), Color(Style.OR, 0.45), 14, 10))
	add_child(p)


## Lumière derrière le héros et cercle sous ses pieds.
func _socle() -> void:
	for s in [[Vector2(415, 290), Vector2(5.6, 7.4), 0.22], [Vector2(415, 540), Vector2(4.4, 0.75), 0.5]]:
		var l := Sprite2D.new()
		l.texture = Effets.halo_doux()
		l.modulate = Color(Style.OR, s[2])
		l.position = CORPS.position + s[0]
		l.scale = s[1]
		add_child(l)


func _cote_sac() -> void:
	_cadre(SAC)
	_compte = Style.label("", 22, Style.OR, true)
	_compte.position = SAC.position + Vector2(18, 12)
	add_child(_compte)
	var mieux := Style.bouton("Équiper au mieux", true)
	mieux.add_theme_font_size_override("font_size", 17)
	mieux.position = SAC.position + Vector2(308, 10)
	mieux.pressed.connect(func() -> void:
		Partie.equiper_au_mieux(Partie.equipe[_choisi])
		Sons.jouer("parade")
		_actualiser()
		_heros.eclair())
	add_child(mieux)
	_filtres.position = SAC.position + Vector2(18, 62)
	_filtres.add_theme_constant_override("separation", 6)
	add_child(_filtres)
	var d := ScrollContainer.new()
	d.position = SAC.position + Vector2(18, 112)
	d.size = Vector2(456, 372)
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(d)
	_grille.columns = 6
	_grille.add_theme_constant_override("h_separation", 5)
	_grille.add_theme_constant_override("v_separation", 5)
	d.add_child(_grille)
	_vide = Style.label("", 18, Style.PALE)
	_vide.position = SAC.position + Vector2(24, 130)
	_vide.size = Vector2(436, 100)
	_vide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_vide)
	_nom = Style.label("", 21)
	_nom.position = SAC.position + Vector2(20, 496)
	add_child(_nom)
	_detail = Style.label("", 17, Style.PALE)
	_detail.position = SAC.position + Vector2(20, 526)
	_detail.size = Vector2(446, 80)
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
		_heros = Heros2D.creer(id, Combat.HAUTEURS.get(id, 330.0) * 1.28)
		_heros.set_meta("classe", id)
		_heros.position = CORPS.position + Vector2(415, 536)
		add_child(_heros)
		# Sous les cases, pour qu'elles restent lisibles.
		move_child(_heros, _corps.get_index())
	_heros.habiller(Partie.fiche(id))
	var titre := Style.label("Runes", 19, RUNE, true)
	titre.position = Vector2(26, 18)
	_corps.add_child(titre)
	var niveau := Style.label("%s, niveau %d" % [Partie.classe(id).nom, Partie.niveau_de(id)], 21, Style.OR, true)
	niveau.position = Vector2(236, 16)
	niveau.size.x = 380
	niveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_corps.add_child(niveau)
	var porte := Partie.porte(id)
	for c: String in PLACES:
		_corps.add_child(_case_heros(c, porte.get(c), id))
	_remplir_sac(id)
	_remplir_stats(id)
	_montrer({})


func _case_heros(c: String, o: Variant, id: String) -> Button:
	var rune := c.begins_with("rune")
	var piece := "rune" if rune else c.get_slice("_", 0)
	var b := _bouton(o if o else {}, id, TAILLE, c == _case, RUNE if rune else Style.OR)
	b.position = PLACES[c]
	if not o:
		# Case vide : la forme de l'objet attendu, à peine visible.
		var f := _image(load("res://images/runes/force.png") if rune else Partie.icone_piece(piece, id), Color(0.5, 0.45, 0.6, 0.22), TAILLE)
		b.add_child(f)
	b.mouse_entered.connect(func() -> void:
		if o:
			_montrer(o, "Clique pour choisir la case, encore une fois pour l'enlever." if c != _case else "Clique encore pour l'enlever.")
		else:
			_nom.text = Partie.NOMS_PIECES[piece]
			_nom.add_theme_color_override("font_color", RUNE if rune else Style.CLAIR)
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
		b.custom_minimum_size = Vector2(85, 40)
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
		return _filtre == "" or (o.piece == "rune" if _filtre == "rune" else o.piece != "rune" and Partie.stat_objet(o) == _filtre))
	# Les runes d'abord, puis du plus fort au plus faible.
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if (a.piece == "rune") != (b.piece == "rune"):
			return a.piece == "rune"
		return Partie.bonus(a, niveau) > Partie.bonus(b, niveau))
	_compte.text = "Sac" if piece == "" else Partie.NOMS_PIECES[piece]
	_vide.text = "" if liste else ("Aucun objet runique pour l'instant. Bats le boss d'une zone : son dragon s'ouvre dans l'aventure, et lui seul en donne." if piece == "rune" or _filtre == "rune" else "Rien ici pour l'instant. Chaque victoire donne des objets.")
	for o in liste:
		var b := _bouton(o, id, 70, false, Partie.couleur_objet(o))
		if o.porteur:
			b.modulate = Color(1, 1, 1, 0.45)
		elif Partie.gain(o, id) > 0.001:
			# Mieux que ce que le héros porte.
			var plus := Style.label("+", 24, Color("a4f59a"))
			plus.position = Vector2(53, -5)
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
	var l := ["Dégâts +%d %%" % roundi(s.degats * 100), "PV +%d %%" % roundi(s.pv * 100), "Vitesse +%d %%" % roundi(s.vitesse * 100)]
	if s.vol:
		l.append("Vol de vie %d %%" % roundi(s.vol * 100))
	if s.critique:
		l.append("Critique %d %%" % roundi(s.critique * 100))
	if s.pa:
		l.append("+%d PA" % s.pa)
	_stats.text = "     ".join(l)


func _bouton(o: Dictionary, id: String, taille: float, choisi: bool, bord: Color) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2.ONE * taille
	b.size = b.custom_minimum_size
	var c := Partie.couleur_objet(o) if o else bord
	var fond := Color(c.darkened(0.72), 0.95) if o else Color(1, 1, 1, 0.04)
	for etat in ["normal", "hover", "pressed"]:
		var s := Style.boite(fond.lightened(0.15) if etat == "hover" else fond, Style.CLAIR if choisi else Color(c, 1.0 if o else 0.4), 4, 8)
		s.set_border_width_all(3 if choisi else 2)
		b.add_theme_stylebox_override(etat, s)
	if o:
		b.add_child(_image(Partie.icone(o, id), Partie.teinte(o), taille))
		if o.piece == "rune":
			var rang := Style.label(Partie.ROMAINS[int(o.niveau)], 15)
			rang.position = Vector2(6, taille - 23)
			b.add_child(rang)
	return b


func _image(t: Texture2D, teinte: Color, taille: float) -> TextureRect:
	var i := TextureRect.new()
	i.texture = t
	i.modulate = teinte
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.position = Vector2.ONE * taille * 0.1
	i.size = Vector2.ONE * taille * 0.8
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i


## Écrit en bas du sac ce que fait un objet.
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
