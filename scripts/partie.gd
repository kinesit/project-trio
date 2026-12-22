extends Node
## La partie en cours : équipe, niveaux, objets, étapes gagnées et sauvegarde.
## Accessible partout sous le nom « Partie ».

const NIVEAU_MAX := 100
const DERNIERE_ETAPE := 100
const SAC_MAX := 60
const PIECES: Array[String] = ["arme", "cape", "tenue"]
const RARETES: Array[String] = ["commun", "rare", "épique", "légendaire"]
const COULEURS_RARETE: Array[Color] = [Color("cfc8d6"), Color("6ab8ff"), Color("c68aff"), Color("ffb84a")]
## Bonus d'un objet au niveau 1, selon sa rareté. L'arme augmente les dégâts et soins, la tenue les PV, la cape la vitesse.
const BONUS := {"arme": [0.08, 0.13, 0.19, 0.27], "tenue": [0.08, 0.13, 0.19, 0.27], "cape": [0.04, 0.07, 0.10, 0.14]}

## Le robot de test utilise un autre fichier, pour ne pas toucher à la vraie partie.
var sauvegarde := "user://partie_2d.json"
## Classes de l'équipe, dans l'ordre choisi.
var equipe: Array[String] = ["guerrier", "mage", "chevalier_mage"]
## Classe -> {"niveau", "xp"}. Chaque classe progresse à part.
var progres := {}
## Objets : {"id", "modele", "piece", "rarete", "niveau", "porteur"}. « porteur » est une classe, ou "".
var sac: Array[Dictionary] = []
## La plus haute étape ouverte.
var etape_max := 1
## L'étape choisie.
var etape := 1
var explications_vues := false
var dernier_jete := {}
## Onglet que l'écran d'aventure ouvre en arrivant : 0 = étapes, 1 = inventaire, 2 = sorts.
var onglet := 0
## Héros montré en premier dans l'inventaire et les sorts.
var heros_choisi := 0
var _prochain_id := 1
var _zones: Array[Zone] = []
var _classes := {}
var _voile: ColorRect
var _occupe := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in ResourceLoader.list_directory("res://donnees/zones"):
		_zones.append(load("res://donnees/zones/" + f))
	_zones.sort_custom(func(a: Zone, b: Zone) -> bool: return a.debut < b.debut)
	for id in ["guerrier", "mage", "chevalier_mage", "roi_des_cartes", "rodeuse"]:
		_classes[id] = load("res://donnees/classes/%s.tres" % id)
	var couche := CanvasLayer.new()
	couche.layer = 50
	_voile = ColorRect.new()
	_voile.color = Color(Style.NUIT, 0)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	couche.add_child(_voile)
	add_child(couche)
	charger()


## F11 : plein écran.
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_F11:
		var plein := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if plein else DisplayServer.WINDOW_MODE_FULLSCREEN)


# ---------- Classes et niveaux ----------

func classe(id: String) -> Classe:
	return _classes[id]


func toutes_les_classes() -> Array:
	return _classes.keys()


func niveau_de(id: String) -> int:
	return int(progres.get(id, {}).get("niveau", 1))


func xp_de(id: String) -> int:
	return int(progres.get(id, {}).get("xp", 0))


## Force à un niveau : +10 % par niveau. Sert aux héros et aux monstres.
static func force(niveau: int) -> float:
	return 1.0 + 0.1 * (niveau - 1)


## Expérience à gagner pour passer au niveau suivant.
static func xp_requise(niveau: int) -> int:
	return 40 + 30 * niveau


## Expérience donnée par une étape : à peu près un niveau pour une équipe du même niveau.
static func xp_etape(n: int, boss: bool) -> int:
	return roundi(xp_requise(n) * (1.6 if boss else 1.05))


## Donne de l'expérience à une classe. Renvoie {"avant", "niveau", "sorts"}.
func gagner_xp(id: String, x: int) -> Dictionary:
	var avant := niveau_de(id)
	var niveau := avant
	var xp := xp_de(id) + x
	while niveau < NIVEAU_MAX and xp >= xp_requise(niveau):
		xp -= xp_requise(niveau)
		niveau += 1
	progres[id] = {"niveau": niveau, "xp": 0 if niveau == NIVEAU_MAX else xp}
	var c := classe(id)
	return {"avant": avant, "niveau": niveau, "sorts": c.sorts_appris(niveau).slice(c.sorts_appris(avant).size())}


# ---------- Étapes ----------

func zones() -> Array[Zone]:
	return _zones


func zone_de(n: int) -> Zone:
	for z in _zones:
		if n <= z.fin:
			return z
	return _zones[-1]


## Les monstres d'une étape. Toujours les mêmes pour une étape donnée.
func monstres_de(n: int) -> Array[Monstre]:
	var z := zone_de(n)
	var l: Array[Monstre] = []
	var place := n - z.debut
	if n == z.fin:
		l.append(z.boss)
		return l
	var nombre := 1 if n == 1 else (2 if place < 5 or n < 8 else 2 + place % 2)
	for i in nombre:
		l.append(z.monstres[(place + i) % z.monstres.size()])
	return l


## Combien les monstres d'une étape sont plus costauds qu'à l'étape 1. Suit les niveaux, les nouveaux sorts et les objets des héros.
static func force_pv(n: int) -> float:
	return force(n) * (1.15 + 1.35 * minf(n / 90.0, 1.0)) * (0.7 if n < 4 else 1.0)


static func force_degats(n: int) -> float:
	return force(n) * (1.45 + 0.8 * minf(n / 40.0, 1.0)) * (0.7 if n < 4 else 1.0)


# ---------- Objets ----------

