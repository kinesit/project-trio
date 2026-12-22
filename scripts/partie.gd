extends Node
## La partie en cours : niveau, objets, progression, sauvegarde et changements de lieu.
## Accessible partout sous le nom « Partie ».

## L'équipe ou les niveaux affichés ont changé.
signal equipe_changee

## Le robot de test utilise un autre fichier, pour ne pas toucher à la vraie partie.
var sauvegarde := "user://partie.json"
const TAVERNE := "res://scenes/taverne.tscn"
const VILLAGE := "res://scenes/zones/cite_blanche.tscn"
const COMBAT := "res://scenes/combat.tscn"
const NIVEAU_MAX := 100
const CLASSES: Array[String] = ["res://donnees/classes/guerrier.tres", "res://donnees/classes/mage.tres", "res://donnees/classes/rodeuse.tres", "res://donnees/classes/chevalier_mage.tres"]

## Fichiers des trois classes de l'équipe. La première mène la marche.
var equipe: Array[String] = CLASSES.slice(0, 3)
## Fichier d'une classe -> {"niveau", "xp"}. Chaque classe progresse à part.
var progres := {}
## Mode essai : toutes les classes au niveau maximum, sans gagner d'expérience. Pas sauvegardé.
var essai := false
## Combats du tableau : vrai pour des monstres au niveau de l'équipe.
var monstres_a_niveau := false
var potions := 3
var plumes := 1
## Pièces d'or.
var pieces := 0
## Fichiers des reliques trouvées.
var reliques := {}
## Histoires déjà racontées en arrivant dans une zone.
var vues := {}
## Rencontres déjà gagnées et coffres déjà ouverts (conservés dans la sauvegarde).
var gagnees := {}
var coffres := {}
## Groupes de monstres battus depuis le dernier passage à la taverne.
var battus := {}

var rencontre: Rencontre
## Niveau des monstres du combat : celui conseillé par la rencontre, ou celui de l'équipe.
var niveau_monstres := 1
var explications_vues := false
## Nom du point d'arrivée dans la prochaine zone, ou "" pour le départ normal.
var arrivee := ""
## Dialogue à montrer au retour d'un combat : [orateur, texte].
var dialogue_en_attente := []
var _groupe := ""
var _retour := {}
var _voile: ColorRect
var _occupe := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var couche := CanvasLayer.new()
	couche.layer = 50
	_voile = ColorRect.new()
	_voile.color = Color(0.09, 0.04, 0.13, 0.0)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	couche.add_child(_voile)
	add_child(couche)
	charger()


## Les trois classes de l'équipe.
func classes() -> Array[Classe]:
	var l: Array[Classe] = []
	for c in equipe:
		l.append(load(c))
	return l


func niveau_de(classe: String) -> int:
	return NIVEAU_MAX if essai else int(progres.get(classe, {}).get("niveau", 1))


func xp_de(classe: String) -> int:
	return int(progres.get(classe, {}).get("xp", 0))


## Niveau moyen de l'équipe, arrondi.
func niveau_equipe() -> int:
	var somme := 0.0
	for c in equipe:
		somme += niveau_de(c)
	return roundi(somme / equipe.size())


## Force d'un héros à un niveau : +10 % par niveau. Sert aussi à adapter les monstres.
static func force(niveau: int) -> float:
	return 1.0 + 0.1 * (niveau - 1)


## Met une classe à une place de l'équipe. Si elle y est déjà ailleurs, les deux places s'échangent.
func placer_classe(classe: String, place: int) -> void:
	var avant := equipe.find(classe)
	if avant >= 0:
		equipe[avant] = equipe[place]
	equipe[place] = classe
	sauver()
	equipe_changee.emit()


## Dégâts et soins d'un héros : son niveau, plus le pouvoir des reliques.
func puissance(niveau: int) -> float:
	var p := force(niveau)
	for r: String in reliques:
		p += load(r).bonus_puissance
	return p


## Multiplie les points de vie d'un héros : niveau et reliques.
func vigueur(niveau: int) -> float:
	var p := force(niveau)
	for r: String in reliques:
		p += load(r).bonus_pv
	return p


## Expérience à gagner pour passer au niveau suivant.
static func xp_requise(niveau: int) -> int:
	return 40 + 30 * niveau


## Donne de l'expérience aux trois classes de l'équipe. Renvoie une phrase par niveau gagné ou sort appris.
func gagner_xp(x: int) -> Array[String]:
	var nouvelles: Array[String] = []
	if essai:
		return nouvelles
	for chemin in equipe:
		var c: Classe = load(chemin)
		var avant := niveau_de(chemin)
		var niveau := avant
		var xp := xp_de(chemin) + x
		while niveau < NIVEAU_MAX and xp >= xp_requise(niveau):
			xp -= xp_requise(niveau)
			niveau += 1
		progres[chemin] = {"niveau": niveau, "xp": 0 if niveau == NIVEAU_MAX else xp}
		if niveau == avant:
			continue
		var texte := "%s : niveau %d" % [c.nom, niveau]
		for s in c.sorts_appris(niveau).slice(c.sorts_appris(avant).size()):
			texte += ", nouveau sort « %s »" % s.nom
		nouvelles.append(texte)
	return nouvelles


