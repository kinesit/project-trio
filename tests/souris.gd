extends Node
## Clique vraiment dans les écrans, comme un joueur : choix de l'équipe, étape, sort, cible.
## xvfb-run godot --rendering-driver opengl3 res://tests/souris.tscn

func _ready() -> void:
	_jouer.call_deferred()


func _clic(p: Vector2) -> void:
	for appui in [null, true, false]:
		var e: InputEventMouse = InputEventMouseMotion.new() if appui == null else InputEventMouseButton.new()
		e.position = p
		e.global_position = p
		if appui != null:
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = appui
		get_viewport().push_input(e, true)
		await get_tree().process_frame


## Clique au milieu du bouton qui porte ce texte.
func _bouton(texte: String) -> bool:
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.text.begins_with(texte) and b.is_visible_in_tree() and not b.disabled:
			await _clic(b.get_global_rect().get_center())
			return true
	print("ÉCHEC : bouton introuvable : ", texte)
	return false


func _scene(nom: String) -> Node:
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 8000:
		var s := get_tree().current_scene
		if s and s.scene_file_path.ends_with(nom + ".tscn"):
			await get_tree().create_timer(0.7).timeout
			return s
		await get_tree().process_frame
	print("ÉCHEC : écran jamais ouvert : ", nom)
	return null


func _jouer() -> void:
	Partie.sauvegarde = "user://souris.json"
	Partie.recommencer()
	Partie.etape_max = 2
	Partie.explications_vues = false
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/accueil.tscn")
	await _scene("accueil")
	# La taverne, puis l'armurerie, puis le portail, en cliquant sur l'image.
	await _clic(Vector2(300, 260))
	await _scene("choix")
	# Enlève puis remet le Mage.
	await _clic(Vector2(500, 350))
	print("équipe à deux, solo fermé : ", get_tree().current_scene._solo.disabled)
	await _clic(Vector2(500, 350))
	await _bouton("Valider")
	await _scene("accueil")
	await _clic(Vector2(1130, 300))
	print("inventaire ouvert : ", (await _scene("inventaire")) != null)
	await _bouton("Runes")
	await _bouton("Équiper au mieux")
	await _bouton("Retour au village")
	await _scene("accueil")
	await _clic(Vector2(765, 330))
	print("étapes ouvertes : ", (await _scene("aventure"))._onglet == 0)
	await _bouton("Inventaire")
	await _scene("inventaire")
	await _bouton("Aventure")
	await _scene("aventure")
	await _bouton("Sorts")
	await _bouton("Étapes")
	await _bouton("2")
	await _bouton("Combattre")
	var c: Combat = await _scene("combat")
	if c == null:
		get_tree().quit()
		return
	Combat.vitesse_jeu = 3.0
	Engine.time_scale = 3.0
	print("étape 2 : ", c.etape == 2, ", équipe : ", Partie.equipe)
	var defenses := 0
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 60000:
		await get_tree().process_frame
		if c.fini:
			break
		if c.attend_choix and c.interface._menu and c.interface._vise == null:
			await _bouton(c.actif.sorts[0].nom if c.utilisable(c.actif, c.actif.sorts[0]) else "Finir le tour")
			if c.interface._vise:
				var t := c.vivants(false)[0]
				await _clic(t.get_parent().get_global_transform() * t.milieu())
				if c.attend_choix:
					print("ÉCHEC : la cible n'a pas répondu")
					break
		for b: Button in get_tree().root.find_children("*", "Button", true, false):
			if b.text == "Compris" and b.is_visible_in_tree():
				await _bouton("Compris")
				print("explication lue")
		if c.coup and not c.coup.fait and c.coup.defense == "" and c.coup.impact - c.horloge < 0.09:
			var e := InputEventKey.new()
			e.physical_keycode = KEY_E
			e.pressed = true
			get_viewport().push_input(e)
			defenses += 1
	Combat.vitesse_jeu = 1.0
	Engine.time_scale = 1.0
	print("fini : %s, gagné : %s, parades %d sur %d appuis" % [c.fini, c.gagne, c.stats.parades, defenses])
	await get_tree().create_timer(0.8).timeout
	await _bouton("Guerrier\n")
	print("objet porté : ", Partie.porte("guerrier").size() == 1)
	await _bouton("Étape suivante")
	await get_tree().create_timer(0.6).timeout
	var suivant: Combat = await _scene("combat")
	print("étape suivante : ", suivant.etape)
	get_tree().quit()
