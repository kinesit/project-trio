extends Node
## La partie en cours : équipe, niveaux, objets, étapes gagnées et sauvegarde.
## Accessible partout sous le nom « Partie ».

const NIVEAU_MAX := 100
const DERNIERE_ETAPE := 100
const SAC_MAX := 150
## Les sortes d'objets. Les trois premières changent l'apparence du héros.
const PIECES: Array[String] = ["arme", "cape", "tenue", "coiffe", "amulette", "anneau", "ceinture", "bottes"]
const VISIBLES: Array[String] = ["arme", "cape", "tenue"]
## Les cases d'un héros : deux anneaux, et six cases pour les objets runiques.
const CASES: Array[String] = ["coiffe", "amulette", "anneau_1", "anneau_2", "arme", "tenue", "cape", "ceinture", "bottes"]
const CASES_RUNES: Array[String] = ["rune_1", "rune_2", "rune_3", "rune_4", "rune_5", "rune_6"]
const NOMS_PIECES := {"arme": "Arme", "cape": "Écharpe", "tenue": "Tenue", "coiffe": "Coiffe", "amulette": "Amulette", "anneau": "Anneau", "ceinture": "Ceinture", "bottes": "Bottes", "rune": "Objet runique"}
## Ce qu'améliore chaque sorte d'objet.
const STATS := {"arme": "degats", "amulette": "degats", "anneau": "degats", "tenue": "pv", "coiffe": "pv", "ceinture": "pv", "cape": "vitesse", "bottes": "vitesse"}
const NOMS_STATS := {"degats": "dégâts et soins", "pv": "points de vie", "vitesse": "vitesse", "vol": "des dégâts rendus en vie", "critique": "de chances de coup critique"}
## Les objets runiques. Valeur au rang 0, puis ce qu'ajoute chaque rang (de 1 à 7, selon le dragon).
const RUNES := {
	"force": {"nom": "Rune de force", "stat": "degats", "base": 0.20, "rang": 0.05, "couleur": "ff5a3c"},
	"vie": {"nom": "Rune de vie", "stat": "pv", "base": 0.20, "rang": 0.05, "couleur": "5fe07a"},
	"vent": {"nom": "Rune du vent", "stat": "vitesse", "base": 0.08, "rang": 0.02, "couleur": "6fe0ff"},
	"sang": {"nom": "Rune de sang", "stat": "vol", "base": 0.04, "rang": 0.01, "couleur": "e0306a"},
	"action": {"nom": "Rune d'action", "stat": "pa", "base": 1.0, "rang": 0.15, "couleur": "ffd24a"},
	"destin": {"nom": "Rune du destin", "stat": "critique", "base": 0.10, "rang": 0.03, "couleur": "c07aff"},
}
const ROMAINS: Array[String] = ["", "I", "II", "III", "IV", "V", "VI", "VII"]
## Chance qu'un dragon déjà battu donne encore un objet runique. La première victoire en donne toujours un.
const CHANCE_RUNE := 0.4
const RARETES: Array[String] = ["commun", "rare", "épique", "légendaire"]
const COULEURS_RARETE: Array[Color] = [Color("cfc8d6"), Color("6ab8ff"), Color("c68aff"), Color("ffb84a")]
## Bonus d'un objet au niveau 1, selon sa rareté. L'arme augmente les dégâts et soins, la tenue les PV, la cape la vitesse.
const BONUS := {"arme": [0.08, 0.13, 0.19, 0.27], "tenue": [0.08, 0.13, 0.19, 0.27], "cape": [0.04, 0.07, 0.10, 0.14],
	"coiffe": [0.03, 0.05, 0.07, 0.10], "ceinture": [0.03, 0.05, 0.07, 0.10], "amulette": [0.03, 0.05, 0.07, 0.10], "anneau": [0.02, 0.03, 0.05, 0.07], "bottes": [0.02, 0.03, 0.05, 0.07]}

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
## Numéros des dragons déjà battus.
var dragons_battus: Array[int] = []
## Vrai une fois la dernière étape gagnée.
var termine := false
## Onglet que l'écran d'aventure ouvre en arrivant : 0 = étapes, 1 = sorts.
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


## Les dragons sont des étapes à part, numérotées après la dernière : 101 pour celui de la première zone.
func zone_de(n: int) -> Zone:
	if est_dragon(n):
		return _zones[n - DERNIERE_ETAPE - 1]
	for z in _zones:
		if n <= z.fin:
			return z
	return _zones[-1]


func est_dragon(n: int) -> bool:
	return n > DERNIERE_ETAPE


## Le niveau des monstres d'une étape.
func niveau_etape(n: int) -> int:
	return zone_de(n).fin if est_dragon(n) else n


func nom_etape(n: int) -> String:
	return zone_de(n).dragon.nom if est_dragon(n) else "Étape %d" % n


