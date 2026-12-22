class_name Combat
extends Node2D
## Le combat au tour par tour. Les règles sont ici ; l'affichage est dans combat_interface.gd.
##
## À plusieurs, chaque PC déroule ce même combat. Pour rester identiques partout, les règles tirent
## au sort avec « alea » (jamais randf), et les choix des joueurs passent par _publier et _lire.

signal message_recu

const PA_PAR_TOUR := 5
## Défense active, en secondes autour de l'impact.
const PARADE := 0.13
const PARADE_PARFAITE := 0.055
const ESQUIVE := 0.3
const TOLERANCE := 0.06
const POTIONS := 3
const PLUMES := 1

const PLACES_HEROS: Array[Vector2] = [Vector2(470, 520), Vector2(300, 548), Vector2(140, 500)]
const HAUTEURS := {"guerrier": 318.0, "mage": 340.0, "chevalier_mage": 372.0, "roi_des_cartes": 362.0, "rodeuse": 330.0}
const PLACES_MONSTRES := {
	1: [Vector2(960, 535)],
	2: [Vector2(840, 545), Vector2(1080, 500)],
	3: [Vector2(780, 548), Vector2(960, 478), Vector2(1135, 540)],
}

## Vitesse normale du jeu ; le robot de test l'accélère.
static var vitesse_jeu := 1.0

var alea := RandomNumberGenerator.new()
var etape := 1
var unites: Array[Combattant] = []
var actif: Combattant
## Vrai quand le jeu attend que le joueur de ce PC choisisse une action.
var attend_choix := false
var potion: Sort = load("res://donnees/sorts/potion.tres")
var plume: Sort = load("res://donnees/sorts/plume.tres")
var potions := POTIONS
var plumes := PLUMES
var tours := 0
var stats := {"parades": 0, "parfaites": 0, "esquives": 0, "combos": 0}
var horloge := 0.0
## Vrai quand le combat est terminé, et son issue.
var fini := false
var gagne := false
## Coup ennemi en cours : {par, cibles, impact, degats, defense, fait}.
var coup := {}
var _numero := 0
var _boite := {}
## La décision attendue en ce moment.
var _attendu := ""
var _verrou := 0.0
var _secousse := 0.0
var _vue := Vector3(640, 360, 1.0)
var _vue_but := Vector3(640, 360, 1.0)
var _monde := Node2D.new()
var effets := Effets.new()
var interface := CombatInterface.new()


## Combat pour essayer les sorts : les monstres ne frappent pas et reprennent toute leur vie.
var entrainement := false
## Vrai combat contre un dragon, mais sans rien gagner ni perdre.
var essai := false


func _ready() -> void:
	if Reseau.combat.is_empty():
		Reseau.preparer_solo(Partie.etape)
	etape = int(Reseau.combat.etape)
	entrainement = Reseau.combat.get("entrainement", false)
	essai = Reseau.combat.get("essai", false)
	alea.seed = int(Reseau.combat.graine)
	Reseau.recu.connect(_recevoir)
	add_child(_monde)
	var fond := Sprite2D.new()
	fond.texture = Partie.zone_de(etape).fond
	fond.position = Vector2(640, 360)
	fond.scale = Vector2.ONE * 1360.0 / fond.texture.get_width()
	# Un peu plus sombre que les combattants, pour qu'ils ressortent.
	fond.modulate = Color(0.8, 0.78, 0.86)
	_monde.add_child(fond)
	_placer()
	effets.z_index = 20
	_monde.add_child(effets)
	add_child(interface)
	interface.preparer(self)
	Reseau.joueur_parti.connect(_joueur_parti)
	Reseau.coupe.connect(func(_raison: String) -> void: Partie.aller("accueil"))
	Reseau.vider_tampon()
	_derouler()


func _placer() -> void:
	for i in Reseau.combat.fiches.size():
		var f: Dictionary = Reseau.combat.fiches[i]
		var c := Partie.classe(f.classe)
		var niveau := int(f.niveau)
		var u := _creer(c.nom, PLACES_HEROS[i], roundi(c.pv * Partie.force(niveau) * (1.0 + f.stats.pv)), c.vitesse * (1.0 + f.stats.vitesse), Partie.force(niveau) * (1.0 + f.stats.degats), true)
		u.classe = f.classe
		u.niveau = niveau
		u.joueur = int(Reseau.combat.joueurs[i])
		u.couleur = c.couleur
		u.sorts = c.sorts_appris(niveau)
		u.pa_runes = int(f.stats.pa)
		u.vol = f.stats.vol
		u.critique = f.stats.critique
		var h := Heros2D.creer(f.classe, HAUTEURS.get(f.classe, 330.0))
		h.habiller(f)
		if niveau >= Partie.NIVEAU_MAX:
			h.porter("contour", Color(c.couleur.lightened(0.3), 1.0))
		u.installer(h, h.hauteur)
	var monstres := Partie.monstres_de(etape)
	for i in monstres.size():
		var u := _creer("", PLACES_MONSTRES[monstres.size()][i], 1, monstres[i].vitesse, 1.0, false)
		_donner_forme(u, monstres[i])
		u.installer(_dessin(monstres[i]), monstres[i].taille)
	# Les plus bas à l'écran passent devant.
	for u in unites:
		u.z_index = int(u.place.y / 60.0)


## Donne à un combattant les forces et les attaques d'un monstre.
func _donner_forme(u: Combattant, m: Monstre) -> void:
	# À moins de trois héros, les monstres sont moins costauds.
	var absents: int = 3 - Reseau.combat.fiches.size()
	var niveau := Partie.niveau_etape(etape)
	u.nom = m.nom
	u.pv_max = roundi(m.pv * Partie.force_pv(niveau) * (1.0 - 0.3 * absents) * (30 if entrainement else 1))
	u.pv = u.pv_max
	u.vitesse = m.vitesse
	u.puissance = Partie.force_degats(niveau) * (1.0 if m.boss else 1.35) * (1.0 - 0.2 * absents)
	u.boss = m.boss
	u.vole = m.vole
	u.attaques = m.attaques
	u.renait = m.renait
	u.couleur = Color("5a2a50")


