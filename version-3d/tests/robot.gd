extends Node
## Joue tout seul, pour vérifier le jeu sans clavier. N'est jamais lancé en jouant normalement.
## Équilibrage : godot --headless --fixed-fps 60 --path . res://tests/robot.tscn -- combats 20 (ajouter le numéro d'un fichier de donnees/rencontres pour un seul combat, en partant de 0, puis un niveau pour essayer plus haut avec des monstres adaptés, puis la place de la classe à remplacer par le Chevalier mage)
## Parcours    : godot --headless --fixed-fps 60 --path . res://tests/robot.tscn -- parcours
## Images      : godot --path . res://tests/robot.tscn -- images /dossier/de/sortie (ajouter « sorts » pour voir aussi les sorts)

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
		Partie.reliques.clear()
		var r: Rencontre = load("res://donnees/rencontres/" + f)
		# Un joueur qui débute (40 % des coups évités), puis un joueur à l'aise (75 %).
		for adresse in [[0.15, 0.25], [0.4, 0.35]]:
			_parade = adresse[0]
			_esquive = adresse[1]
			var niveau := maxi(r.niveau_conseille, int(_args[3]) if _args.size() > 3 else 1)
			Partie.equipe = Partie.CLASSES.slice(0, 3)
			if _args.size() > 4 and int(_args[4]) < 3:
				Partie.equipe[int(_args[4])] = Partie.CLASSES[3]
			var gagnes := 0
			var duree := 0.0
			for i in nombre:
				var bilan: Array = await _un_combat(r, niveau)
				gagnes += int(bilan[0])
				duree += bilan[1]
			print("%s, niveau %d, %d %% des coups évités : %d %% gagnés, %d s hors réflexion" % [r.nom, niveau, roundi(100 * (_parade + _esquive)), 100 * gagnes / nombre, duree / nombre])


