class_name FinCombat
extends Control
## La fenêtre de fin de combat : à gauche ce qu'on a gagné, à droite ce qu'on a perdu.

const ROUGE := Color("ff8a78")
const VERT := Color("a4f59a")

var _combat: Combat
var _objets := VBoxContainer.new()
var _butin: Array[Dictionary] = []
var _jetes: Array[Dictionary] = []
## Classe -> son image en bas de l'écran, pour voir l'objet sur le héros.
var _heros := {}


func montrer(c: Combat, gagne: bool) -> void:
	_combat = c
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var voile := ColorRect.new()
	voile.color = Color(Style.NUIT, 0.86)
	voile.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(voile)
	var titre := Style.label("Victoire" if gagne else "Défaite", 46, Style.OR if gagne else ROUGE, true)
	titre.position = Vector2(60, 14)
	add_child(titre)
	var sous := Style.label("%s, %s. %d tours, %d parades, %d esquives, %d combos." % [Partie.nom_etape(c.etape), Partie.zone_de(c.etape).nom, c.tours, c.stats.parades, c.stats.esquives, c.stats.combos], 17, Style.PALE)
	sous.position = Vector2(360, 38)
	add_child(sous)
	var gains := _cadre("Ce que tu as gagné", Vector2(60, 84), Vector2(664, 540), Style.OR)
	if c.essai:
		gains.add_child(_phrase("C'était un essai avec une équipe de niveau 100 : rien n'est gagné ni perdu.\n\nPour affronter Ignis pour de vrai, et gagner une rune de feu, il faut battre le boss du désert."))
	elif gagne:
		_gagner(gains)
	else:
		gains.add_child(_phrase("Rien cette fois. Tu gardes tes niveaux et tes objets.\n\nPour y arriver : pare au bon moment, change d'équipement, ou refais une étape plus facile pour gagner de l'expérience."))
	_pertes(_cadre("Ce que tu as perdu", Vector2(744, 84), Vector2(476, 300), ROUGE), gagne)
	for u in _miens():
		var h := Heros2D.creer(u.classe, 270)
		h.position = Vector2(836 + 152 * _heros.size(), 690)
		h.habiller(Partie.fiche(u.classe))
		add_child(h)
		_heros[u.classe] = h
		if gagne:
			h.prendre_pose({}, 0.1)
		else:
			h.matiere.set_shader_parameter("gris", 0.7)
	_boutons(gagne)
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)


func _miens() -> Array[Combattant]:
	return _combat.unites.filter(func(u: Combattant) -> bool: return u.heros and _combat.a_moi(u))


func _cadre(titre: String, p: Vector2, taille: Vector2, couleur: Color) -> VBoxContainer:
	var f := PanelContainer.new()
	f.position = p
	f.size = taille
	f.custom_minimum_size = taille
	f.add_theme_stylebox_override("panel", Style.cadre(22))
	add_child(f)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	f.add_child(v)
	v.add_child(Style.label(titre, 23, couleur, true))
	return v


func _phrase(t: String, taille := 18, couleur := Style.CLAIR) -> Label:
	var l := Style.label(t, taille, couleur)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _boutons(gagne: bool) -> void:
	var bas := HBoxContainer.new()
	bas.add_theme_constant_override("separation", 14)
	bas.position = Vector2(60, 640)
	add_child(bas)
	var suite := gagne and not _combat.essai and _combat.etape < Partie.DERNIERE_ETAPE
	if not Reseau.en_ligne:
		var b := Style.bouton("Étape suivante" if suite else "Combattre encore" if gagne or _combat.essai else "Recommencer l'étape", true)
		b.custom_minimum_size = Vector2(230, 54)
		b.pressed.connect(func() -> void:
			if suite:
				Partie.etape = _combat.etape + 1
			Partie.sauver()
			if _combat.essai:
				Reseau.preparer_essai(_combat.etape)
			else:
				Reseau.preparer_solo(Partie.etape)
			Partie.aller("combat"))
		bas.add_child(b)
	var r := Style.bouton("Retour au salon" if Reseau.en_ligne else "Retour à l'aventure", Reseau.en_ligne)
	r.custom_minimum_size = Vector2(230, 54)
	r.pressed.connect(func() -> void:
		Partie.sauver()
		Partie.onglet = 0
		Partie.aller("salon" if Reseau.en_ligne else "aventure"))
	bas.add_child(r)
	if not Reseau.en_ligne:
		var v := Style.bouton("Village")
		v.custom_minimum_size = Vector2(130, 54)
		v.pressed.connect(func() -> void:
			Partie.sauver()
			Partie.aller("accueil"))
		bas.add_child(v)


# ---------- Gains ----------