func _dessin(m: Monstre) -> Node2D:
	var s := Sprite2D.new()
	s.texture = m.image
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var t := m.image.get_size()
	s.offset = Vector2(0, -t.y * 0.46)
	s.scale = Vector2.ONE * m.taille / (t.y * 0.92)
	var n := Node2D.new()
	if m.aura.a > 0.0:
		var devant := Node2D.new()
		n.add_child(Aura.de_monstre(m, devant))
		n.add_child(s)
		n.add_child(devant)
	else:
		n.add_child(s)
	return n


func _creer(nom: String, place: Vector2, pv: int, vitesse: float, puissance: float, heros: bool) -> Combattant:
	var u := Combattant.new()
	u.nom = nom
	u.heros = heros
	u.place = place
	u.position = place
	u.pv = pv
	u.pv_max = pv
	u.vitesse = vitesse
	u.puissance = puissance
	u.prochain = 100.0 / vitesse * alea.randf_range(0.7, 1.0)
	_monde.add_child(u)
	unites.append(u)
	return u


func vivants(heros: bool) -> Array[Combattant]:
	return unites.filter(func(u: Combattant) -> bool: return u.heros == heros and u.vivant())


## Les prochains à jouer, pour la frise en haut de l'écran.
func ordre(nombre := 8) -> Array[Combattant]:
	var l: Array[Combattant] = []
	if actif and actif.vivant():
		l.append(actif)
	var file := []
	for u in unites:
		if u.vivant():
			file.append([u.prochain, u])
	while l.size() < nombre and file:
		file.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		l.append(file[0][1])
		file[0][0] += 100.0 / file[0][1].vitesse
	return l


## Ce PC dirige-t-il ce héros ?
func a_moi(u: Combattant) -> bool:
	return u.joueur == Reseau.moi()


# ---------- Messages entre joueurs ----------

func _recevoir(cle: String, valeur: Variant) -> void:
	_boite[cle] = valeur
	message_recu.emit()


## Décide quelque chose pour tout le monde.
func _publier(cle: String, valeur: Variant) -> void:
	Reseau.publier(cle, valeur)
	_recevoir(cle, valeur)


## Attend la décision « cle », d'où qu'elle vienne.
func _lire(cle: String) -> Variant:
	_attendu = cle
	while not _boite.has(cle):
		await message_recu
	_attendu = ""
	var v = _boite[cle]
	_boite.erase(cle)
	return v


## Un joueur a quitté la partie : l'hôte dirige son héros à sa place.
func _joueur_parti(id: int) -> void:
	for u in unites:
		if not u.heros or u.joueur != id:
			continue
		interface.texte(u, "%s est parti" % Reseau.nom_de(id), "or")
		u.joueur = 1
		if not Reseau.hote():
			continue
		if u == actif and _attendu.begins_with("choix"):
			attend_choix = true
			interface.demander(u)
		if coup and coup.fait and u in coup.cibles and not _boite.has(_cle_defense(u)):
			_publier(_cle_defense(u), "")


func _cle_defense(u: Combattant) -> String:
	return "defense%d_%d" % [_numero, unites.find(u)]


# ---------- Déroulement ----------

func _derouler() -> void:
	interface.annoncer("Entraînement" if entrainement else Partie.nom_etape(etape), "or")
	await attendre(1.1)
	while true:
		var file := unites.filter(func(u: Combattant) -> bool: return u.vivant())
		# À égalité, l'ordre de placement tranche : tous les PC doivent choisir pareil.
		file.sort_custom(func(a: Combattant, b: Combattant) -> bool: return a.prochain < b.prochain if a.prochain != b.prochain else unites.find(a) < unites.find(b))
		actif = file[0]
		actif.prochain += 100.0 / actif.vitesse
		tours += 1
		if entrainement:
			_remettre_a_neuf()
		interface.actualiser()
		if actif.heros:
			await _tour_heros(actif)
		elif entrainement:
			_passer_tour(actif)
		else:
			await _tour_monstre(actif)
		cadrer()
		await attendre(0.22)
		for u in unites:
			if u.renait and not u.vivant() and vivants(true):
				await _renaitre(u)
		if not vivants(true) or not vivants(false):
			gagne = not vivants(true).is_empty()
			if gagne:
				for h in vivants(true):
					h.poser(0, Vector2(0, -10), 0.35, Vector2.ONE, Combattant.VICTOIRE)
			await attendre(1.1)
			fini = true
			interface.montrer_fin(gagne)
			return


func _tour_heros(u: Combattant) -> void:
	u.protege = false
	u.pa = PA_PAR_TOUR * (2 if entrainement else 1) + u.pa_runes + u.pa_bonus
	u.pa_bonus = 0
	await _aller(u, u.place + Vector2(34, 0), 0.2)
	if Partie.classe(u.classe).tire_une_carte:
		await _tirer_carte(u)
	while u.vivant() and vivants(false) and actions(u).any(func(s: Sort) -> bool: return utilisable(u, s)):
		_numero += 1
		if a_moi(u):
			attend_choix = true
		interface.demander(u)
		var choix: Array = await _lire("choix%d" % _numero)
		attend_choix = false
		interface.fermer_menu()
		if int(choix[0]) < 0:
			break
		await _executer(u, actions(u)[int(choix[0])], unites[int(choix[1])] if int(choix[1]) >= 0 else null)
		await attendre(0.1)
	u.pa = 0
	u.elan_de_chance = 1.0
	if u.vivant():
		await _aller(u, u.place, 0.2)


## À l'entraînement : monstres en pleine forme, héros à moitié blessés pour que les soins servent à quelque chose.
func _remettre_a_neuf() -> void:
	potions = POTIONS
	for u in unites:
		if not u.heros:
			u.pv = u.pv_max
		elif u.pv > u.pv_max * 0.9:
			u.pv = u.pv_max / 2


## Le monstre ne fait rien, mais ses états s'usent comme d'habitude.
func _passer_tour(u: Combattant) -> void:
	for e in u.etats.keys():
		u.etats[e] -= 1
		if u.etats[e] <= 0:
			u.etats.erase(e)


