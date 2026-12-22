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
	actualiser()


func actualiser() -> void:
	%Niveau.text = "Niveau %d     %s     Potions : %d     Plumes : %d" % [Partie.niveau,
		"niveau maximum" if Partie.niveau == Partie.NIVEAU_MAX else "%d / %d XP" % [Partie.xp, Partie.xp_requise()], Partie.potions, Partie.plumes]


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


func tableau(rencontres: Array[Rencontre]) -> void:
	Zone.actuelle.equipe.bloque = true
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
		b.text = "%s\nNiveau conseillé : %d%s" % [r.nom, r.niveau_conseille, ", déjà gagné" if gagnee else ""]
		if not ouverte:
			b.text = "%s\nGagne le combat précédent pour l'ouvrir" % r.nom
			b.disabled = true
		b.pressed.connect(func() -> void: Partie.lancer_combat(r))
		%Quetes.add_child(b)
		ouverte = gagnee
	%Tableau.show()
	if %Quetes.get_child_count():
		%Quetes.get_child(0).grab_focus()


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
