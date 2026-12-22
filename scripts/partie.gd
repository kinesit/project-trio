extends Node
## La partie en cours : niveau, objets, progression, sauvegarde et changements de lieu.
## Accessible partout sous le nom « Partie ».

## Le robot de test utilise un autre fichier, pour ne pas toucher à la vraie partie.
var sauvegarde := "user://partie.json"
const TAVERNE := "res://scenes/taverne.tscn"
const VILLAGE := "res://scenes/zones/cite_blanche.tscn"
const COMBAT := "res://scenes/combat.tscn"
const NIVEAU_MAX := 10
const CLASSES: Array[String] = ["res://donnees/classes/guerrier.tres", "res://donnees/classes/mage.tres", "res://donnees/classes/rodeuse.tres"]

var niveau := 1
var xp := 0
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


func classes() -> Array[Classe]:
	var l: Array[Classe] = []
	for c in CLASSES:
		l.append(load(c))
	return l


## Dégâts et soins des héros : +10 % par niveau, plus le pouvoir des reliques.
func puissance() -> float:
	var p := 1.0 + 0.1 * (niveau - 1)
	for r: String in reliques:
		p += load(r).bonus_puissance
	return p


## Multiplie les points de vie des héros : niveau et reliques.
func vigueur() -> float:
	var p := 1.0 + 0.1 * (niveau - 1)
	for r: String in reliques:
		p += load(r).bonus_pv
	return p


func xp_requise() -> int:
	return 40 + 30 * niveau


## Ajoute de l'expérience et renvoie le nombre de niveaux gagnés.
func gagner_xp(x: int) -> int:
	var avant := niveau
	xp += x
	while niveau < NIVEAU_MAX and xp >= xp_requise():
		xp -= xp_requise()
		niveau += 1
	if niveau == NIVEAU_MAX:
		xp = 0
	return niveau - avant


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
func lancer_combat(r: Rencontre, groupe := "") -> void:
	if _occupe:
		return
	rencontre = r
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
		f.store_string(JSON.stringify({"version": 1, "niveau": niveau, "xp": xp, "potions": potions, "plumes": plumes, "pieces": pieces,
			"reliques": reliques.keys(), "vues": vues.keys(),
			"gagnees": gagnees.keys(), "coffres": coffres.keys(), "explications": explications_vues}))


func charger() -> void:
	if not FileAccess.file_exists(sauvegarde):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(sauvegarde))
	if d is not Dictionary or d.get("version") != 1:
		return
	niveau = clampi(int(d.get("niveau", 1)), 1, NIVEAU_MAX)
	xp = maxi(int(d.get("xp", 0)), 0)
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
	niveau = 1
	xp = 0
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