## Le Roi des Cartes tire un bonus au début de son tour.
func _tirer_carte(u: Combattant) -> void:
	var cartes := [["As : 2 PA de plus", "ffe08a"], ["Roi : dégâts et soins +40 %", "ff9a4a"], ["Dame : il se soigne", "ff7a9a"], ["Valet : il est protégé", "8ac8ff"]]
	var i := alea.randi() % cartes.size()
	var c := Color(cartes[i][1])
	interface.annoncer(cartes[i][0], "or")
	Sons.jouer("magie")
	u.poser(0, Vector2(0, -8), 0.15, Vector2.ONE, Combattant.INCANTE)
	effets.tirer_carte(u.sommet() + Vector2(150, 90), c)
	await attendre(0.55)
	match i:
		0:
			u.pa += 2
		1:
			u.elan_de_chance = 1.4
			effets.aura(u.position, c, 24)
		2:
			soigner(u, roundi(u.pv_max * 0.15))
		3:
			u.protege = true
			effets.onde(u.milieu(), c, 1.5)
	u.poser(0)
	interface.actualiser()
	await attendre(0.2)


## Le coup de chance d'un sort, tiré une fois par cible. Prévient le joueur quand il sort de l'ordinaire.
func _chance(s: Sort, t: Combattant) -> float:
	if s.chance_min == s.chance_max:
		return s.chance_min
	var k := alea.randf()
	if k > 0.85:
		interface.texte(t, "Gros lot !", "or")
	elif k < 0.12:
		interface.texte(t, "Pas de chance", "")
	return lerpf(s.chance_min, s.chance_max, k)


func actions(u: Combattant) -> Array[Sort]:
	var l := u.sorts.duplicate()
	l.append_array([potion, plume])
	return l


func stock(s: Sort) -> int:
	return potions if s.objet == "potion" else plumes


func utilisable(u: Combattant, s: Sort) -> bool:
	if u.pa < s.pa or (s.objet and stock(s) <= 0):
		return false
	# Rien à soigner : le tour finit tout seul au lieu de proposer une potion inutile.
	if s.soin and not s.degats and vivants(true).all(func(h: Combattant) -> bool: return h.pv == h.pv_max):
		return false
	if s.animation == Sort.Animation_.PROTECTION:
		return _allies_vises(u, s, null).any(func(h: Combattant) -> bool: return not h.protege)
	return s.cible in [Sort.Cible.TOUS_LES_ENNEMIS, Sort.Cible.TOUS_LES_ALLIES, Sort.Cible.SOI] or not cibles(s).is_empty()


func cibles(s: Sort) -> Array[Combattant]:
	match s.cible:
		Sort.Cible.ENNEMI:
			return vivants(false)
		Sort.Cible.ALLIE:
			return vivants(true)
		Sort.Cible.ALLIE_A_TERRE:
			return unites.filter(func(u: Combattant) -> bool: return u.heros and not u.vivant())
	return []


## Les héros touchés par un soin ou une protection.
func _allies_vises(u: Combattant, s: Sort, t: Combattant) -> Array[Combattant]:
	if s.cible == Sort.Cible.TOUS_LES_ALLIES:
		return vivants(true)
	return [t if t else u]


## Appelé par l'interface. sort = null pour finir le tour.
func choisir(sort: Sort, cible: Combattant = null) -> void:
	if not attend_choix:
		return
	if sort and (not utilisable(actif, sort) or (cible == null and not cibles(sort).is_empty())):
		return
	attend_choix = false
	_publier("choix%d" % _numero, [actions(actif).find(sort) if sort else -1, unites.find(cible) if cible else -1])


# ---------- Actions des héros ----------

func _executer(u: Combattant, s: Sort, t: Combattant) -> void:
	u.pa -= s.pa
	if s.objet == "potion":
		potions -= 1
	elif s.objet == "plume":
		plumes -= 1
	interface.annoncer(s.nom)
	interface.actualiser()
	var inflige := 0
	# Au contact, le héros fonce sur sa cible.
	var contact := s.animation in [Sort.Animation_.COUP, Sort.Animation_.COUP_LOURD, Sort.Animation_.DEUX_COUPS]
	if contact:
		cadrer(t.place.x - 60, 1.16)
		await _aller(u, _devant(t), 0.26)
	match s.animation:
		Sort.Animation_.PROTECTION:
			Sons.jouer("parade")
			for h in _allies_vises(u, s, t):
				h.protege = true
				h.poser(0, Vector2.ZERO, 0.15, Vector2.ONE, Combattant.GARDE)
				create_tween().tween_callback(h.poser.bind(0.0)).set_delay(0.6)
				effets.cercle(h.position, s.couleur)
				effets.onde(h.milieu(), s.couleur, 1.5)
				effets.aura(h.position, s.couleur)
			interface.actualiser()
			await attendre(0.5)
		Sort.Animation_.SOIN, Sort.Animation_.OBJET:
			u.poser(0, Vector2(0, -18), 0.2, Vector2.ONE, Combattant.INCANTE)
			await attendre(0.2)
			var soignes := _allies_vises(u, s, t)
			for h in soignes:
				effets.cercle(h.position, s.couleur)
				effets.aura(h.position, s.couleur, 26)
				if u.heros and Partie.classe(u.classe).tire_une_carte and not s.objet:
					effets.tirer_carte(h.sommet() + Vector2(0, 40), s.couleur)
			await attendre(0.3)
			if s.cible == Sort.Cible.ALLIE_A_TERRE:
				await _relever(t)
			else:
				for h in soignes:
					# Un objet soigne selon le niveau de celui qui le reçoit.
					soigner(h, roundi(s.soin * (Partie.force(h.niveau) if s.objet else u.puissance * u.elan_de_chance) * _chance(s, h)))
			await attendre(0.3)
		_:
			inflige = await _attaquer(u, s, t)
	if s.vol_de_vie + u.vol > 0.0 and inflige > 0 and u.vivant() and u.pv < u.pv_max:
		soigner(u, maxi(1, roundi(inflige * (s.vol_de_vie + u.vol))))
	await attendre(0.15)
	u.poser(0)
	cadrer()
	if u.position.distance_to(u.place) > 60:
		await _aller(u, u.place + Vector2(34, 0), 0.26)
	else:
		await attendre(0.15)


