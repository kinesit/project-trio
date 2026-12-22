class_name FinCombat
extends Control
## L'écran de fin : niveaux gagnés, sorts appris, objets trouvés.

var _combat: Combat
var _objets := HBoxContainer.new()
var _butin: Array[Dictionary] = []
## Classe -> son image en bas de l'écran, pour voir l'objet sur le héros.
var _heros := {}


func montrer(c: Combat, gagne: bool) -> void:
	_combat = c
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var voile := ColorRect.new()
	voile.color = Color(Style.NUIT, 0.86)
	voile.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(voile)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.position = Vector2(150, 30)
	v.size.x = 980
	add_child(v)
	v.add_child(Style.label("Victoire" if gagne else "Défaite", 54, Style.OR if gagne else Color("ff7a6a"), true))
	if gagne:
		_gagner(v)
	else:
		v.add_child(Style.label("Ton équipe garde ses niveaux et ses objets.\nEssaie de parer, change d'équipement ou refais une étape plus facile pour gagner de l'expérience.", 21))
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 14)
	v.add_child(bas)
	var suite := gagne and _combat.etape < Partie.DERNIERE_ETAPE
	if not Reseau.en_ligne:
		var b := Style.bouton("Étape suivante" if suite else "Recommencer l'étape", true)
		b.custom_minimum_size = Vector2(210, 54)
		b.pressed.connect(func() -> void:
			if suite:
				Partie.etape = _combat.etape + 1
			Partie.sauver()
			Reseau.preparer_solo(Partie.etape)
			Partie.aller("combat"))
		bas.add_child(b)
	var r := Style.bouton("Retour au salon" if Reseau.en_ligne else "Retour à l'aventure", Reseau.en_ligne)
	r.custom_minimum_size = Vector2(210, 54)
	r.pressed.connect(func() -> void:
		Partie.sauver()
		Partie.aller("salon" if Reseau.en_ligne else "aventure"))
	bas.add_child(r)
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _gagner(v: VBoxContainer) -> void:
	var n := _combat.etape
	var boss := n == Partie.zone_de(n).fin
	Partie.etape_max = maxi(Partie.etape_max, mini(n + 1, Partie.DERNIERE_ETAPE)) if n <= Partie.etape_max else Partie.etape_max
	var heros := HBoxContainer.new()
	heros.add_theme_constant_override("separation", 14)
	v.add_child(heros)
	for u in _combat.unites:
		if not u.heros or not _combat.a_moi(u):
			continue
		var g := Partie.gagner_xp(u.classe, Partie.xp_etape(mini(n, u.niveau + 5), boss))
		heros.add_child(_carte_heros(u, g))
		var h := Heros2D.creer(u.classe, 236)
		h.position = Vector2(700 + 190 * _heros.size(), 712)
		h.habiller(Partie.fiche(u.classe).objets)
		add_child(h)
		_heros[u.classe] = h
	for i in 2 if boss else 1:
		_butin.append(Partie.tirer_objet(n, boss))
	Partie.sauver()
	v.add_child(Style.label("Objet trouvé" if _butin.size() == 1 else "Objets trouvés", 24, Style.OR, true))
	_objets.add_theme_constant_override("separation", 14)
	v.add_child(_objets)
	_montrer_butin()


func _carte_heros(u: Combattant, g: Dictionary) -> Control:
	var f := PanelContainer.new()
	f.custom_minimum_size = Vector2(316, 116)
	f.add_theme_stylebox_override("panel", Style.boite(Color(u.couleur.darkened(0.55), 0.85), Color(Style.OR, 0.35), 14))
	var v := VBoxContainer.new()
	f.add_child(v)
	v.add_child(Style.label(u.nom, 21))
	v.add_child(Style.label("Niveau %d" % g.niveau if g.niveau == g.avant else "Niveau %d, il monte !" % g.niveau, 18, Style.OR if g.niveau > g.avant else Style.PALE))
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0.5)
	fond.custom_minimum_size.y = 8
	v.add_child(fond)
	var b := ColorRect.new()
	b.color = Style.OR
	b.size = Vector2(0, 8)
	fond.add_child(b)
	var part := 1.0 if g.niveau == Partie.NIVEAU_MAX else float(Partie.xp_de(u.classe)) / Partie.xp_requise(g.niveau)
	create_tween().tween_property(b, "size:x", 288 * part, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for s: Sort in g.sorts:
		v.add_child(Style.label("Nouveau sort : %s" % s.nom, 18, Color("a4f59a")))
	return f


func _montrer_butin() -> void:
	for n in _objets.get_children():
		n.queue_free()
	for o in _butin:
		var f := PanelContainer.new()
		var c := Partie.COULEURS_RARETE[o.rarete]
		f.custom_minimum_size = Vector2(480, 0)
		f.add_theme_stylebox_override("panel", Style.boite(Color(c.darkened(0.75), 0.92), c, 16))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		f.add_child(v)
		v.add_child(Style.label(Partie.nom_objet(o), 23, c))
		v.add_child(Style.label("%s, niveau %d" % [Partie.RARETES[o.rarete].capitalize(), o.niveau], 16, Style.PALE))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		for u in _combat.unites:
			if not u.heros or not _combat.a_moi(u):
				continue
			var porte: bool = o.porteur == u.classe
			var niveau := Partie.niveau_de(u.classe)
			var ancien = Partie.porte(u.classe).get(o.piece)
			var ecart := roundi((Partie.bonus(o, niveau) - (Partie.bonus(ancien, niveau) if ancien and not porte else 0.0)) * 100)
			var b := Style.bouton(u.nom + "\n" + ("le porte" if porte else ("%+d %% " % ecart) + {"arme": "dégâts", "tenue": "PV", "cape": "vitesse"}[o.piece]), porte)
			b.add_theme_font_size_override("font_size", 16)
			b.custom_minimum_size = Vector2(142, 0)
			b.pressed.connect(func() -> void:
				Sons.jouer("parade")
				Partie.equiper(o, u.classe)
				for id: String in _heros:
					_heros[id].habiller(Partie.fiche(id).objets)
				_heros[u.classe].eclair()
				_montrer_butin())
			h.add_child(b)
		_objets.add_child(f)
