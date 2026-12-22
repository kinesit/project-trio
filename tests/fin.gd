extends "res://tests/robot.gd"
## Photographie l'écran de fin d'un combat : -- <étape> <image> [classe,classe,classe] [defaite]. Puis le salon : -- salon <image>.

func _jouer() -> void:
	var a := OS.get_cmdline_user_args()
	Partie.sauvegarde = "user://fin.json"
	Partie.recommencer()
	Partie.explications_vues = true
	get_tree().current_scene = null
	if a[0] == "salon":
		Reseau.mon_nom = "Yacine"
		Reseau.heberger()
		for x in [[2, "Rayken", "mage", 12], [3, "Sam", "chevalier_mage", 9]]:
			Partie.progres[x[2]] = {"niveau": x[3], "xp": 0}
			Partie.equiper(Partie.tirer_objet(40, true), x[2])
			Reseau.joueurs[x[0]] = {"nom": x[1], "pret": x[0] == 2, "fiche": Partie.fiche(x[2])}
		Reseau._port_fait(null, "")
		Reseau.port_ouvert = true
		get_tree().change_scene_to_file("res://scenes/salon.tscn")
	else:
		var n := int(a[0])
		if a.size() > 2:
			Partie.equipe.assign(a[2].split(","))
		_equiper_pour(Partie.niveau_etape(n))
		if a.size() > 3:
			for c in Partie.equipe:
				Partie.progres[c].niveau = maxi(1, n - 34)
		Partie.etape_max = mini(n, Partie.DERNIERE_ETAPE)
		adresse = 1.0 if a.size() < 4 else 0.1
		Combat.vitesse_jeu = 10.0
		await _combattre(n)
		Engine.time_scale = 1.0
	if a[0] != "salon" and Partie.sac.size() > 9:
		# Équipe le dernier objet trouvé.
		Partie.equiper(Partie.sac[-1], Partie.equipe[0])
	await get_tree().create_timer(2.0, true, false, true).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