func _devant(t: Combattant) -> Vector2:
	return t.place + Vector2(-t.hauteur * 0.45 - 95, 6)


## Le geste du lanceur : il se cambre, puis projette le sort.
func _incanter(u: Combattant, c: Color, duree := 0.32) -> void:
	Sons.jouer("magie")
	effets.cercle(u.position, c, 1.15, duree + 0.5)
	effets.aura(u.position, c, 14)
	u.poser(-0.03, Vector2(-14, -16), duree * 0.8, Vector2.ONE, Combattant.INCANTE)
	cadrer(u.place.x + 150, 1.24)
	await attendre(duree + 0.12)
	u.poser(0.04, Vector2(26, 0), 0.09, Vector2.ONE, Combattant.LANCE)
	cadrer(760, 1.08)


## Joue l'animation d'un sort offensif et renvoie les dégâts infligés.
func _attaquer(u: Combattant, s: Sort, t: Combattant) -> int:
	var c := s.couleur
	var victimes := vivants(false)
	if t:
		victimes = [t]
	var main := u.milieu() + Vector2(70, -20)
	var centre := Vector2.ZERO
	for v in victimes:
		centre += v.position / victimes.size()
	# Le Roi des Cartes fait tout avec ses cartes, même ses sorts partagés avec d'autres classes.
	var cartes := u.heros and Partie.classe(u.classe).tire_une_carte
	match s.animation:
		Sort.Animation_.COUP:
			u.poser(-0.06, Vector2(-30, 0), 0.24, Vector2.ONE, Combattant.ELAN)
			await attendre(0.27)
			u.poser(0.07, Vector2(56, 0), 0.08, Vector2.ONE, Combattant.FRAPPE)
			await attendre(0.05)
			effets.entaille(t.milieu(), c, -0.5, 1.1)
		Sort.Animation_.COUP_LOURD:
			u.poser(-0.08, Vector2(-40, -70), 0.34, Vector2.ONE, Combattant.ELAN_HAUT)
			await attendre(0.44)
			u.poser(0.1, Vector2(60, 0), 0.08, Vector2.ONE, Combattant.FRAPPE)
			await attendre(0.06)
			effets.entaille(t.milieu(), c, 0.6, 1.6)
			effets.onde(t.position, c, 1.7, true)
			effets.explosion(t.milieu(), c)
		Sort.Animation_.DEUX_COUPS:
			u.poser(-0.06, Vector2(-30, 0), 0.24, Vector2.ONE, Combattant.ELAN)
			await attendre(0.26)
			u.poser(0.07, Vector2(50, 0), 0.08, Vector2.ONE, Combattant.FRAPPE)
			await attendre(0.04)
			effets.entaille(t.milieu(), c, -0.75, 1.4)
			var premier := await _toucher(u, s, victimes, 0.5, false)
			if not t.vivant():
				return premier
			await attendre(0.1)
			u.poser(0.02, Vector2(20, -16), 0.14, Vector2.ONE, Combattant.ELAN_HAUT)
			await attendre(0.17)
			u.poser(0.08, Vector2(64, 0), 0.08, Vector2.ONE, Combattant.FRAPPE)
			await attendre(0.04)
			effets.entaille(t.milieu(), c, 0.75, 1.5)
			effets.explosion(t.milieu(), c, 0.9)
			return premier + await _toucher(u, s, victimes, 0.5)
		Sort.Animation_.TOURBILLON:
			cadrer(800, 1.08)
			await _aller(u, Vector2(centre.x - 120, 540), 0.26)
			Sons.jouer("esquive")
			u.poser(0, Vector2.ZERO, 0.08, Vector2.ONE, Combattant.REVERS)
			var tour := create_tween()
			for i in 3:
				tour.tween_property(u.image, "scale:x", -1.0, 0.07)
				tour.tween_property(u.image, "scale:x", 1.0, 0.07)
			for i in 3:
				effets.entaille(centre + Vector2(randf_range(-70, 70), -110), c, i * 2.1 - 0.5, 1.9)
				await attendre(0.14)
		Sort.Animation_.DISPARITION:
			effets.etincelles(u.milieu(), c, 34, 380.0, 12.0)
			Sons.jouer("esquive")
			u.visible = false
			cadrer(t.place.x, 1.2)
			await attendre(0.3)
			u.position = _devant(t)
			u.visible = true
			u.poser(-0.05, Vector2.ZERO, 0.01, Vector2.ONE, Combattant.ELAN_HAUT)
			await attendre(0.1)
			u.poser(0.08, Vector2(50, 0), 0.08, Vector2.ONE, Combattant.FRAPPE)
			for a in [-0.2, 0.7, -0.9]:
				effets.entaille(t.milieu(), c, a, 1.7)
				await attendre(0.05)
		Sort.Animation_.PROJECTILE:
			await _incanter(u, c)
			effets.projectile(main, t.milieu(), c, 0.8 + s.degats * 0.02, 0.32)
			await attendre(0.32)
			effets.explosion(t.milieu(), c, 0.7 + s.degats * 0.02)
		Sort.Animation_.GLACE, Sort.Animation_.PICS:
			await _incanter(u, c)
			cadrer(centre.x - 40, 1.06)
			for v in victimes:
				effets.cercle(v.position, c, 1.1)
				effets.pics(v.position, c.lightened(0.55), c.darkened(0.12), 1.4 if v.boss else 0.95)
				effets.etincelles(v.position, c, 20, 420.0)
			_secousse = 9
			await attendre(0.14)
		Sort.Animation_.VAGUE:
			await _incanter(u, c)
			effets.vague(u.position.x + 110, 1240, 525, c)
			await attendre(0.42)
		Sort.Animation_.TORNADE:
			await _incanter(u, c, 0.36)
			cadrer(centre.x - 40, 1.06)
			for v in victimes:
				effets.cercle(v.position, c, 1.2, 1.1)
				effets.tornade(v.position, c, 1.35 if v.boss else 1.0)
			await attendre(0.7)
		Sort.Animation_.RAYON:
			await _incanter(u, c, 0.5)
			if cartes:
				# La carte se retourne devant lui, et le rayon part de la carte.
				main += Vector2(70, -30)
				effets.tirer_carte(main, c)
				Sons.jouer("magie")
				await attendre(0.42)
			effets.rayon(main, t.milieu(), c)
			effets.explosion(t.milieu(), c, 1.5)
			interface.flash()
			Sons.jouer("tonnerre")
			await attendre(0.08)
		Sort.Animation_.METEORES:
			await _incanter(u, c, 0.42)
			for i in 5:
				for v in victimes:
					var sol := v.position + Vector2(randf_range(-80, 80), randf_range(-60, 0))
					if cartes:
						effets.lancer_carte(sol + Vector2(-330, -620), sol, c, 0.32, 1.15)
					else:
						effets.projectile(sol + Vector2(-330, -620), sol, c, 1.3, 0.3, 0.0)
				await attendre(0.12)
				_secousse = 7
			await attendre(0.17)
			for v in victimes:
				effets.explosion(v.milieu(), c, 1.4)
			Sons.jouer("tonnerre")
		Sort.Animation_.RAFALE:
			var pluie := 0
			for i in 5:
				u.poser(-0.04, Vector2(-12, 0), 0.05)
				Sons.jouer("esquive")
				effets.fleche(main, t.milieu() + Vector2(0, randf_range(-50, 50)), c, 0.15)
				await attendre(0.16)
				pluie += await _toucher(u, s, victimes, 0.2, i == 4)
				if not t.vivant():
					break
			return pluie
		Sort.Animation_.LAME_GEANTE:
			Sons.jouer("combo")
			effets.colonne(u.position, c, 1.2, 0.9)
			effets.aura(u.position, c, 40)
			effets.cercle(u.position, c, 1.7, 1.3)
			u.poser(-0.03, Vector2(-10, -40), 0.4, Vector2.ONE, Combattant.ELAN_HAUT)
			cadrer(u.place.x + 150, 1.26)
			await attendre(0.5)
			cadrer(centre.x - 60, 1.05)
			effets.cercle(centre, c, 2.4, 1.3)
			effets.lame_geante(centre, c)
			await attendre(0.73)
			u.poser(0.06, Vector2(40, 0), 0.08, Vector2.ONE, Combattant.FRAPPE)
			_secousse = 24
			for v in victimes:
				effets.explosion(v.milieu(), c, 1.8)
				effets.colonne(v.position, c, 1.3)
			interface.flash()
			Sons.jouer("tonnerre")
		Sort.Animation_.ECLAIR:
			await _incanter(u, c, 0.42)
			effets.foudre(t.position, c)
			effets.colonne(t.position, c, 1.0, 0.3)
			effets.explosion(t.milieu(), c, 1.2)
			interface.flash()
			Sons.jouer("tonnerre")
		Sort.Animation_.DRAIN:
			await _incanter(u, c)
			if cartes:
				Sons.jouer("esquive")
				effets.lancer_carte(u.position + Vector2(110, -u.hauteur * 0.8), t.milieu(), c, 0.28, 1.1)
				await attendre(0.28)
				effets.lancer_carte(t.milieu(), u.milieu(), c, 0.5, 0.9)
			effets.cercle(t.position, c)
			for i in 5:
				effets.projectile(t.milieu(), u.milieu(), c, 0.6, 0.4 + i * 0.06, 60 + i * 28)
		Sort.Animation_.SPHERE:
			await _incanter(u, c, 0.4)
			var haut := centre + Vector2(0, -190)
			effets.sphere(haut, c, 1.2)
			await attendre(0.8)
			effets.explosion(haut, c, 2.4)
			_secousse = 14
			interface.flash()
		Sort.Animation_.FLECHE, Sort.Animation_.DEUX_FLECHES:
			var nombre := 2 if s.animation == Sort.Animation_.DEUX_FLECHES else 1
			var somme := 0
			for i in nombre:
				u.poser(-0.07, Vector2(-16, 0), 0.2)
				await attendre(0.24 if i == 0 else 0.15)
				u.poser(0.04, Vector2(8, 0), 0.05)
				Sons.jouer("esquive")
				effets.fleche(main, t.milieu(), c)
				await attendre(0.2)
				somme += await _toucher(u, s, victimes, 1.0 / nombre, i == nombre - 1)
				if not t.vivant():
					break
			return somme
		Sort.Animation_.PLUIE:
			u.poser(-0.16, Vector2(-14, 0), 0.24)
			await attendre(0.28)
			Sons.jouer("esquive")
			for i in 3:
				effets.fleche(main, main + Vector2(240 + i * 60, -700), c, 0.25)
			await attendre(0.3)
			for i in 6:
				for v in victimes:
					var sol := v.position + Vector2(randf_range(-80, 80), randf_range(-60, 0))
					effets.fleche(sol + Vector2(-150, -620), sol, c)
				await attendre(0.07)
			await attendre(0.12)
		Sort.Animation_.CARTES:
			# Une carte de plus par PA au-delà du premier ; sur un groupe, une par ennemi.
			await _incanter(u, c)
			var de := u.position + Vector2(110, -u.hauteur * 0.8)
			if t == null:
				for v in victimes:
					for k in 2:
						effets.lancer_carte(de, v.milieu() + Vector2(0, (k - 0.5) * 70), c)
				Sons.jouer("esquive")
				await attendre(0.32)
				for v in victimes:
					effets.explosion(v.milieu(), c, 0.9)
			else:
				var nombre := maxi(1, s.pa - 1)
				var gagne_ := 0
				for k in nombre:
					if k:
						u.poser(-0.02, Vector2(0, -8), 0.1, Vector2.ONE, Combattant.INCANTE)
						await attendre(0.12)
						u.poser(0.04, Vector2(26, 0), 0.07, Vector2.ONE, Combattant.LANCE)
					Sons.jouer("esquive")
					effets.lancer_carte(de, t.milieu(), c, 0.24)
					await attendre(0.25)
					effets.explosion(t.milieu(), c, 0.7 + 0.2 * k)
					gagne_ += await _toucher(u, s, victimes, 1.0 / nombre, k == nombre - 1)
					if not t.vivant():
						break
				return gagne_
		Sort.Animation_.CARTE_GEANTE:
			await _incanter(u, c, 0.45)
			cadrer(centre.x - 60, 1.05)
			effets.cercle(centre, c, 2.2, 1.3)
			effets.carte_geante(centre, c)
			await attendre(0.79)
			_secousse = 22
			for v in victimes:
				effets.explosion(v.milieu(), c, 1.7)
				effets.colonne(v.position, c, 1.2)
			interface.flash()
			Sons.jouer("tonnerre")
		Sort.Animation_.MARQUER:
			u.poser(0.03, Vector2(16, 0), 0.18, Vector2.ONE, Combattant.LANCE)
			await attendre(0.2)
			effets.onde(t.milieu(), c, 1.5)
			effets.cercle(t.position, c)
			Sons.jouer("clic")
			await attendre(0.2)
	return await _toucher(u, s, victimes)


