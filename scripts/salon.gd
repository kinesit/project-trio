extends Node2D
## Jouer à plusieurs : créer une partie, donner son code, choisir son héros, lancer le combat.

const PLACES: Array[Vector2] = [Vector2(240, 560), Vector2(640, 560), Vector2(1040, 560)]
const CLASSES: Array[String] = ["guerrier", "mage", "chevalier_mage", "roi_des_cartes", "rodeuse"]

var _page := Control.new()
var _message := ""


func _ready() -> void:
	var fond := Sprite2D.new()
	fond.texture = load("res://images/fonds/menu.webp")
	fond.centered = false
	fond.scale = Vector2.ONE * 1280.0 / fond.texture.get_width()
	add_child(fond)
	add_child(_page)
	Reseau.joueurs_changes.connect(_afficher)
	Reseau.code_pret.connect(_afficher)
	Reseau.coupe.connect(func(raison: String) -> void:
		_message = raison
		_afficher())
	# Nos niveaux ont pu changer pendant le combat.
	if Reseau.en_ligne and Reseau.joueurs.has(Reseau.moi()):
		Reseau.me_mettre_a_jour(Reseau.joueurs[Reseau.moi()].fiche.classe, false)
	_afficher()


func _poser(n: Control, p: Vector2, taille := Vector2.ZERO) -> Control:
	n.position = p
	if taille:
		n.custom_minimum_size = taille
		n.size = taille
	_page.add_child(n)
	return n


func _afficher() -> void:
	for n in _page.get_children():
		n.queue_free()
	_poser(Style.label("Jouer à plusieurs", 40, Style.OR, true), Vector2(44, 20))
	var retour := _poser(Style.bouton("Quitter"), Vector2(1140, 24)) as Button
	retour.pressed.connect(func() -> void:
		Reseau.quitter()
		Partie.aller("accueil"))
	if not Reseau.en_ligne:
		_accueil()
	elif Reseau.joueurs.is_empty():
		_poser(Style.label("Connexion à la partie…", 28), Vector2(480, 330))
	else:
		_salon()


func _accueil() -> void:
	_poser(Style.label("Deux ou trois joueurs, un héros chacun. Un seul crée la partie, les autres entrent son code.", 21), Vector2(46, 84))
	if _message:
		var m := _poser(Style.label(_message, 21, Color("ff9a7a")), Vector2(46, 124)) as Label
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m.size.x = 1180
	_poser(Style.label("Ton nom", 20, Style.PALE), Vector2(380, 206))
	var nom := _poser(_champ(Reseau.mon_nom, 16), Vector2(380, 236), Vector2(520, 52)) as LineEdit
	nom.text_changed.connect(func(t: String) -> void: Reseau.mon_nom = t.strip_edges() if t.strip_edges() else "Joueur")
	var creer := _poser(Style.bouton("Créer une partie", true), Vector2(380, 326), Vector2(520, 60)) as Button
	creer.pressed.connect(func() -> void:
		_message = ""
		Reseau.heberger())
	_poser(Style.label("Ou entre le code d'un ami", 20, Style.PALE), Vector2(380, 430))
	var code := _poser(_champ("", 17), Vector2(380, 460), Vector2(330, 52)) as LineEdit
	var go := _poser(Style.bouton("Rejoindre"), Vector2(724, 460), Vector2(176, 52)) as Button
	var entrer := func() -> void:
		_message = ""
		if Reseau.rejoindre(code.text):
			_afficher()
	go.pressed.connect(entrer)
	code.text_submitted.connect(func(_t: String) -> void: entrer.call())


func _champ(t: String, longueur: int) -> LineEdit:
	var c := LineEdit.new()
	c.text = t
	c.max_length = longueur
	c.add_theme_font_override("font", Style.TEXTE)
	c.add_theme_font_size_override("font_size", 22)
	c.add_theme_stylebox_override("normal", Style.boite(Color(0, 0, 0, 0.45), Color(Style.OR, 0.45), 12))
	c.add_theme_stylebox_override("focus", Style.boite(Color.TRANSPARENT, Style.OR, 12))
	return c


