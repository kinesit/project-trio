class_name InterfaceZone
extends CanvasLayer
## Affichage en exploration : nom du lieu, invite, dialogues, tableau des quêtes.

var _bulles: Array = []


func _ready() -> void:
	%Dialogue.hide()
	%Tableau.hide()
	%Invite.hide()
	%Suite.pressed.connect(_suite)
	%Fermer.pressed.connect(_fermer_tableau)
	%Recommencer.pressed.connect(_recommencer)
	%ANiveau.toggled.connect(_changer_niveau)
	%Boutique.hide()
	%Potion.pressed.connect(_acheter.bind("potion"))
	%Plume.pressed.connect(_acheter.bind("plume"))
	%Quitter.pressed.connect(_fermer_boutique)
	actualiser()


func actualiser() -> void:
	var niveaux: Array[String] = []
	for c in Partie.equipe:
		niveaux.append("%s %d" % [load(c).nom, Partie.niveau_de(c)])
	%Niveau.text = "%s%s     Potions : %d     Plumes : %d     Or : %d%s" % ["Mode essai     " if Partie.essai else "", ", ".join(niveaux), Partie.potions, Partie.plumes, Partie.pieces,
		"     Reliques : %d" % Partie.reliques.size() if Partie.reliques else ""]


func titre(t: String) -> void:
	%Titre.text = t
	%Titre.modulate.a = 0.0
	var a := create_tween()
	a.tween_property(%Titre, "modulate:a", 1.0, 0.5)
	a.tween_interval(1.8)
	a.tween_property(%Titre, "modulate:a", 0.0, 0.8)


func inviter(t: String) -> void:
	%Invite.visible = t != ""
	%InviteTexte.text = t


func dialogue(nom: String, bulles: Array) -> void:
	if bulles.is_empty():
		return
	_bulles = bulles.duplicate()
	Zone.actuelle.equipe.bloque = true
	%Orateur.text = nom
	%Orateur.visible = nom != ""
	%Dialogue.show()
	$Aide.hide()
	_suite()


func _suite() -> void:
	if _bulles.is_empty():
		%Dialogue.hide()
		$Aide.show()
		Zone.actuelle.equipe.bloque = false
		actualiser()
		return
	%Bulle.text = _bulles.pop_front()
	%Suite.grab_focus()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if %Dialogue.visible and e.physical_keycode == KEY_E:
			get_viewport().set_input_as_handled()
			_suite()
		elif %Tableau.visible and e.keycode == KEY_ESCAPE:
			_fermer_tableau()
		elif %Boutique.visible and e.keycode == KEY_ESCAPE:
			_fermer_boutique()


var _rencontres: Array[Rencontre] = []


func tableau(rencontres: Array[Rencontre]) -> void:
	_rencontres = rencontres
	Zone.actuelle.equipe.bloque = true
	%ANiveau.text = "Monstres à notre niveau (%d)" % Partie.niveau_equipe()
	%ANiveau.set_pressed_no_signal(Partie.monstres_a_niveau)
	%Recommencer.text = "Recommencer à zéro"
	for e in %Quetes.get_children():
		%Quetes.remove_child(e)
		e.queue_free()
	var ouverte := true
	for r in rencontres:
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 58)
		var gagnee := Partie.gagnees.has(r.resource_path)
		b.text = "%s\n%s : %d%s" % [r.nom, "Niveau des monstres" if Partie.monstres_a_niveau else "Niveau conseillé",
			maxi(r.niveau_conseille, Partie.niveau_equipe()) if Partie.monstres_a_niveau else r.niveau_conseille, ", déjà gagné" if gagnee else ""]
		if not ouverte:
			b.text = "%s\nGagne le combat précédent pour l'ouvrir" % r.nom
			b.disabled = true
		b.pressed.connect(func() -> void: Partie.lancer_combat(r, "", Partie.monstres_a_niveau))
		%Quetes.add_child(b)
		ouverte = gagnee
	%Tableau.show()
	if %Quetes.get_child_count():
		%Quetes.get_child(0).grab_focus()


func _changer_niveau(oui: bool) -> void:
	Partie.monstres_a_niveau = oui
	Partie.sauver()
	tableau(_rencontres)


func _fermer_tableau() -> void:
	%Tableau.hide()
	Zone.actuelle.equipe.bloque = false


func _recommencer() -> void:
	if %Recommencer.text != "Confirmer : tout effacer":
		%Recommencer.text = "Confirmer : tout effacer"
		return
	Partie.recommencer()
	_fermer_tableau()
	actualiser()


# ---------- Marchand ----------

var _prix := {}


func boutique(nom: String, bonjour: String, prix_potion: int, prix_plume: int) -> void:
	Zone.actuelle.equipe.bloque = true
	_prix = {"potion": prix_potion, "plume": prix_plume}
	%BoutiqueNom.text = nom
	%BoutiqueTexte.text = bonjour
	%Boutique.show()
	_actualiser_boutique()
	%Quitter.grab_focus()


func _actualiser_boutique() -> void:
	actualiser()
	%Or.text = "Tu as %d pièces d'or." % Partie.pieces
	%Potion.text = "Potion, soigne un allié : %d or (tu en as %d)" % [_prix.potion, Partie.potions]
	%Plume.text = "Plume, relève un allié : %d or (tu en as %d)" % [_prix.plume, Partie.plumes]
	%Potion.visible = _prix.potion > 0
	%Plume.visible = _prix.plume > 0
	%Potion.disabled = Partie.pieces < _prix.potion
	%Plume.disabled = Partie.pieces < _prix.plume


func _acheter(objet: String) -> void:
	if Partie.pieces < _prix[objet]:
		return
	Partie.pieces -= _prix[objet]
	if objet == "potion":
		Partie.potions += 1
	else:
		Partie.plumes += 1
	Partie.sauver()
	Sons.jouer("soin")
	_actualiser_boutique()


func _fermer_boutique() -> void:
	%Boutique.hide()
	Zone.actuelle.equipe.bloque = false