## Applique dégâts, états et combos. « part » : fraction des dégâts pour les sorts en plusieurs coups.
func _toucher(u: Combattant, s: Sort, victimes: Array[Combattant], part := 1.0, dernier := true) -> int:
	var total := 0
	var combos := []
	for t in victimes:
		if not t.vivant():
			continue
		if s.degats:
			total += blesser(u, t, s.degats * part * u.elan_de_chance * _chance(s, t), s.couleur, s.degats * part > 24)
		if not t.vivant() or not dernier:
			continue
		# Combos : un état posé par un héros, exploité par un autre.
		if s.degats:
			if u.classe in ["mage", "chevalier_mage"] and t.etats.has(Sort.Etat.BRISE):
				combos.append([Sort.Etat.BRISE, t])
			if u.classe == "rodeuse" and t.etats.has(Sort.Etat.EN_FEU):
				combos.append([Sort.Etat.EN_FEU, t])
			if u.classe == "guerrier" and t.etats.has(Sort.Etat.MARQUE) and _heros("rodeuse"):
				combos.append([Sort.Etat.MARQUE, t])
			if u.classe == "mage" and t.etats.has(Sort.Etat.ENSABLE):
				combos.append([Sort.Etat.ENSABLE, t])
			if u.classe == "chevalier_mage" and t.etats.has(Sort.Etat.RALENTI) and s.etat != Sort.Etat.RALENTI:
				combos.append([Sort.Etat.RALENTI, t])
		var etat := s.etat
		if s.etat_au_hasard:
			etat = [Sort.Etat.BRISE, Sort.Etat.EN_FEU, Sort.Etat.RALENTI, Sort.Etat.ENSABLE][alea.randi() % 4]
		if etat != Sort.Etat.AUCUN and not t.etats.has(etat):
			t.etats[etat] = 3
			interface.texte(t, CombatInterface.NOMS_ETATS[etat], "or")
			if etat == Sort.Etat.RALENTI:
				t.prochain += (25.0 if t.boss else 50.0) / t.vitesse
	interface.actualiser()
	for c in combos.slice(0, 2):
		if c[1].vivant():
			await _combo(u, c[0], c[1])
	return total


