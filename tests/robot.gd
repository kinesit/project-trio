extends Node
## Joue tout seul, pour vérifier le jeu sans clavier. N'est jamais lancé en jouant normalement.
## Équilibrage : godot --headless --fixed-fps 60 --path . res://tests/robot.tscn -- combats 20 (ajouter un numéro de 0 à 4 pour une seule rencontre)
## Parcours    : godot --headless --fixed-fps 60 --path . res://tests/robot.tscn -- parcours
## Images      : godot --path . res://tests/robot.tscn -- images /dossier/de/sortie

var _args := OS.get_cmdline_user_args()
## Chances de réussir une parade ou une esquive.
var _parade := 0.15
var _esquive := 0.25


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_demarrer.call_deferred()


func _demarrer() -> void:
	# Le robot survit aux changements de scène et ne touche pas à la vraie sauvegarde.
	get_tree().current_scene = null
	Partie.sauvegarde = "user://essai.json"
	Partie.recommencer()
	Partie.explications_vues = true
	if _args.size() > 1 and _args[0] == "images":
		await _images(_args[1])
	elif _args and _args[0] == "parcours":
		await _parcours()
	else:
		await _combats(int(_args[1]) if _args.size() > 1 else 10)
	get_tree().quit()


# ---------- Équilibrage ----------

func _combats(nombre: int) -> void:
	var fichiers := DirAccess.get_files_at("res://donnees/rencontres")
	if _args.size() > 2:
		fichiers = [fichiers[int(_args[2])]]
	for f in fichiers:
		var r: Rencontre = load("res://donnees/rencontres/" + f)
		# Un joueur qui débute (40 % des coups évités), puis un joueur à l'aise (75 %).
		for adresse in [[0.15, 0.25], [0.4, 0.35]]:
			_parade = adresse[0]
			_esquive = adresse[1]
			var niveau := r.niveau_conseille
			var gagnes := 0
			var duree := 0.0
			for i in nombre:
				var bilan: Array = await _un_combat(r, niveau)
				gagnes += int(bilan[0])
				duree += bilan[1]
			print("%s, niveau %d, %d %% des coups évités : %d %% gagnés, %d s hors réflexion" % [r.nom, niveau, roundi(100 * (_parade + _esquive)), 100 * gagnes / nombre, duree / nombre])


func _un_combat(r: Rencontre, niveau: int) -> Array:
	Partie.niveau = niveau
	Partie.potions = 3
	Partie.plumes = 1
	Partie.rencontre = r
	var c: Combat = load(Partie.COMBAT).instantiate()
	add_child(c)
	var dernier := {}
	while not c.fini:
		await get_tree().process_frame
		_jouer(c, dernier)
	var bilan := [not c.vivants(true).is_empty(), c.horloge]
	get_tree().paused = false
	c.queue_free()
	await get_tree().process_frame
	return bilan


## Choisit une action simple, et défend avec un taux de réussite humain.
func _jouer(c: Combat, dernier: Dictionary) -> void:
	if c.attend_choix:
		var u := c.actif
		var blesse: Combattant = null
		for h in c.vivants(true):
			if h.pv < h.pv_max * 0.45:
				blesse = h
		if c.utilisable(u, c.plume):
			c.interface._valider(c.plume, c.cibles(c.plume)[0])
			return
		var l := u.sorts.filter(func(s: Sort) -> bool: return s.soin == 0 and c.utilisable(u, s))
		if blesse:
			for s in u.sorts + [c.potion]:
				if s.soin and c.utilisable(u, s):
					c.interface._valider(s, blesse)
					return
		if l.is_empty():
			c.interface._valider(null, null)
			return
		var s: Sort = l.pick_random()
		var p := c.cibles(s)
		c.interface._valider(s, p[0] if p else null)
	elif not c.coup.is_empty() and not c.coup.fait and c.coup.impact != dernier.get("impact"):
		if c.coup.impact - c.horloge < 0.05:
			dernier.impact = c.coup.impact
			var x := randf()
			if x < _parade:
				_envoyer(KEY_E, true)
				_envoyer(KEY_E, false)
			elif x < _parade + _esquive:
				_envoyer(KEY_SPACE, true)
				_envoyer(KEY_SPACE, false)


# ---------- Parcours : taverne, forêt, combat, retour ----------