## Peut-on jouer cette étape ? Un dragon attend que le boss de sa zone soit battu.
func ouverte(n: int) -> bool:
	if est_dragon(n):
		return etape_max > zone_de(n).fin or termine
	return n <= etape_max


## Les monstres d'une étape. Toujours les mêmes pour une étape donnée.
func monstres_de(n: int) -> Array[Monstre]:
	var z := zone_de(n)
	var l: Array[Monstre] = []
	if est_dragon(n):
		l.append(z.dragon)
		return l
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
	return force(n) * (1.15 + 1.5 * minf(n / 90.0, 1.0)) * (0.7 if n < 4 else 1.0)


static func force_degats(n: int) -> float:
	return force(n) * (1.45 + 0.88 * minf(n / 40.0, 1.0)) * (0.7 if n < 4 else 1.0)


# ---------- Objets ----------

func modele_objet(o: Dictionary) -> ModeleObjet:
	return load("res://donnees/modeles/%s.tres" % o.modele)


func nom_objet(o: Dictionary, pour := "") -> String:
	if o.piece == "rune":
		return "%s %s" % [RUNES[o.modele].nom, ROMAINS[int(o.niveau)]]
	var c: String = pour if pour else o.porteur
	var base: String = NOMS_PIECES[o.piece]
	if c and o.piece in ["arme", "tenue"]:
		base = classe(c).get(o.piece)
	return "%s %s" % [base, modele_objet(o).nom]


func couleur_objet(o: Dictionary) -> Color:
	return Color(RUNES[o.modele].couleur) if o.piece == "rune" else COULEURS_RARETE[int(o.rarete)]


## L'icône d'un objet, et la teinte à lui donner. « pour » : la classe qui le porterait, pour dessiner la bonne arme.
func icone(o: Dictionary, pour := "") -> Texture2D:
	if o.piece == "rune":
		return load("res://images/runes/%s.png" % o.modele)
	return icone_piece(o.piece, pour)


func icone_piece(piece: String, pour := "") -> Texture2D:
	return load("res://images/objets/%s.png" % (piece if piece != "arme" else "arme_" + (pour if pour else "guerrier")))


func teinte(o: Dictionary) -> Color:
	if o.piece == "rune":
		return Color.WHITE
	return modele_objet(o).get(o.piece if o.piece in VISIBLES else "arme")


## Ce qu'apporte un objet à un héros de ce niveau : 0.12 = +12 %. Un objet trop vieux perd de sa valeur, pas une rune.
func bonus(o: Dictionary, niveau: int) -> float:
	if o.piece == "rune":
		return RUNES[o.modele].base + RUNES[o.modele].rang * int(o.niveau)
	return BONUS[o.piece][int(o.rarete)] * minf(1.0, force(int(o.niveau)) / force(niveau))


func stat_objet(o: Dictionary) -> String:
	return RUNES[o.modele].stat if o.piece == "rune" else STATS[o.piece]


func texte_bonus(o: Dictionary, niveau: int) -> String:
	var s := stat_objet(o)
	if s == "pa":
		var pa := int(bonus(o, niveau))
		return "+%d PA à chaque tour" % pa
	return "+%d %% %s" % [maxi(1, roundi(bonus(o, niveau) * 100)), NOMS_STATS[s]]


## Ce que porte une classe : case -> objet.
func porte(id: String) -> Dictionary:
	var d := {}
	for o in sac:
		if o.porteur == id:
			d[o.case] = o
	return d


func cases_pour(piece: String) -> Array[String]:
	if piece == "rune":
		return CASES_RUNES
	var l: Array[String] = [piece]
	if piece == "anneau":
		l = ["anneau_1", "anneau_2"]
	return l


## La case où irait un objet : une case libre, sinon celle de l'objet le plus faible.
## On ne porte jamais deux runes de la même sorte : la nouvelle remplace l'ancienne.
func case_pour(o: Dictionary, id: String) -> String:
	var p := porte(id)
	var cases := cases_pour(o.piece)
	if o.piece == "rune":
		for c in cases:
			if p.has(c) and p[c].modele == o.modele:
				return c
	var choix := ""
	for c in cases:
		if not p.has(c):
			return c
		if choix == "" or bonus(p[c], niveau_de(id)) < bonus(p[choix], niveau_de(id)):
			choix = c
	return choix


## Ce que gagnerait un héros en prenant cet objet, par rapport à celui qu'il remplacerait.
func gain(o: Dictionary, id: String) -> float:
	var ancien = porte(id).get(case_pour(o, id))
	var n := niveau_de(id)
	return bonus(o, n) - (bonus(ancien, n) if ancien and stat_objet(ancien) == stat_objet(o) else 0.0)