func _gagner(v: VBoxContainer) -> void:
	var n := _combat.etape
	var zone := Partie.zone_de(n)
	var dragon := Partie.est_dragon(n)
	var boss := n == zone.fin or dragon
	for u in _miens():
		# Un héros en retard rattrape vite, mais pas d'un seul coup.
		var xp := Partie.xp_etape(mini(Partie.niveau_etape(n), u.niveau + 20), boss)
		v.add_child(_ligne_heros(u, xp, Partie.gagner_xp(u.classe, xp)))
	if n == Partie.etape_max and n < Partie.DERNIERE_ETAPE:
		Partie.etape_max = n + 1
		v.add_child(Style.label("Nouvelle zone ouverte : %s" % Partie.zone_de(n + 1).nom if boss else "Étape %d ouverte" % (n + 1), 18, VERT))
	if n == Partie.DERNIERE_ETAPE:
		Partie.termine = true
	if dragon:
		var rune := Partie.tirer_rune(n)
		if rune:
			_butin.append(rune)
		else:
			v.add_child(Style.label("Pas d'objet runique cette fois. Le dragon en garde peut-être un.", 17, Style.PALE))
	for i in 3 if boss and not dragon else 2:
		_butin.append(Partie.tirer_objet(n, boss))
		if Partie.dernier_jete:
			_jetes.append(Partie.dernier_jete)
	Partie.sauver()
	_objets.add_theme_constant_override("separation", 7)
	v.add_child(_objets)
	_montrer_butin()


func _ligne_heros(u: Combattant, xp: int, g: Dictionary) -> Control:
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", Style.boite(Color(u.couleur.darkened(0.55), 0.8), Color.TRANSPARENT, 7))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	f.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var nom := Style.label(u.nom, 19)
	nom.custom_minimum_size.x = 150
	h.add_child(nom)
	var xp_texte := Style.label("Niveau maximum" if g.avant == Partie.NIVEAU_MAX else "+%d XP" % xp, 18, Style.OR)
	xp_texte.custom_minimum_size.x = 100
	h.add_child(xp_texte)
	h.add_child(Style.label("Niveau %d" % g.niveau if g.niveau == g.avant else "Niveau %d, puis %d" % [g.avant, g.niveau], 18, VERT if g.niveau > g.avant else Style.PALE))
	for s: Sort in g.sorts:
		v.add_child(Style.label("Nouveau sort : %s" % s.nom, 17, VERT))
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0.5)
	fond.custom_minimum_size.y = 6
	v.add_child(fond)
	var b := ColorRect.new()
	b.color = Style.OR
	b.size = Vector2(0, 6)
	fond.add_child(b)
	var part := 1.0 if g.niveau == Partie.NIVEAU_MAX else float(Partie.xp_de(u.classe)) / Partie.xp_requise(g.niveau)
	create_tween().tween_property(b, "size:x", 618 * part, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	return f


func _montrer_butin() -> void:
	for n in _objets.get_children():
		n.queue_free()
	for o in _butin:
		var f := PanelContainer.new()
		var c := Partie.couleur_objet(o)
		f.add_theme_stylebox_override("panel", Style.boite(Color(c.darkened(0.75), 0.92), c, 7))
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		f.add_child(h)
		h.add_child(Icone.creer(o, "", 46))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", -2)
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(v)
		v.add_child(Style.label(Partie.nom_objet(o), 18, c))
		var rune: bool = o.piece == "rune"
		v.add_child(Style.label("Objet runique !" if rune else "%s, niveau %d" % [Partie.RARETES[o.rarete].capitalize(), o.niveau], 14, Style.CLAIR if rune else Style.PALE))
		for u in _miens():
			var porte: bool = o.porteur == u.classe
			var ecart := roundi(Partie.gain(o, u.classe) * 100)
			var effet: String = {"degats": "dégâts", "pv": "PV", "vitesse": "vitesse", "vol": "vol de vie", "critique": "critique", "pa": "PA"}[Partie.stat_objet(o)]
			var b := Style.bouton(u.nom + "\n" + ("le porte" if porte else ("%+d " % (ecart / 100) if effet == "PA" else "%+d %% " % ecart) + effet), porte)
			b.add_theme_font_size_override("font_size", 13)
			b.custom_minimum_size = Vector2(112, 0)
			b.pressed.connect(func() -> void:
				Sons.jouer("parade")
				Partie.equiper(o, u.classe)
				for id: String in _heros:
					_heros[id].habiller(Partie.fiche(id))
				_heros[u.classe].eclair()
				_montrer_butin())
			h.add_child(b)
		_objets.add_child(f)


# ---------- Pertes ----------

func _pertes(v: VBoxContainer, gagne: bool) -> void:
	for u in _miens():
		var t := "aucun PV perdu" if u.pv_perdus == 0 else "%d PV perdus" % u.pv_perdus
		if u.pv_soignes:
			t += ", %d soignés" % u.pv_soignes
		if u.chutes:
			t += ", tombé" + (" %d fois" % u.chutes if u.chutes > 1 else "")
		v.add_child(_phrase("%s : %s" % [u.nom, t], 18, ROUGE if u.chutes else Style.CLAIR))
	var objets := []
	var bues := Combat.POTIONS - _combat.potions
	var usees := Combat.PLUMES - _combat.plumes
	if bues:
		objets.append("%d potion%s" % [bues, "s" if bues > 1 else ""])
	if usees:
		objets.append("%d plume" % usees)
	if objets:
		v.add_child(_phrase("Utilisé : %s. Le stock est rempli au prochain combat." % " et ".join(objets)))
	for o in _jetes:
		v.add_child(_phrase("Sac plein, objet jeté : %s" % Partie.nom_objet(o), 18, ROUGE))
	if not gagne:
		v.add_child(_phrase("Aucune autre perte.", 18, Style.PALE))