func _combo(u: Combattant, etat: Sort.Etat, t: Combattant) -> void:
	t.etats.erase(etat)
	stats.combos += 1
	await attendre(0.15)
	Sons.jouer("combo")
	match etat:
		Sort.Etat.BRISE:
			interface.annoncer("Combo : Éclat arcanique", "or")
			effets.cercle(t.position, Color("c9a0ff"), 1.5)
			await attendre(0.3)
			effets.colonne(t.position, Color("a93dff"), 1.2)
			effets.explosion(t.milieu(), Color("c9a0ff"), 1.6)
			blesser(u, t, 30, Color("c9a0ff"), true)
		Sort.Etat.EN_FEU:
			interface.annoncer("Combo : Flèche ardente", "or")
			await attendre(0.3)
			for v in vivants(false):
				effets.colonne(v.position, Color("ff5a1e"))
				effets.explosion(v.milieu(), Color("ff8a3c"), 1.4)
				blesser(u, v, 18, Color("ff8a3c"), true)
		Sort.Etat.ENSABLE:
			interface.annoncer("Combo : Éclats de verre", "or")
			effets.cercle(t.position, Color("ffe2a0"), 1.5)
			await attendre(0.3)
			effets.pics(t.position, Color("fff6d8"), Color("9fe8f0"), 1.2)
			effets.explosion(t.milieu(), Color("bff4ff"), 1.4)
			blesser(u, t, 28, Color("bff4ff"), true)
		Sort.Etat.RALENTI:
			interface.annoncer("Combo : Sables mouvants", "or")
			effets.cercle(t.position, Color("e8b862"), 1.6)
			effets.tornade(t.position, Color("e8b862"), 1.2, 0.7)
			await attendre(0.5)
			blesser(u, t, 26, Color("e8b862"), true)
		Sort.Etat.MARQUE:
			var r := _heros("rodeuse")
			interface.annoncer("Combo : Tir d'exécution", "or")
			await attendre(0.22)
			effets.fleche(r.milieu(), t.milieu(), Color("ff5a7a"))
			await attendre(0.22)
			effets.explosion(t.milieu(), Color("ff5a7a"), 1.3)
			blesser(r, t, 28, Color("ff5a7a"), true)
	await attendre(0.25)


func _heros(classe: String) -> Combattant:
	for u in vivants(true):
		if u.classe == classe:
			return u
	return null


func blesser(par: Combattant, t: Combattant, degats: float, couleur := Color("fff3c0"), fort := false) -> int:
	var v := degats * (par.puissance if par else 1.0) * alea.randf_range(0.93, 1.07)
	if t.etats.has(Sort.Etat.MARQUE):
		v *= 1.2
	if par and par.critique > 0.0 and alea.randf() < par.critique:
		v *= 1.75
		fort = true
		interface.texte(t, "Critique !", "or")
	if par and par.etats.has(Sort.Etat.ENSABLE):
		v *= 0.85
	if t.protege:
		v *= 0.5
	var pv := maxi(1, roundi(v))
	t.pv_perdus += mini(pv, t.pv)
	if par:
		par.degats_faits += mini(pv, t.pv)
	t.pv = maxi(0, t.pv - pv)
	t.chutes += int(t.pv == 0)
	interface.texte(t, str(pv), "rouge" if t.heros else ("or" if fort else ""))
	effets.lueur(t.milieu(), Color(couleur, 0.8), 80 if fort else 50, 0.22)
	effets.etincelles(t.milieu(), couleur, 22 if fort else 12, 420.0 if fort else 300.0)
	Sons.jouer("blesse" if t.heros else "coup")
	_secousse = maxf(_secousse, 12.0 if fort else 5.0)
	ralentir(0.11 if fort else 0.05)
	if t.vivant():
		t.eclair()
		t.poser(-0.06, Vector2(-26, 0), 0.06, Vector2.ONE, Combattant.TOUCHE)
		create_tween().tween_callback(t.poser.bind(0.0)).set_delay(0.16)
	else:
		t.etats.clear()
		t.protege = false
		_tomber(t)
	interface.actualiser()
	return pv