func _un_combat(r: Rencontre, niveau: int) -> Array:
	for x in Partie.CLASSES:
		Partie.progres[x] = {"niveau": niveau, "xp": 0}
	Partie.niveau_monstres = maxi(niveau, r.niveau_conseille)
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
	get_tree().change_scene_to_file(Partie.VILLAGE)
	await _attendre(0.5)
	_verifier("l'histoire commence", Zone.actuelle.interface.get_node("%Dialogue").visible)
	await _lire()
	await _marcher_vers(Vector3(-4, 0, 4))
	await _marcher_vers(Vector3(-5.2, 0, -3.6))
	Partie.pieces = 25
	await _touche(KEY_E)
	Zone.actuelle.interface._acheter("potion")
	Zone.actuelle.interface._acheter("potion")
	_verifier("la marchande vend une potion, pas deux", Partie.potions == 4 and Partie.pieces == 5)
	await _touche(KEY_ESCAPE)
	await _marcher_vers(Vector3(4, 0, -3.6))
	await _marcher_vers(Vector3(10, 0, -6.3))
	await _touche(KEY_E)
	await _attendre(1.0)
	_verifier("on entre à la taverne", Zone.actuelle.nom == "La taverne du Croissant")
	await _marcher_vers(Vector3(6, 0, -2.6))
	await _touche(KEY_E)
	_verifier("le tavernier parle", Zone.actuelle.interface.get_node("%Dialogue").visible)
	await _lire()
	await _marcher_vers(Vector3(0, 0, -4.8))
	await _touche(KEY_E)
	_verifier("le tableau s'ouvre", Zone.actuelle.interface.get_node("%Tableau").visible)
	await _touche(KEY_ESCAPE)
	await _choisir_equipe()
	await _marcher_vers(Vector3(0, 0, 6))
	await _touche(KEY_E)
	await _attendre(1.0)
	_verifier("on ressort devant la taverne", Zone.actuelle.nom == "La cité blanche" and Zone.actuelle.equipe.global_position.x > 9)
	for p in [Vector3(7, 0, -4.2), Vector3(4.2, 0, 3), Vector3(0, 0, 10), Vector3(0, 0, 21.5)]:
		await _marcher_vers(p)
	await _touche(KEY_E)
	await _attendre(1.0)
	_verifier("la carte du monde s'ouvre", get_tree().current_scene.name == "Carte")
	var ouverts := 0
	for l: Lieu in get_tree().current_scene.lieux:
		ouverts += int(get_tree().current_scene.ouvert(l))
	_verifier("deux lieux sont ouverts sur sept", ouverts == 2)
	await _touche(KEY_ENTER)
	await _attendre(1.0)
	_verifier("la carte mène à la prairie", Zone.actuelle.nom == "La prairie de JolieValée")
	await _lire()
	await _marcher_vers(Vector3(0, 0, 30))
	await _marcher_vers(Vector3(4.4, 0, 18))
	await _gagner("les Boulherbes", Vector3(4.4, 0, 18), "Boulherbes")
	for p in [Vector3(4, 0, 14), Vector3(-2, 0, 8), Vector3(-14.5, 0, 9.4)]:
		await _marcher_vers(p)
	await _touche(KEY_E)
	_verifier("le meunier parle", Zone.actuelle.interface.get_node("%Dialogue").visible)
	await _lire()
	for p in [Vector3(-2, 0, 8), Vector3(-4, 0, 3), Vector3(-4, 0, -10)]:
		await _marcher_vers(p)
	await _gagner("les guetteurs, après le pont", Vector3(-4, 0, -12), "Guet")
	for c in Partie.equipe:
		Partie.progres[c] = {"niveau": 4, "xp": 0}
	for p in [Vector3(3, 0, -16), Vector3(10, 0, -22), Vector3(8, 0, -30), Vector3(2, 0, -35)]:
		await _marcher_vers(p)
	await _gagner("le bras droit de Hak", Vector3(0.3, 0, -36.5), "BrasDroit")
	_verifier("la relique est trouvée", Partie.reliques.size() == 1)
	_verifier("le bras droit parle après sa défaite", Zone.actuelle.interface.get_node("%Dialogue").visible)
	await _lire()
	Partie.reliques.clear()
	Partie.charger()
	_verifier("la partie est sauvegardée", Partie.reliques.size() == 1 and Partie.vues.size() == 2)


func _choisir_equipe() -> void:
	await _marcher_vers(Vector3(-3.6, 0, -0.6))
	await _touche(KEY_E)
	var ecran := Zone.actuelle.get_node_or_null("ChoixEquipe") as ChoixEquipe
	_verifier("l'estrade ouvre le choix des classes", ecran != null)
	if ecran == null:
		return
	const CHEVALIER := "res://donnees/classes/chevalier_mage.tres"
	ecran.voir(CHEVALIER)
	ecran.get_node("%Places").get_child(0).pressed.emit()
	_verifier("le chevalier mage prend la place 1", Partie.equipe[0] == CHEVALIER and Partie.equipe.size() == 3)
	ecran.get_node("%Places").get_child(1).pressed.emit()
	_verifier("changer de place échange les deux classes", Partie.equipe[1] == CHEVALIER and Partie.equipe[0].ends_with("mage.tres") and Partie.equipe[0] != CHEVALIER)
	Partie.gagner_xp(Partie.xp_requise(1))
	_verifier("seule l'équipe gagne de l'expérience", Partie.niveau_de(CHEVALIER) == 2 and Partie.niveau_de("res://donnees/classes/guerrier.tres") == 1)
	for chemin in Partie.CLASSES:
		var c: Classe = load(chemin)
		var nombres := [1, 9, 10, 55, 99, 100].map(func(n: int) -> int: return c.sorts_appris(n).size())
		_verifier("%s : 3 sorts au départ, 13 au niveau 100" % c.nom, nombres == [3, 3, 4, 8, 12, 13] and Classe.niveau_du_sort(12) == 100)
	Partie.gagner_xp(10_000_000)
	_verifier("le niveau s'arrête à 100", Partie.niveau_de(CHEVALIER) == 100 and Partie.xp_de(CHEVALIER) == 0)
	Partie.equipe_changee.emit()
	await _attendre(0.1)
	_verifier("l'aura apparaît au niveau 100", Zone.actuelle.equipe.find_children("Aura", "", true, false).size() == 3)
	Partie.progres.clear()
	Partie.placer_classe(CHEVALIER, 0)
	await _touche(KEY_ESCAPE)
	Partie.equipe = Partie.CLASSES.slice(0, 3)
	Partie.placer_classe(CHEVALIER, 0)
	Partie.charger()
	_verifier("l'équipe est sauvegardée", Partie.equipe[0] == CHEVALIER)
	# Une partie d'avant les niveaux par classe : tout le monde garde le niveau de l'équipe.
	var f := FileAccess.open(Partie.sauvegarde, FileAccess.WRITE)
	f.store_string('{"version": 1, "niveau": 7, "xp": 12}')
	f.close()
	Partie.charger()
	_verifier("une ancienne sauvegarde est reprise", Partie.CLASSES.all(func(c: String) -> bool: return Partie.niveau_de(c) == 7 and Partie.xp_de(c) == 12))
	Partie.recommencer()
	Partie.placer_classe(CHEVALIER, 0)
	Partie.explications_vues = true
	Partie.vues[Partie.VILLAGE] = true


