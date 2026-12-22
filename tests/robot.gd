extends Node
## Joue des combats tout seul, sans écran, pour vérifier que rien ne bloque et que la difficulté monte bien.
## godot --headless res://tests/robot.tscn -- <niveau d'adresse de 0 à 1> <étape>[,<étape>…] [répétitions] [classe,classe,classe] [runes par héros,rang]
## Les étapes 101 à 107 sont les dragons.
## godot --headless res://tests/robot.tscn -- 1 entrainement   vérifie le combat pour essayer les sorts.
## godot --headless res://tests/robot.tscn -- <adresse> essai   combat d'essai contre Ignis, sans effet sur la partie.
## godot --headless res://tests/robot.tscn -- <adresse> aventure   enchaîne les 100 étapes depuis le niveau 1.

var adresse := 0.6
## Objets runiques donnés à chaque héros, et leur rang.
var runes := 0
var runes_rang := 1
var combat: Combat
var _vu := {}
var _de := RandomNumberGenerator.new()


func _ready() -> void:
	_jouer.call_deferred()


func _jouer() -> void:
	var a := OS.get_cmdline_user_args()
	Partie.sauvegarde = "user://robot.json"
	Partie.recommencer()
	Partie.explications_vues = true
	if a.size() > 3:
		Partie.equipe.assign(a[3].split(","))
	if a.size() > 4:
		runes = int(a[4].split(",")[0])
		runes_rang = int(a[4].split(",")[1])
	get_tree().current_scene = null
	Combat.vitesse_jeu = 14.0
	adresse = float(a[0]) if a else 0.6
	if a.size() > 1 and a[1] == "aventure":
		await _aventure()
	elif a.size() > 1 and a[1] == "essai":
		var avant := JSON.stringify(Partie.progres) + str(Partie.sac.size(), Partie.etape, Partie.etape_max)
		for i in 3:
			await _combattre(107, true)
			print("essai contre Ignis : gagné %s, %d tours, forme finale %s, partie intacte %s" % [combat.gagne, combat.tours, combat.unites[-1].nom, avant == JSON.stringify(Partie.progres) + str(Partie.sac.size(), Partie.etape, Partie.etape_max)])
			combat.free()
	elif a.size() > 1 and a[1] == "entrainement":
		await _entrainement()
	else:
		for n in a[1].split(",") if a.size() > 1 else ["1"]:
			var gagnes := 0
			var tours := 0
			var restes := 0.0
			var fois := int(a[2]) if a.size() > 2 else 1
			for i in fois:
				_equiper_pour(Partie.niveau_etape(int(n)))
				await _combattre(int(n))
				gagnes += int(combat.gagne)
				tours += combat.tours
				restes += _vie()
				combat.free()
			print("étape %s : %d/%d gagnés, %.0f tours, %.0f %% de vie restante" % [n, gagnes, fois, float(tours) / fois, 100 * restes / fois])
	Engine.time_scale = 1.0
	print("FINI")
	get_tree().quit()


func _aventure() -> void:
	var defaites := 0
	while true:
		var n := Partie.etape_max
		await _combattre(n)
		var g := combat.gagne
		combat.free()
		if g:
			if n % 10 == 0 or n == Partie.zone_de(n).fin:
				print("étape %d gagnée, niveaux %s, %d défaites, %d objets" % [n, Partie.equipe.map(Partie.niveau_de), defaites, Partie.sac.size()])
			_meilleurs_objets()
			if n == Partie.DERNIERE_ETAPE:
				return
		else:
			defaites += 1
			if defaites > 80:
				print("ÉCHEC : trop de défaites à l'étape %d, niveaux %s" % [n, Partie.equipe.map(Partie.niveau_de)])
				return
			# Une étape plus facile pour reprendre des forces.
			await _combattre(maxi(1, n - 2))
			combat.free()
			_meilleurs_objets()