func soigner(t: Combattant, pv: int) -> void:
	pv = mini(pv, t.pv_max - t.pv)
	t.pv += pv
	t.pv_soignes += pv
	interface.texte(t, "+%d" % pv, "vert")
	effets.aura(t.position, Color("9dff9a"), 14)
	Sons.jouer("soin")
	interface.actualiser()


func _relever(t: Combattant) -> void:
	t.pv = roundi(t.pv_max / 2.0)
	t.prochain = actif.prochain + 50.0 / t.vitesse
	effets.colonne(t.position, Color("ffe9a0"), 1.1, 0.8)
	(t.image as Heros2D).matiere.set_shader_parameter("gris", 0.0)
	create_tween().tween_property(t, "modulate:a", 1.0, 0.3)
	t.poser(0, Vector2.ZERO, 0.4)
	await attendre(0.4)
	interface.texte(t, "Debout !", "vert")
	Sons.jouer("soin")
	interface.actualiser()


## Un monstre à terre se relève dans sa seconde forme.
func _renaitre(u: Combattant) -> void:
	var m := u.renait
	cadrer(u.place.x - 60, 1.12)
	await attendre(0.7)
	Sons.jouer("magie")
	effets.cercle(u.position, m.aura, 2.2, 1.6)
	for i in 3:
		effets.aura(u.position, m.aura, 40)
		_secousse = 6.0 + i * 4
		await attendre(0.32)
	interface.flash()
	Sons.jouer("tonnerre")
	effets.colonne(u.position, m.aura, 2.0, 1.0)
	effets.explosion(u.milieu(), m.aura, 2.6)
	effets.onde(u.position, m.aura, 3.0, true)
	_secousse = 26
	_donner_forme(u, m)
	u.remplacer(_dessin(m), m.taille)
	# Il se relève après l'action en cours, mais laisse un héros jouer avant.
	u.prochain = actif.prochain + 30.0 / u.vitesse
	u.poser(0, Vector2(0, 60), 0.0, Vector2(0.7, 0.4))
	u.poser(0, Vector2.ZERO, 0.45)
	interface.actualiser()
	interface.annoncer("%s renaît !" % m.nom, "or")
	await attendre(1.3)
	cadrer()


func _tomber(t: Combattant) -> void:
	if t.renait:
		# Il s'effondre et noircit, mais reste là : voir _renaitre.
		effets.explosion(t.milieu(), t.renait.aura, 1.5)
		t.poser(-0.12, Vector2(20, 30), 0.5, Vector2(1.05, 0.72))
		create_tween().tween_property(t.image, "modulate", Color(0.16, 0.12, 0.14), 0.5)
	elif t.heros:
		(t.image as Heros2D).matiere.set_shader_parameter("gris", 1.0)
		t.poser(-0.32, Vector2(-30, 46), 0.4, Vector2(1, 0.9))
		create_tween().tween_property(t, "modulate:a", 0.55, 0.5)
	else:
		effets.explosion(t.milieu(), Color("fff0c0"), 1.2)
		var a := create_tween().set_parallel()
		a.tween_property(t, "scale", Vector2(1.25, 0.05), 0.35).set_ease(Tween.EASE_IN)
		a.tween_property(t, "modulate:a", 0.0, 0.35)


# ---------- Tour d'un monstre et défense active ----------

func _tour_monstre(u: Combattant) -> void:
	if u.etats.has(Sort.Etat.EN_FEU):
		effets.colonne(u.position, Color("ff7a2e"), 0.7)
		var force := 0.0
		for h in unites:
			force = maxf(force, h.puissance if h.heros else 0.0)
		blesser(null, u, (14 if u.boss else 9) * force, Color("ff7a2e"))
		await attendre(0.4)
		if not u.vivant():
			return
	for e in u.etats.keys():
		u.etats[e] -= 1
		if u.etats[e] <= 0:
			u.etats.erase(e)
	interface.actualiser()
	var blesse := u.pv < u.pv_max / 2.0
	var possibles := u.attaques.filter(func(x: Attaque) -> bool: return blesse or not x.si_blesse)
	var a: Attaque = possibles[alea.randi() % possibles.size()]
	var heros := vivants(true)
	var proteges := heros.filter(func(h: Combattant) -> bool: return h.protege)
	var parmi := proteges if proteges else heros
	var cible: Combattant = parmi[alea.randi() % parmi.size()]
	interface.annoncer(a.nom + (" : toute l'équipe" if a.touche_tous else ""), "rouge")
	var moi_vise := a.touche_tous or a_moi(cible)
	interface.montrer_defense(moi_vise)
	if moi_vise and not Partie.explications_vues and not Reseau.en_ligne:
		Partie.explications_vues = true
		await interface.expliquer_defense()
	if a.touche_tous:
		await _aller(u, Vector2(740, 530), 0.35)
	else:
		cadrer(cible.place.x + 90, 1.14)
		await _aller(u, cible.place + Vector2(u.hauteur * 0.45 + 85, 6), 0.35)
	var tous_pares := true
	for elan in a.rythme:
		var touches: Array[Combattant] = [cible]
		if a.touche_tous:
			touches = vivants(true)
		if not touches or not touches[0].vivant():
			break
		_numero += 1
		coup = {"par": u, "cibles": touches, "impact": horloge + elan, "debut": horloge, "defense": "", "fait": false,
			"degats": a.degats * (1.12 if u.boss and blesse else 1.0)}
		_elan(u, elan, a.touche_tous)
		# Chaque joueur annonce comment ses héros se sont défendus, puis tout le monde applique le coup.
		for t in touches:
			var geste: String = await _lire(_cle_defense(t))
			tous_pares = _resoudre(t, geste) and tous_pares
		if a.touche_tous:
			_secousse = 12
		interface.actualiser()
		await attendre(0.05)
	coup = {}
	interface.montrer_defense(false)
	await attendre(0.25)
	# Tout parer déclenche une contre-attaque.
	if tous_pares and vivants(true):
		interface.annoncer("Contre-attaque", "or")
		Sons.jouer("combo")
		var riposte: Array[Combattant] = [cible]
		if a.touche_tous:
			riposte = vivants(true)
		for h in riposte:
			if not u.vivant():
				break
			h.poser(-0.05, Vector2(-10, 0), 0.12, Vector2.ONE, Combattant.ELAN)
			await attendre(0.14)
			h.poser(0.07, Vector2(60, 0), 0.08, Vector2.ONE, Combattant.FRAPPE)
			await attendre(0.08)
			effets.entaille(u.milieu(), h.couleur, -0.6, 1.4)
			blesser(h, u, 14 if a.touche_tous else 26, h.couleur, true)
			await attendre(0.12)
			h.poser(0)
	if u.vivant():
		u.poser(0)
		cadrer()
		await _aller(u, u.place, 0.32)