## Lit un dialogue jusqu'au bout.
func _lire() -> void:
	for i in 12:
		if not Zone.actuelle.interface.get_node("%Dialogue").visible:
			return
		await _touche(KEY_E)
	_verifier("le dialogue se termine", false)


func _gagner(qui: String, lieu: Vector3, noeud: String) -> void:
	await _attendre(1.0)
	var c := get_tree().current_scene as Combat
	_verifier("combat contre " + qui, c != null)
	if c == null:
		return
	_parade = 1.0
	var dernier := {}
	while not c.fini:
		await get_tree().process_frame
		_jouer(c, dernier)
	_verifier("combat gagné, avec des parades au clavier", c.stats.parades > 0 and not c.vivants(true).is_empty())
	await _attendre(3.0)
	await _touche(KEY_ENTER)
	await _attendre(1.0)
	_verifier("retour au même endroit, monstres partis", Zone.actuelle.equipe.global_position.distance_to(lieu) < 5 and Zone.actuelle.find_child(noeud) == null)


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
	if _args.size() > 2 and _args[2] == "sorts":
		await _images_sorts(dossier)
		return
	for vue: Array in [["cite_blanche", "zones/cite_blanche", [Vector3(0, 0, 15), 0.0], [Vector3(-3, 0, 5), 0.7], [Vector3(3, 0, 8), -0.7], [Vector3(2, 0, -8), 3.1]],
			["taverne", "taverne", [Vector3(0, 0, 1.5), 0.0], [Vector3(-3.4, 0, 0.6), 0.75]],
			["prairie", "zones/jolievalee", [Vector3(0, 0, 36), 0.0], [Vector3(-10, 0, 9), 1.1], [Vector3(17, 0, 10), -1.0], [Vector3(-4, 0, 3), 0.0], [Vector3(7, 0, -28), 0.5]],
			["foret", "zones/foret", [Vector3(0, 0, 27), 0.0]]]:
		Partie.vues["res://scenes/%s.tscn" % vue[1]] = true
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % vue[1])
		await _attendre(0.3)
		for i in range(2, vue.size()):
			Zone.actuelle.equipe.placer(vue[i][0], vue[i][1])
			await _attendre(0.2)
			await _photo(dossier, "%s_%d" % [vue[0], i - 1])
	get_tree().change_scene_to_file(Partie.VILLAGE)
	await _attendre(0.3)
	# Le village vu de haut, comme sur le dessin.
	var vue := Camera3D.new()
	Zone.actuelle.add_child(vue)
	vue.look_at_from_position(Vector3(0, 6.5, 20), Vector3(0, 3.2, -8))
	vue.current = true
	Zone.actuelle.interface.hide()
	await _attendre(0.2)
	await _photo(dossier, "village")
	Zone.actuelle.interface.show()
	Zone.actuelle.interface.boutique("La marchande", "Regarde, tout est frais !", 20, 60)
	await _photo(dossier, "boutique")
	get_tree().change_scene_to_file(Partie.TAVERNE)
	await _attendre(0.3)
	Zone.actuelle.interface.tableau(Zone.actuelle.get_node("Meubles/TableauQuetes").rencontres)
	await _photo(dossier, "tableau")
	Zone.actuelle.interface._fermer_tableau()
	var ecran: ChoixEquipe = load("res://scenes/choix_equipe.tscn").instantiate()
	Zone.actuelle.add_child(ecran)
	await _attendre(0.3)
	await _photo(dossier, "choix_equipe")
	Partie.placer_classe(Partie.CLASSES[3], 0)
	ecran._essayer(true)
	await _attendre(0.5)
	await _photo(dossier, "choix_equipe_100")
	ecran.fermer()
	Zone.actuelle.equipe.placer(Vector3(0, 0, 3), 0.0)
	await _attendre(0.5)
	await _photo(dossier, "aura")
	Partie.recommencer()
	get_tree().change_scene_to_file("res://scenes/carte.tscn")
	await _attendre(0.3)
	await _photo(dossier, "carte")
	Partie.rencontre = load("res://donnees/rencontres/prairie_4_bras_droit.tres")
	get_tree().change_scene_to_file(Partie.COMBAT)
	await _attendre(1.0)
	await _photo(dossier, "combat_prairie")