## Met l'équipe au niveau de l'étape, avec des objets rares trouvés un peu avant.
func _equiper_pour(n: int) -> void:
	Partie.sac.clear()
	for c in Partie.equipe:
		Partie.progres[c] = {"niveau": n, "xp": 0}
		if n > 2:
			for p in Partie.CASES:
				Partie.sac.append({"id": 0, "modele": "de_givre", "piece": "anneau" if p.begins_with("anneau") else p, "rarete": 1, "niveau": maxi(1, n - 5), "porteur": c, "case": p})
			# Les objets runiques qu'on a eu le temps de gagner : un par dragon déjà battu.
			for k in runes:
				var o := Partie.ajouter_rune(Partie.RUNES.keys()[k % 6], maxi(1, runes_rang))
				o.porteur = c
				o.case = Partie.CASES_RUNES[k]


func _meilleurs_objets() -> void:
	for c in Partie.equipe:
		Partie.equiper_au_mieux(c)


func _vie() -> float:
	var v := 0.0
	for u in combat.unites:
		if u.heros:
			v += float(u.pv) / u.pv_max / 3.0
	return v


func _combattre(n: int, essai := false) -> void:
	if essai:
		Reseau.preparer_essai(n)
	else:
		Partie.etape = n
		Reseau.preparer_solo(n)
	combat = load("res://scenes/combat.tscn").instantiate()
	add_child(combat)
	Engine.time_scale = Combat.vitesse_jeu
	while not combat.fini:
		await get_tree().process_frame
		if combat.attend_choix:
			var c := _choisir(combat.actif)
			combat.choisir(c[0], c[1])
		elif combat.coup and not combat.coup.fait and combat.coup.defense == "" and combat.coup.impact - combat.horloge < 0.25:
			var k := "%d_%f" % [combat._numero, combat.coup.impact]
			if not _vu.has(k):
				_vu[k] = true
				# Le robot décide directement du résultat : le temps accéléré rend l'appui trop imprécis.
				if _de.randf() < adresse:
					combat.coup.defense = "parade" if _de.randf() < 0.3 else "esquive"


func _choisir(u: Combattant) -> Array:
	var heros := combat.vivants(true)
	heros.sort_custom(func(a: Combattant, b: Combattant) -> bool: return float(a.pv) / a.pv_max < float(b.pv) / b.pv_max)
	var faible := heros[0]
	if combat.vivants(true).size() < 3 and combat.utilisable(u, combat.plume):
		return [combat.plume, combat.cibles(combat.plume)[0]]
	var monstres := combat.vivants(false)
	monstres.sort_custom(func(a: Combattant, b: Combattant) -> bool: return a.pv < b.pv)
	var meilleur := [null, null]
	var score := 0.0
	for s in combat.actions(u):
		if not combat.utilisable(u, s) or s.objet == "plume":
			continue
		var v := 0.0
		var t: Combattant = null
		if s.degats:
			v = float(s.degats) * (monstres.size() * 0.9 if s.cible == Sort.Cible.TOUS_LES_ENNEMIS else 1.0) / s.pa * _de.randf_range(0.8, 1.2)
			t = monstres[0] if s.cible == Sort.Cible.ENNEMI else null
		elif s.soin and float(faible.pv) / faible.pv_max < 0.45:
			v = 20.0
			t = faible if s.cible == Sort.Cible.ALLIE else null
		if v > score:
			score = v
			meilleur = [s, t]
	return meilleur


## Quarante tours d'entraînement avec toutes les classes : personne ne tombe, chaque sort part, la partie ne change pas.
func _entrainement() -> void:
	Partie.equipe.assign(["roi_des_cartes", "mage", "chevalier_mage"])
	Reseau.preparer_entrainement()
	combat = load("res://scenes/combat.tscn").instantiate()
	add_child(combat)
	Engine.time_scale = 14.0
	var lances := {}
	while combat.tours < 60 and not combat.fini:
		await get_tree().process_frame
		if combat.attend_choix:
			var u := combat.actif
			var restants := u.sorts.filter(func(s: Sort) -> bool: return combat.utilisable(u, s) and not lances.has(s))
			var s: Sort = restants[0] if restants else null
			if s:
				lances[s] = true
			combat.choisir(s, combat.cibles(s)[0] if s and s.cible in [Sort.Cible.ENNEMI, Sort.Cible.ALLIE] else null)
	print("entraînement : %d sorts lancés sur 39, debout %d et %d, fini %s, niveau du Mage %d" % [lances.size(), combat.vivants(true).size(), combat.vivants(false).size(), combat.fini, Partie.niveau_de("mage")])