func _parcours() -> void:
	get_tree().change_scene_to_file(Partie.TAVERNE)
	await _attendre(0.5)
	_verifier("la taverne se charge", Zone.actuelle.nom == "La taverne du Croissant")
	await _marcher_vers(Vector3(6, 0, -2.6))
	await _touche(KEY_E)
	_verifier("le tavernier parle", Zone.actuelle.interface.get_node("%Dialogue").visible)
	for i in 4:
		await _touche(KEY_E)
	_verifier("le dialogue se ferme", not Zone.actuelle.equipe.bloque)
	await _marcher_vers(Vector3(0, 0, -4.8))
	await _touche(KEY_E)
	_verifier("le tableau s'ouvre", Zone.actuelle.interface.get_node("%Tableau").visible)
	await _touche(KEY_ESCAPE)
	await _marcher_vers(Vector3(0, 0, 6))
	await _touche(KEY_E)
	await _attendre(1.0)
	_verifier("la porte mène à la forêt", Zone.actuelle.nom == "La forêt d'automne")
	await _marcher_vers(Vector3(-3, 0, 18))
	await _marcher_vers(Vector3(-8.6, 0, 9.5))
	await _attendre(1.0)
	var c := get_tree().current_scene as Combat
	_verifier("toucher les monstres lance le combat", c != null)
	_parade = 1.0
	var dernier := {}
	while not c.fini:
		await get_tree().process_frame
		_jouer(c, dernier)
	_verifier("les parades au clavier fonctionnent", c.stats.parades > 0)
	_verifier("le combat est gagné", not c.vivants(true).is_empty())
	await _attendre(3.0)
	await _touche(KEY_ENTER)
	await _attendre(1.0)
	_verifier("retour dans la forêt", Zone.actuelle.nom == "La forêt d'automne" and get_tree().current_scene is Zone)
	_verifier("l'équipe reprend au même endroit", Zone.actuelle.equipe.global_position.distance_to(Vector3(-8.6, 0, 9.5)) < 4)
	_verifier("les monstres battus ont disparu", Zone.actuelle.find_child("OreeDuBois") == null)
	_verifier("l'expérience monte", Partie.niveau == 2)
	for p in [Vector3(-9, 0, 5), Vector3(-15, 0, 2), Vector3(-19, 0, -3)]:
		await _marcher_vers(p)
	await _touche(KEY_E)
	_verifier("le coffre donne 2 potions", Partie.coffres.size() == 1)
	Partie.charger()
	_verifier("la partie est sauvegardée", Partie.niveau == 2 and Partie.coffres.size() == 1)


func _verifier(quoi: String, vrai: bool) -> void:
	print(("OK      " if vrai else "ÉCHEC   ") + quoi)


func _envoyer(touche: Key, appui: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = touche
	e.physical_keycode = touche
	e.pressed = appui
	Input.parse_input_event(e)


func _touche(touche: Key) -> void:
	_envoyer(touche, true)
	await _attendre(0.1)
	_envoyer(touche, false)
	await _attendre(0.1)


## Avance avec les flèches jusqu'au point voulu, en tournant la vue vers lui.
func _marcher_vers(but: Vector3) -> void:
	var e := Zone.actuelle.equipe
	_envoyer(KEY_UP, true)
	for i in 900:
		if not is_instance_valid(e) or e.bloque:
			break
		var d := but - e.global_position
		d.y = 0
		if d.length() < 0.4:
			break
		e.angle_camera = atan2(-d.x, -d.z)
		await get_tree().physics_frame
	_envoyer(KEY_UP, false)
	await _attendre(0.2)


# ---------- Images ----------

func _images(dossier: String) -> void:
	for scene in [Partie.TAVERNE, "res://scenes/zones/foret.tscn"]:
		get_tree().change_scene_to_file(scene)
		await _attendre(1.0)
		await _photo(dossier, scene.get_file().get_basename())
		if scene == Partie.TAVERNE:
			Zone.actuelle.find_child("TableauQuetes").interagir()
			await _photo(dossier, "tableau")
			Zone.actuelle.interface._fermer_tableau()
			Zone.actuelle.find_child("Tavernier").interagir()
			await _photo(dossier, "dialogue")
	# Un sort de chaque sorte, pris en plein effet.
	Partie.rencontre = load("res://donnees/rencontres/5_gardien_en_colere.tres")
	get_tree().change_scene_to_file(Partie.COMBAT)
	await _attendre(0.5)
	var c: Combat = get_tree().current_scene
	c.set_process_input(false)
	await _attendre(1.0)
	for essai in [["brise_garde", 0, 0.75], ["tourbillon", 0, 0.6], ["croix_ecarlate", 0, 1.0], ["boule_de_feu", 1, 0.55], ["givre", 1, 0.55], ["foudre", 1, 0.65], ["neant", 1, 1.0], ["siphon", 1, 0.55], ["double_tir", 2, 0.4], ["pluie_de_fleches", 2, 0.85], ["baume", 2, 0.6], ["rempart", 0, 0.25]]:
		while not c.attend_choix:
			await get_tree().process_frame
			_jouer(c, {}) if not c.coup.is_empty() else null
		c.attend_choix = false
		c.interface.get_node("%Menu").hide()
		var s: Sort = load("res://donnees/sorts/%s.tres" % essai[0])
		var l := c.cibles(s)
		c._executer(c.unites[essai[1]], s, l[0] if l else null)
		await _attendre(essai[2])
		await _photo(dossier, "sort_" + essai[0])
		await _attendre(1.6)
		c.attend_choix = true
	c.interface.demander(c.actif)
	c.interface._prendre(c.unites[0].sorts[0])
	await _photo(dossier, "cible")
	c.interface.expliquer_defense()
	await _photo(dossier, "explication")


func _attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _photo(dossier: String, nom: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