## Un sort de chaque sorte, pris en plein effet, avec une équipe au niveau 100.
func _images_sorts(dossier: String) -> void:
	Partie.placer_classe(Partie.CLASSES[3], 0)
	Partie.essai = true
	Partie.niveau_monstres = 100
	Partie.rencontre = load("res://donnees/rencontres/5_gardien_en_colere.tres")
	get_tree().change_scene_to_file(Partie.COMBAT)
	await _attendre(0.5)
	var c: Combat = get_tree().current_scene
	c.set_process_input(false)
	await _attendre(1.0)
	for essai in [["brise_garde", 0, 0.75], ["tourbillon", 0, 0.6], ["croix_ecarlate", 0, 1.0], ["boule_de_feu", 1, 0.55], ["givre", 1, 0.55], ["foudre", 1, 0.65], ["neant", 1, 1.0], ["siphon", 1, 0.55], ["double_tir", 2, 0.4], ["pluie_de_fleches", 2, 0.85], ["baume", 2, 0.6], ["rempart", 0, 0.25],
			["jet_de_sable", 0, 0.55], ["pics_de_gres", 0, 0.65], ["vague_de_sable", 0, 0.65], ["tempete_de_sable", 0, 0.9], ["jugement_des_dunes", 0, 1.3],
			["rayon_astral", 1, 0.65], ["pluie_de_meteores", 1, 0.85], ["blizzard", 1, 0.9], ["salve", 2, 0.75], ["bastion", 0, 0.35]]:
		while not c.attend_choix:
			await get_tree().process_frame
			_jouer(c, {}) if not c.coup.is_empty() else null
		c.attend_choix = false
		c.interface.get_node("%Menu").hide()
		for m in c.unites:
			m.pv = m.pv_max
			m.protege = false
			m.perso.garde = false
			m.etats.clear()
		var s: Sort = load("res://donnees/sorts/%s.tres" % essai[0])
		var l := c.cibles(s)
		c._executer(c.unites[essai[1]], s, l[0] if l else null)
		await _attendre(essai[2])
		await _photo(dossier, "sort_" + essai[0])
		await _attendre(1.6)
		c.attend_choix = true
	c.unites[0].pa = 5
	c.interface.demander(c.unites[0])
	await _photo(dossier, "menu_100")
	c.interface._prendre(c.unites[0].sorts[0])
	await _photo(dossier, "cible")
	c.interface.expliquer_defense()
	await _photo(dossier, "explication")


func _attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _photo(dossier: String, nom: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