func _salon() -> void:
	if Reseau.hote():
		if Reseau.code:
			_poser(Style.label("Code à donner à tes amis :", 20, Style.PALE), Vector2(46, 86))
			_poser(Style.label(Reseau.code, 30, Style.OR), Vector2(286, 78))
			var copier := _poser(Style.bouton("Copier"), Vector2(560, 76)) as Button
			copier.pressed.connect(func() -> void:
				DisplayServer.clipboard_set(Reseau.code)
				copier.text = "Copié")
			if not Reseau.port_ouvert:
				_poser(Style.label("Ta box n'a pas ouvert le passage : ce code marche seulement dans la même maison. Sinon, ouvre le port UDP %d." % Reseau.PORT, 17, Color("ffc08a")), Vector2(46, 124))
		else:
			_poser(Style.label("Préparation du code…", 20, Style.PALE), Vector2(46, 86))
	var ids := Reseau.joueurs.keys()
	ids.sort()
	for i in Reseau.MAX_JOUEURS:
		var p := PLACES[i]
		if i >= ids.size():
			var vide := _poser(Style.label("Place libre", 24, Color(Style.PALE, 0.6)), p + Vector2(-150, -190)) as Label
			vide.size.x = 300
			vide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		var j: Dictionary = Reseau.joueurs[ids[i]]
		var h := Heros2D.creer(j.fiche.classe, 370)
		h.habiller(j.fiche.objets)
		h.position = p
		_page.add_child(h)
		var pret: String = "Hôte" if ids[i] == 1 else ("Prêt" if j.pret else "Se prépare")
		for t in [[j.nom, 23, Style.OR if ids[i] == Reseau.moi() else Style.CLAIR, 4], ["%s, niveau %d. %s" % [Partie.classe(j.fiche.classe).nom, j.fiche.niveau, pret], 17, Color("a4f59a") if j.pret else Style.PALE, 34]]:
			var l := _poser(Style.label(t[0], t[1], t[2]), p + Vector2(-170, t[3])) as Label
			l.size.x = 340
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var moi: Dictionary = Reseau.joueurs[Reseau.moi()]
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 8)
	_poser(bas, Vector2(24, 648))
	for c in CLASSES:
		if not Partie.classe(c).jouable():
			continue
		var b := Style.bouton(Partie.classe(c).nom)
		b.add_theme_font_size_override("font_size", 15)
		b.disabled = ids.any(func(id: int) -> bool: return Reseau.joueurs[id].fiche.classe == c)
		b.pressed.connect(Reseau.me_mettre_a_jour.bind(c, false))
		bas.add_child(b)
	if not Reseau.hote():
		_poser(Style.label("Étape %d, choisie par l'hôte" % Reseau.etape, 20), Vector2(640, 658))
		var pret := _poser(Style.bouton("Pas prêt" if moi.pret else "Je suis prêt", not moi.pret), Vector2(1010, 646), Vector2(224, 54)) as Button
		pret.pressed.connect(func() -> void: Reseau.me_mettre_a_jour(moi.fiche.classe, not moi.pret))
		return
	for d in [-10, -1, 1, 10]:
		var b := _poser(Style.bouton("%+d" % d), Vector2({-10: 540, -1: 612, 1: 838, 10: 898}[d], 648)) as Button
		b.disabled = (d < 0 and Reseau.etape == 1) or (d > 0 and Reseau.etape == Partie.etape_max)
		b.pressed.connect(func() -> void: Reseau.choisir_etape(Reseau.etape + d))
	var e := _poser(Style.label("Étape %d" % Reseau.etape, 23), Vector2(672, 656)) as Label
	e.size.x = 150
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var go := _poser(Style.bouton("Lancer le combat", true), Vector2(990, 646), Vector2(244, 54)) as Button
	go.disabled = not Reseau.tous_prets()
	go.pressed.connect(Reseau.lancer)