## Total des bonus d'une classe : {"degats", "pv", "vitesse", "vol", "critique", "pa"}.
func stats(id: String) -> Dictionary:
	var d := {"degats": 0.0, "pv": 0.0, "vitesse": 0.0, "vol": 0.0, "critique": 0.0, "pa": 0}
	for o: Dictionary in porte(id).values():
		var s := stat_objet(o)
		if s == "pa":
			d.pa += int(bonus(o, niveau_de(id)))
		else:
			d[s] += bonus(o, niveau_de(id))
	return d


## Met un objet à un héros, ou l'enlève s'il le porte déjà.
func equiper(o: Dictionary, id: String) -> void:
	if o.porteur == id:
		o.porteur = ""
	else:
		var c := case_pour(o, id)
		var ancien = porte(id).get(c)
		if ancien:
			ancien.porteur = ""
		o.porteur = id
		o.case = c
	sauver()


## Donne au héros les meilleurs objets libres du sac, sans rien prendre aux autres.
func equiper_au_mieux(id: String) -> void:
	var libres := sac.filter(func(o: Dictionary) -> bool: return o.porteur == "")
	libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bonus(a, niveau_de(id)) > bonus(b, niveau_de(id)))
	for o: Dictionary in libres:
		var ancien = porte(id).get(case_pour(o, id))
		if ancien == null or (ancien.piece != "rune" or ancien.modele == o.modele) and gain(o, id) > 0.001:
			equiper(o, id)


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
		"piece": (PIECES + ["anneau"]).pick_random(), "rarete": rarete, "niveau": niveau_etape(n), "porteur": "", "case": ""}
	_prochain_id += 1
	sac.append(o)
	# Sac plein : l'objet libre le plus faible disparaît.
	if sac.size() > SAC_MAX:
		var libres := sac.filter(func(x: Dictionary) -> bool: return x.porteur == "" and x != o and x.piece != "rune")
		libres.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return bonus(a, NIVEAU_MAX) < bonus(b, NIVEAU_MAX))
		if libres:
			dernier_jete = libres[0]
			sac.erase(libres[0])
	return o


## Un dragon vient de tomber : rend l'objet runique gagné, ou rien. Préfère une sorte que le joueur a le moins.
func tirer_rune(n: int) -> Dictionary:
	var premiere := n not in dragons_battus
	if premiere:
		dragons_battus.append(n)
	elif randf() > CHANCE_RUNE:
		return {}
	var compte := {}
	for k: String in RUNES:
		compte[k] = sac.filter(func(o: Dictionary) -> bool: return o.piece == "rune" and o.modele == k).size()
	var moins: int = compte.values().min()
	var sortes := RUNES.keys().filter(func(k: String) -> bool: return compte[k] <= moins + 1)
	return ajouter_rune(sortes.pick_random(), n - DERNIERE_ETAPE)


func ajouter_rune(sorte: String, rang: int) -> Dictionary:
	var o := {"id": _prochain_id, "modele": sorte, "piece": "rune", "rarete": 3, "niveau": rang, "porteur": "", "case": ""}
	_prochain_id += 1
	sac.append(o)
	return o


## Tout ce qu'il faut pour jouer un héros en combat. S'envoie tel quel aux autres joueurs.
func fiche(id: String) -> Dictionary:
	var objets := []
	for o: Dictionary in porte(id).values():
		if o.piece in VISIBLES:
			objets.append({"modele": o.modele, "piece": o.piece, "rarete": int(o.rarete)})
	return {"classe": id, "niveau": niveau_de(id), "stats": stats(id), "objets": objets}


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
		f.store_string(JSON.stringify({"version": 1, "equipe": equipe, "progres": progres, "sac": sac, "etape_max": etape_max, "etape": etape, "prochain_id": _prochain_id, "explications": explications_vues, "dragons": dragons_battus, "termine": termine}))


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
		if o is not Dictionary:
			continue
		var rune: bool = o.get("piece") == "rune" and RUNES.has(o.get("modele"))
		if not rune and not (o.get("piece") in PIECES and ResourceLoader.exists("res://donnees/modeles/%s.tres" % o.get("modele", ""))):
			continue
		var porteur: String = o.get("porteur", "") if _classes.has(o.get("porteur", "")) else ""
		# Les premières sauvegardes n'avaient pas de cases : la case portait le nom de la pièce.
		var case: String = o.get("case", o.piece)
		if case not in cases_pour(o.piece):
			porteur = ""
		sac.append({"id": int(o.get("id", 0)), "modele": o.modele, "piece": o.piece, "rarete": clampi(int(o.get("rarete", 0)), 0, 3), "niveau": clampi(int(o.get("niveau", 1)), 1, 7 if rune else NIVEAU_MAX), "porteur": porteur, "case": case})
	dragons_battus.assign(d.get("dragons", []).map(func(x: Variant) -> int: return int(x)))
	termine = d.get("termine", false)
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
	dragons_battus.clear()
	termine = false
	explications_vues = false
	sauver()