## L'élan prend presque toute la durée ; le coup part dans les 0,12 dernières secondes.
func _elan(u: Combattant, duree: float, saute: bool) -> void:
	u.poser(-0.16, Vector2(-46, -90 if saute else -12), duree * 0.5, Vector2(0.94, 1.08))
	await attendre(duree - 0.12)
	if u.vivant():
		u.poser(0.2, Vector2(70, 0), 0.11, Vector2(1.12, 0.9))


## « parade » ou « esquive », à appeler au moment exact de l'appui.
func defendre(geste: String) -> void:
	if coup.is_empty() or coup.fait or coup.defense or horloge < _verrou:
		return
	var miens: Array = coup.cibles.filter(a_moi)
	var reste: float = coup.impact - horloge
	if reste > 1.2 or not miens:
		return
	if reste <= (PARADE if geste == "parade" else ESQUIVE) and reste >= -TOLERANCE:
		coup.defense = "parfaite" if geste == "parade" and absf(reste) <= PARADE_PARFAITE else geste
		if geste == "esquive":
			Sons.jouer("esquive")
			for t: Combattant in miens:
				t.poser(-0.12, Vector2(-85, -46), 0.13)
	else:
		_verrou = horloge + 0.4
		for t: Combattant in miens:
			interface.texte(t, "Trop tôt", "or")


## Applique un coup à un héros. Renvoie vrai s'il a été paré.
func _resoudre(t: Combattant, geste: String) -> bool:
	if geste == "":
		blesser(coup.par, t, coup.degats, Color("fff3c0"), coup.degats > 20)
		return false
	if geste == "esquive":
		stats.esquives += 1
		interface.texte(t, "Esquive", "vert")
		if not a_moi(t):
			t.poser(-0.12, Vector2(-85, -46), 0.1)
	else:
		stats.parades += 1
		t.pa_bonus = mini(2, t.pa_bonus + 1)
		var p := t.milieu() + Vector2(75, -10)
		t.poser(0.02, Vector2(14, 0), 0.05, Vector2.ONE, Combattant.GARDE)
		if geste == "parfaite":
			stats.parfaites += 1
			Sons.jouer("parfaite")
			effets.explosion(p, Color("fff2a0"), 1.1)
			interface.texte(t, "Parade parfaite", "or")
			interface.flash()
			_secousse = 9
			ralentir(0.16)
		else:
			Sons.jouer("parade")
			effets.onde(p, Color("d6f0ff"), 1.0)
			effets.etincelles(p, Color("bfe6ff"), 20)
			interface.texte(t, "Parade", "vert")
			ralentir(0.07)
	create_tween().tween_callback(t.poser.bind(0.0)).set_delay(0.25)
	return geste != "esquive"


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not coup.is_empty():
		if e.physical_keycode == KEY_E:
			defendre("parade")
			get_viewport().set_input_as_handled()
		elif e.physical_keycode == KEY_SPACE:
			defendre("esquive")
			get_viewport().set_input_as_handled()


# ---------- Mouvements, caméra, temps ----------

func attendre(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _aller(u: Combattant, but: Vector2, duree: float) -> void:
	u.poser((0.04 if u.heros else 0.1) * signf(but.x - u.position.x) * u.sens(), Vector2.ZERO, 0.1, Vector2.ONE, Combattant.COURSE if u.heros and but.x > u.position.x else {})
	var a := create_tween()
	a.tween_property(u, "position", but, duree).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await a.finished
	u.poser(0, Vector2.ZERO, 0.08)


func cadrer(x := 640.0, zoom := 1.0) -> void:
	_vue_but = Vector3(x, 360 if zoom == 1.0 else 400, zoom)


## Ralentit tout un court instant, pour donner du poids aux coups.
func ralentir(secondes: float) -> void:
	Engine.time_scale = 0.08 * vitesse_jeu
	await get_tree().create_timer(secondes / vitesse_jeu, true, false, true).timeout
	Engine.time_scale = vitesse_jeu


func _process(d: float) -> void:
	horloge += d
	_vue = _vue.lerp(_vue_but, 1.0 - exp(-7.0 * d))
	_secousse = move_toward(_secousse, 0.0, d * 45.0)
	var z := _vue.z
	var demi := Vector2(640, 360)
	var vise := Vector2(clampf(_vue.x, 640 / z - 34, 1280 - 640 / z + 34), clampf(_vue.y, 360 / z - 18, 720 - 360 / z + 18))
	_monde.scale = Vector2.ONE * z
	_monde.position = demi - vise * z + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _secousse
	if not coup.is_empty() and not coup.fait and horloge >= coup.impact + (TOLERANCE if coup.defense == "" else 0.0):
		coup.fait = true
		for t: Combattant in coup.cibles:
			if a_moi(t):
				_publier(_cle_defense(t), coup.defense)


func _exit_tree() -> void:
	Engine.time_scale = 1.0