func modele_objet(o: Dictionary) -> ModeleObjet:
	return load("res://donnees/modeles/%s.tres" % o.modele)


func nom_objet(o: Dictionary, pour := "") -> String:
	var c: String = pour if pour else o.porteur
	var base := "Écharpe"
	if o.piece != "cape":
		base = classe(c).get(o.piece) if c else ("Arme" if o.piece == "arme" else "Tenue")
	return "%s %s" % [base, modele_objet(o).nom]


## Ce qu'apporte un objet à un héros de ce niveau : 0.12 = +12 %. Un objet trop vieux perd de sa valeur.
func bonus(o: Dictionary, niveau: int) -> float:
	return BONUS[o.piece][int(o.rarete)] * minf(1.0, force(int(o.niveau)) / force(niveau))


func texte_bonus(o: Dictionary, niveau: int) -> String:
	return "+%d %% %s" % [maxi(1, roundi(bonus(o, niveau) * 100)), {"arme": "dégâts et soins", "tenue": "points de vie", "cape": "vitesse"}[o.piece]]


## Ce que porte une classe : pièce -> objet.
func porte(id: String) -> Dictionary:
	var d := {}
	for o in sac:
		if o.porteur == id:
			d[o.piece] = o
	return d


func bonus_de(id: String, piece: String) -> float:
	var o = porte(id).get(piece)
	return bonus(o, niveau_de(id)) if o else 0.0


func equiper(o: Dictionary, id: String) -> void:
	var ancien = porte(id).get(o.piece)
	if ancien:
		ancien.porteur = ""
	if ancien != o:
		o.porteur = id
	sauver()


## Tire un objet au sort pour une étape gagnée. Si le sac déborde, l'objet jeté est noté dans « dernier_jete ».
func tirer_objet(n: int, boss: bool) -> Dictionary:
	var z := zone_de(n)
	var poids := [0.0, 0.55, 0.33, 0.12] if boss else [0.56, 0.30, 0.11, 0.03]
	var r := randf()
	var rarete := 0
	while rarete < 3 and r >= poids[rarete]:
		r -= poids[rarete]
		rarete += 1
	dernier_jete = {}
	var o := {"id": _prochain_id, "modele": z.objets.pick_random().resource_path.get_file().get_basename(),
		"piece": PIECES.pick_random(), "rarete": rarete, "niveau": n, "porteur": ""}
	_prochain_id += 1
	sac.append(o)
	# Sac plein : l'objet libre le plus faible disparaît.
	if sac.size() > SAC_MAX:
		var libres := sac.filter(func(x: Dictionary) -> bool: return x.porteur == "" and x != o)
		libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bonus(a, NIVEAU_MAX) < bonus(b, NIVEAU_MAX))
		if libres:
			dernier_jete = libres[0]
			sac.erase(libres[0])
	return o


## Tout ce qu'il faut pour jouer un héros en combat. S'envoie tel quel aux autres joueurs.
func fiche(id: String) -> Dictionary:
	var objets := []
	for o: Dictionary in porte(id).values():
		objets.append({"modele": o.modele, "piece": o.piece, "rarete": int(o.rarete)})
	return {"classe": id, "niveau": niveau_de(id), "arme": bonus_de(id, "arme"), "tenue": bonus_de(id, "tenue"), "cape": bonus_de(id, "cape"), "objets": objets}


# ---------- Changements d'écran ----------

func aller(scene: String) -> void:
	if _occupe:
		return
	_occupe = true
	var t := create_tween()
	t.tween_property(_voile, "color:a", 1.0, 0.22)
	await t.finished
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % scene)
	await get_tree().process_frame
	await get_tree().process_frame
	_occupe = false
	create_tween().tween_property(_voile, "color:a", 0.0, 0.3)


# ---------- Sauvegarde ----------

func sauver() -> void:
	var f := FileAccess.open(sauvegarde, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": 1, "equipe": equipe, "progres": progres, "sac": sac, "etape_max": etape_max, "etape": etape, "prochain_id": _prochain_id, "explications": explications_vues}))


func charger() -> void:
	if not FileAccess.file_exists(sauvegarde):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(sauvegarde))
	if d is not Dictionary or d.get("version") != 1.0:
		return
	progres.clear()
	for id in _classes:
		var p: Dictionary = d.get("progres", {}).get(id, {})
		progres[id] = {"niveau": clampi(int(p.get("niveau", 1)), 1, NIVEAU_MAX), "xp": maxi(int(p.get("xp", 0)), 0)}
	var choisie: Array[String] = []
	for id in d.get("equipe", []):
		if _classes.has(id) and id not in choisie and classe(id).jouable():
			choisie.append(id)
	if choisie:
		equipe = choisie
	sac.clear()
	for o in d.get("sac", []):
		if o is Dictionary and o.get("piece") in PIECES and ResourceLoader.exists("res://donnees/modeles/%s.tres" % o.get("modele", "")):
			sac.append({"id": int(o.get("id", 0)), "modele": o.modele, "piece": o.piece, "rarete": clampi(int(o.get("rarete", 0)), 0, 3), "niveau": int(o.get("niveau", 1)), "porteur": o.get("porteur", "") if _classes.has(o.get("porteur", "")) else ""})
	etape_max = clampi(int(d.get("etape_max", 1)), 1, DERNIERE_ETAPE)
	etape = clampi(int(d.get("etape", etape_max)), 1, etape_max)
	_prochain_id = int(d.get("prochain_id", 1))
	explications_vues = d.get("explications", false)


func recommencer() -> void:
	equipe = ["guerrier", "mage", "chevalier_mage"]
	progres.clear()
	sac.clear()
	etape_max = 1
	etape = 1
	explications_vues = false
	sauver()