# ---------- Changements de lieu ----------

func aller(scene: String, point := "") -> void:
	arrivee = point
	_retour = {}
	if scene in [TAVERNE, VILLAGE]:
		battus.clear()
	if scene == TAVERNE:
		potions = maxi(potions, 3)
		plumes = maxi(plumes, 1)
	sauver()
	_changer(scene)


## Lance un combat. « groupe » identifie les monstres de la zone à faire disparaître en cas de victoire.
## « adapter » met les monstres au niveau de l'équipe, et l'expérience avec.
func lancer_combat(r: Rencontre, groupe := "", adapter := false) -> void:
	if _occupe:
		return
	rencontre = r
	niveau_monstres = maxi(r.niveau_conseille, niveau_equipe()) if adapter else r.niveau_conseille
	_groupe = groupe
	var equipe := get_tree().get_first_node_in_group("equipe") as Node3D
	_retour = {"scene": get_tree().current_scene.scene_file_path}
	if equipe:
		_retour.position = equipe.global_position
		_retour.angle = equipe.angle_camera
	_changer(COMBAT)


func finir_combat(victoire: bool) -> void:
	if victoire:
		if rencontre.dialogue and not gagnees.has(rencontre.resource_path) and _groupe:
			dialogue_en_attente = [rencontre.orateur, rencontre.dialogue]
		gagnees[rencontre.resource_path] = true
		if _groupe:
			battus[_groupe] = true
	elif _groupe:
		aller(TAVERNE)
		return
	sauver()
	_changer(_retour.get("scene", TAVERNE))


## Position à reprendre après un combat ({} si on entre normalement dans la zone).
func reprendre() -> Dictionary:
	var r := _retour
	_retour = {}
	return r if r.has("position") else {}


func _changer(scene: String) -> void:
	if _occupe:
		return
	_occupe = true
	var t := create_tween()
	t.tween_property(_voile, "color:a", 1.0, 0.25)
	await t.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_occupe = false
	create_tween().tween_property(_voile, "color:a", 0.0, 0.35)


# ---------- Sauvegarde ----------

func sauver() -> void:
	var f := FileAccess.open(sauvegarde, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": 2, "equipe": equipe, "progres": progres, "monstres_a_niveau": monstres_a_niveau, "potions": potions, "plumes": plumes, "pieces": pieces,
			"reliques": reliques.keys(), "vues": vues.keys(),
			"gagnees": gagnees.keys(), "coffres": coffres.keys(), "explications": explications_vues}))


func charger() -> void:
	if not FileAccess.file_exists(sauvegarde):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(sauvegarde))
	if d is not Dictionary or d.get("version") not in [1.0, 2.0]:
		return
	progres.clear()
	var anciens: Dictionary = d.get("progres", {})
	for c in CLASSES:
		# Avant la version 2, toute l'équipe partageait le même niveau.
		var p: Dictionary = anciens.get(c, {}) if d.version == 2 else d
		progres[c] = {"niveau": clampi(int(p.get("niveau", 1)), 1, NIVEAU_MAX), "xp": maxi(int(p.get("xp", 0)), 0)}
	var choisie: Array[String] = []
	for c in d.get("equipe", []):
		if c in CLASSES and c not in choisie:
			choisie.append(c)
	equipe = choisie if choisie.size() == 3 else CLASSES.slice(0, 3)
	monstres_a_niveau = d.get("monstres_a_niveau", false)
	potions = maxi(int(d.get("potions", 3)), 0)
	plumes = maxi(int(d.get("plumes", 1)), 0)
	pieces = maxi(int(d.get("pieces", 0)), 0)
	for r in d.get("reliques", []):
		if ResourceLoader.exists(r):
			reliques[r] = true
	for v in d.get("vues", []):
		vues[v] = true
	explications_vues = d.get("explications", false)
	for g in d.get("gagnees", []):
		gagnees[g] = true
	for c in d.get("coffres", []):
		coffres[c] = true


func recommencer() -> void:
	equipe = CLASSES.slice(0, 3)
	progres.clear()
	essai = false
	monstres_a_niveau = false
	potions = 3
	plumes = 1
	pieces = 0
	reliques.clear()
	vues.clear()
	dialogue_en_attente = []
	gagnees.clear()
	coffres.clear()
	battus.clear()
	explications_vues = false
	sauver()
	equipe_changee.emit()
