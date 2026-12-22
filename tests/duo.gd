extends "res://tests/robot.gd"
## Teste le jeu à plusieurs avec plusieurs Godot sur la même machine.
## Lance un « hote <joueurs> » puis des « client » ; à la fin, chacun écrit l'état du combat : ils doivent être identiques.
## « hote <joueurs> <étape> » choisit le combat, par exemple 107 pour voir la seconde forme d'Ignis.
## « client roi » joue le Roi des Cartes, dont le hasard doit tomber pareil partout.
## « client part » quitte en plein combat, pour vérifier que l'hôte reprend son héros.

func _jouer() -> void:
	var a := OS.get_cmdline_user_args()
	var hote := a[0] == "hote"
	Partie.sauvegarde = "user://duo_%s.json" % OS.get_process_id()
	Partie.recommencer()
	Partie.explications_vues = true
	get_tree().current_scene = null
	adresse = 0.6
	for c in Partie.toutes_les_classes():
		Partie.progres[c] = {"niveau": 30, "xp": 0}
	Partie.etape_max = 30
	Partie.etape = 28
	Reseau.coupe.connect(func(r: String) -> void:
		print("COUPÉ : ", r)
		get_tree().quit())
	if hote:
		Reseau.heberger()
		while Reseau.joueurs.size() < int(a[1]) or not Reseau.tous_prets():
			await get_tree().process_frame
		Combat.vitesse_jeu = 6.0
		if a.size() > 2:
			Reseau.etape = int(a[2])
		Reseau.lancer()
	else:
		Reseau.rejoindre(Reseau._faire_code("0.0.0.0", "127.0.0.1"))
		while not Reseau.joueurs.has(Reseau.moi()):
			await get_tree().process_frame
		Reseau.me_mettre_a_jour("roi_des_cartes" if "roi" in a else Reseau.joueurs[Reseau.moi()].fiche.classe, true)
	Combat.vitesse_jeu = 6.0
	while get_tree().current_scene is not Combat:
		await get_tree().process_frame
	combat = get_tree().current_scene
	Engine.time_scale = 6.0
	while not combat.fini:
		await get_tree().process_frame
		if a.size() > 1 and a[1] == "part" and combat.tours > 6:
			print("je pars")
			get_tree().quit()
			return
		if combat.attend_choix:
			var c := _choisir(combat.actif)
			combat.choisir(c[0], c[1])
		elif combat.coup and not combat.coup.fait and combat.coup.defense == "" and combat.coup.impact - combat.horloge < 0.25 and not _vu.has(combat._numero):
			_vu[combat._numero] = true
			if _de.randf() < adresse:
				combat.coup.defense = "parade" if _de.randf() < 0.3 else "esquive"
	print("ÉTAT %s tours=%d %s" % [combat.gagne, combat.tours, combat.unites.map(func(u: Combattant) -> String: return "%s:%d" % [u.nom, u.pv])])
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()
