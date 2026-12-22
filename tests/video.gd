extends "res://tests/robot.gd"
## Filme un combat avec des sorts choisis d'avance :
## « -- roi » filme les sorts du Roi des Cartes.
## godot --write-movie film.avi --fixed-fps 30 res://tests/video.tscn

const SCENARIO := {"guerrier": ["brise_garde", "lame_du_dragon"], "mage": ["foudre", "pluie_de_meteores"], "chevalier_mage": ["double_croissant", "tempete_de_sable"],
	"roi_des_cartes": ["brelan", "pluie_de_cartes", "main_volee", "joker", "quitte_ou_double", "as_de_coeur", "carre_d_as", "quinte_flush_royale"]}
var _faits := {}


func _jouer() -> void:
	Partie.sauvegarde = "user://video.json"
	Partie.recommencer()
	Partie.explications_vues = true
	var roi := "roi" in OS.get_cmdline_user_args()
	if roi:
		Partie.equipe = ["guerrier", "mage", "roi_des_cartes"]
	seed(11)
	_de.seed = 3
	_equiper_pour(56)
	Partie.sac.clear()
	for c in Partie.equipe:
		Partie.progres[c] = {"niveau": 99, "xp": 0}
	adresse = 1.0
	Combat.vitesse_jeu = 1.0
	Partie.etape = 56
	# Un boss de l'étape 56 qui tient quelques tours face à une équipe de haut niveau.
	Partie.zone_de(56).boss = Partie.zone_de(56).boss.duplicate()
	Partie.zone_de(56).boss.pv = 2500 if roi else 900
	Reseau.preparer_solo(56)
	Reseau.combat.graine = 4
	combat = load("res://scenes/combat.tscn").instantiate()
	add_child(combat)
	for u in combat.unites:
		# Seuls les héros jouent dans la vidéo.
		if roi:
			u.prochain = 1.0 if u.classe == "roi_des_cartes" else 100000.0
			continue
		u.prochain = {"mage": 1.0, "chevalier_mage": 2.0, "guerrier": 3.0}.get(u.classe, 100000.0)
	var total := 0
	while not combat.fini and total < (8 if roi else 6) and combat.horloge < 45.0:
		await get_tree().process_frame
		if combat.attend_choix:
			await get_tree().create_timer(0.2).timeout
			var u := combat.actif
			var i: int = _faits.get(u.classe, 0)
			_faits[u.classe] = i + 1
			var s: Sort = load("res://donnees/sorts/%s.tres" % SCENARIO[u.classe][i % SCENARIO[u.classe].size()])
			var prevu := u.pa >= 5 and u.classe in SCENARIO
			combat.choisir(s if prevu else null, combat.vivants(false)[0] if prevu and s.cible == Sort.Cible.ENNEMI else null)
			total += int(prevu)
			if not prevu:
				_faits[u.classe] = i
		elif combat.coup and not combat.coup.fait and combat.coup.defense == "" and combat.coup.impact - combat.horloge < 0.04:
			combat.defendre("parade")
	await get_tree().create_timer(3.2).timeout
	get_tree().quit()
