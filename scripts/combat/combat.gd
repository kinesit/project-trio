class_name Combat
extends Node3D
## Le combat au tour par tour. Les règles sont ici ; l'affichage est dans combat_interface.gd.

signal choix_fait(sort: Sort, cible: Combattant)
signal coup_resolu

const PA_PAR_TOUR := 5
## Défense active, en secondes autour de l'impact.
const PARADE := 0.13
const PARADE_PARFAITE := 0.055
const ESQUIVE := 0.3
const TOLERANCE := 0.06

const PLACES_HEROS: Array[Vector3] = [Vector3(-2.1, 0, 1.6), Vector3(-6, 0, 0.3), Vector3(-4.6, 0, -2.2)]
const PLACES_MONSTRES := {
	1: [Vector3(3.9, 0, -0.2)],
	2: [Vector3(2.9, 0, 1.1), Vector3(4.9, 0, -0.9)],
	3: [Vector3(2.5, 0, 1.5), Vector3(4, 0, -1.9), Vector3(5.6, 0, 0.2)],
	4: [Vector3(2.2, 0, 1.6), Vector3(3.2, 0, -1.6), Vector3(4.8, 0, 1.2), Vector3(6, 0, -1.2)],
}

@export var potion: Sort
@export var plume: Sort
## Utilisée quand on lance cette scène seule avec F6.
@export var rencontre_test: Rencontre

var rencontre: Rencontre
var unites: Array[Combattant] = []
var actif: Combattant
## Vrai quand le jeu attend que le joueur choisisse une action.
var attend_choix := false
var stats := {"parades": 0, "parfaites": 0, "esquives": 0, "combos": 0}
var horloge := 0.0
## Vitesse normale du jeu ; le robot de test l'accélère.
static var vitesse_jeu := 1.0
var fini := false
## Coup ennemi en cours : {par, cibles, impact, degats, defense, fait}.
var coup := {}
var _coups_tous_pares := false
var _verrou := 0.0
var _secousse := 0.0
var _vue := Vector3(0, 1.5, 1.25)
var _vue_but := Vector3(0, 1.5, 1.0)

@onready var camera: Camera3D = $Camera
@onready var effets: Effets = $Effets
@onready var interface: CombatInterface = $Interface


func _ready() -> void:
	effets.camera = camera
	rencontre = Partie.rencontre
	if rencontre == null:
		rencontre = rencontre_test
		Partie.niveau_monstres = rencontre.niveau_conseille
	if rencontre.decor:
		add_child(rencontre.decor.instantiate())
	_placer()
	interface.preparer(self)
	_derouler()


func _placer() -> void:
	var classes := Partie.classes()
	for i in classes.size():
		var c := classes[i]
		var niveau := Partie.niveau_de(Partie.equipe[i])
		var u := _creer(c.nom, c.modele, PLACES_HEROS[i], roundi(c.pv * Partie.vigueur(niveau)), c.vitesse, Partie.puissance(niveau), true)
		u.niveau = niveau
		u.couleur = c.couleur
		u.sorts = c.sorts_appris(niveau)
		if niveau == Partie.NIVEAU_MAX:
			u.perso.montrer_aura(c.couleur)
	var renfort := _renfort()
	var places: Array = PLACES_MONSTRES[clampi(rencontre.monstres.size(), 1, 4)]
	for i in mini(rencontre.monstres.size(), 4):
		var m := rencontre.monstres[i]
		var u := _creer(m.nom, m.modele, places[i], roundi(m.pv * rencontre.force_pv * renfort), m.vitesse, rencontre.force_degats * renfort, false)
		u.boss = m.boss
		u.attaques = m.attaques
		u.couleur = Color("4b2a3a")
		u.perso.rotation.y = u.angle()


## Ce qui rend les monstres plus forts quand ils sont mis au niveau de l'équipe.
func _renfort() -> float:
	return Partie.force(Partie.niveau_monstres) / Partie.force(rencontre.niveau_conseille)


func _creer(nom: String, modele: PackedScene, place: Vector3, pv: int, vitesse: float, puissance: float, heros: bool) -> Combattant:
	var u := Combattant.new()
	u.nom = nom
	u.heros = heros
	u.place = place
	u.pv = pv
	u.pv_max = pv
	u.vitesse = vitesse
	u.puissance = puissance
	u.prochain = 100.0 / vitesse * randf_range(0.7, 1.0)
	u.perso = modele.instantiate()
	add_child(u.perso)
	u.perso.position = place
	u.perso.rotation.y = u.angle()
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


# ---------- Déroulement ----------

func _derouler() -> void:
	interface.annoncer(rencontre.nom, "or")
	await attendre(1.2)
	while true:
		var file := unites.filter(func(u: Combattant) -> bool: return u.vivant())
		file.sort_custom(func(a: Combattant, b: Combattant) -> bool: return a.prochain < b.prochain)
		actif = file[0]
		actif.prochain += 100.0 / actif.vitesse
		interface.actualiser()
		if actif.heros:
			await _tour_heros(actif)
		else:
			await _tour_monstre(actif)
		cadrer()
		await attendre(0.25)
		if not vivants(true):
			await _defaite()
			return
		if not vivants(false):
			await _victoire()
			return


func _tour_heros(u: Combattant) -> void:
	u.protege = false
	u.perso.garde = false
	u.pa = PA_PAR_TOUR + u.pa_bonus
	u.pa_bonus = 0
	cadrer(0, 1.03)
	await _aller(u, u.place + Vector3(0.7, 0, 0), 0.25)
	while u.vivant() and vivants(false) and actions(u).any(func(s: Sort) -> bool: return utilisable(u, s)):
		attend_choix = true
		interface.demander(u)
		var choix: Array = await choix_fait
		if choix[0] == null:
			break
		await _executer(u, choix[0], choix[1])
		await attendre(0.12)
	u.pa = 0
	if u.vivant():
		await _aller(u, u.place, 0.25)


func actions(u: Combattant) -> Array[Sort]:
	var l := u.sorts.duplicate()
	l.append_array([potion, plume])
	return l


func stock(s: Sort) -> int:
	return Partie.potions if s.objet == "potion" else Partie.plumes


func utilisable(u: Combattant, s: Sort) -> bool:
	if u.pa < s.pa or (s.objet and stock(s) <= 0):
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
	choix_fait.emit(sort, cible)


# ---------- Actions des héros ----------

func _executer(u: Combattant, s: Sort, t: Combattant) -> void:
	u.pa -= s.pa
	if s.objet == "potion":
		Partie.potions -= 1
	elif s.objet == "plume":
		Partie.plumes -= 1
	u.perso.occupe = true
	interface.annoncer(s.nom)
	interface.actualiser()
	var inflige := 0
	# Au contact, le héros court jusqu'à sa cible.
	var contact := s.animation in [Sort.Animation_.COUP, Sort.Animation_.COUP_LOURD, Sort.Animation_.DEUX_COUPS]
	if contact:
		cadrer(1.6, 1.32)
		await _aller(u, t.place + Vector3(-2.1 if t.boss else -1.45, 0, 0.1), 0.32)
	else:
		cadrer(0.6, 1.1)
	match s.animation:
		Sort.Animation_.PROTECTION:
			Sons.jouer("parade")
			for h in _allies_vises(u, s, t):
				h.protege = true
				h.perso.garde = true
				h.perso.poser(Poses.GARDE, 0.18)
				effets.cercle(h.pieds(), s.couleur, 1.4)
				effets.onde(h.perso.milieu(), s.couleur)
				effets.halo(h.pieds(), s.couleur)
			interface.actualiser()
			await attendre(0.5)
		Sort.Animation_.SOIN, Sort.Animation_.OBJET:
			u.perso.poser(Poses.BRAS_LEVES, 0.25)
			await attendre(0.25)
			var soignes := _allies_vises(u, s, t)
			for h in soignes:
				effets.cercle(h.pieds(), s.couleur)
				effets.halo(h.pieds(), s.couleur)
			await attendre(0.3)
			if s.cible == Sort.Cible.ALLIE_A_TERRE:
				await _relever(t)
			else:
				for h in soignes:
					# Un objet soigne selon le niveau de celui qui le reçoit.
					soigner(h, roundi(s.soin * (Partie.force(h.niveau) if s.objet else u.puissance)))
			await attendre(0.35)
		_:
			inflige = await _attaquer(u, s, t)
	if s.vol_de_vie > 0.0 and inflige > 0 and u.vivant():
		soigner(u, roundi(inflige * s.vol_de_vie))
	await attendre(0.2)
	u.perso.poser({}, 0.2)
	if contact or s.animation in [Sort.Animation_.TOURBILLON, Sort.Animation_.DISPARITION]:
		cadrer(0, 1.03)
		await _aller(u, u.place + Vector3(0.7, 0, 0), 0.3)
	else:
		await attendre(0.2)
	u.perso.occupe = false


## Joue l'animation d'un sort offensif et renvoie les dégâts infligés.
func _attaquer(u: Combattant, s: Sort, t: Combattant) -> int:
	var p := u.perso
	var c := s.couleur
	var tous := vivants(false)
	var victimes := tous
	if t:
		victimes = [t]
	match s.animation:
		Sort.Animation_.COUP:
			p.poser(Poses.ARME_LEVEE, 0.17, Tween.EASE_OUT)
			await attendre(0.17)
			p.poser(Poses.COUP, 0.09, Tween.EASE_IN)
			await attendre(0.05)
			effets.entaille(t.perso.milieu(), c, -0.6)
		Sort.Animation_.COUP_LOURD:
			p.poser(Poses.DEUX_MAINS, 0.28, Tween.EASE_OUT)
			await attendre(0.36)
			p.poser(Poses.ABATTRE, 0.1, Tween.EASE_IN)
			await attendre(0.06)
			effets.entaille(t.perso.milieu(), c, -PI / 2, 1.9)
			effets.cercle(t.pieds(), c, 1.2, 0.5)
			effets.explosion(t.perso.milieu(), c)
		Sort.Animation_.DEUX_COUPS:
			p.poser(Poses.ARME_LEVEE, 0.17, Tween.EASE_OUT)
			await attendre(0.17)
			p.poser(Poses.COUP, 0.08, Tween.EASE_IN)
			await attendre(0.04)
			effets.entaille(t.perso.milieu(), c, -0.75, 1.8)
			var premier := await _toucher(u, s, victimes, 0.5, false)
			if not t.vivant():
				return premier
			await attendre(0.1)
			p.poser(Poses.ARME_LEVEE_2, 0.13, Tween.EASE_OUT)
			await attendre(0.13)
			p.poser(Poses.COUP_2, 0.08, Tween.EASE_IN)
			await attendre(0.04)
			effets.entaille(t.perso.milieu(), c, 0.75 + PI, 1.8)
			effets.explosion(t.perso.milieu(), c)
			return premier + await _toucher(u, s, victimes, 0.5)
		Sort.Animation_.TOURBILLON:
			cadrer(1.6, 1.1)
			await _aller(u, Vector3(2, 0, 0), 0.32)
			p.poser(Poses.TOURNOYER, 0.15)
			Sons.jouer("esquive")
			create_tween().tween_property(p, "rotation:y", u.angle() - TAU * 3, 0.45)
			for i in 3:
				effets.entaille(p.milieu(), c, i * 2.1, 2.6)
				await attendre(0.14)
			p.rotation.y = u.angle()
		Sort.Animation_.DISPARITION:
			effets.etincelles(p.milieu(), Color("3a2148"), 26, 4.0, 0.12)
			Sons.jouer("esquive")
			p.visible = false
			cadrer(t.place.x, 1.4)
			await attendre(0.3)
			p.position = t.place + Vector3(2.2 if t.boss else 1.3, 0, -0.1)
			p.rotation.y = -u.angle()
			p.visible = true
			p.poser(Poses.ARME_LEVEE, 0.12, Tween.EASE_OUT)
			await attendre(0.12)
			p.poser(Poses.COUP, 0.07, Tween.EASE_IN)
			await attendre(0.04)
			for a in [-0.2, 0.5, -0.9]:
				effets.entaille(t.perso.milieu(), c, a, 2.1)
			var total := await _toucher(u, s, victimes)
			await attendre(0.15)
			p.rotation.y = u.angle()
			return total
		Sort.Animation_.PROJECTILE:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c)
			p.poser(Poses.INCANTER, 0.25, Tween.EASE_OUT)
			await attendre(0.32)
			p.poser(Poses.LANCER, 0.1, Tween.EASE_IN)
			effets.projectile(p.main_3d(), t.perso.milieu(), c, 0.15 + s.degats * 0.008, 0.32, 0.5)
			await attendre(0.32)
			effets.explosion(t.perso.milieu(), c, 0.7 + s.degats * 0.04)
		Sort.Animation_.GLACE:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c, 1.6)
			p.poser(Poses.INCANTER, 0.3, Tween.EASE_OUT)
			await attendre(0.3)
			cadrer(2.2, 1.12)
			p.poser(Poses.ABATTRE, 0.12, Tween.EASE_IN)
			for v in victimes:
				effets.cercle(v.pieds(), c, 1.9 if v.boss else 1.1)
				effets.pics(v.pieds(), Color("c9f4ff"), Color("79cdf2"), 1.2 if v.boss else 0.65)
			await attendre(0.16)
		Sort.Animation_.PICS:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c, 1.4)
			p.poser(Poses.DEUX_MAINS, 0.28, Tween.EASE_OUT)
			await attendre(0.3)
			p.poser(Poses.ABATTRE, 0.1, Tween.EASE_IN)
			_secousse = 0.2
			for v in victimes:
				effets.cercle(v.pieds(), c, 1.9 if v.boss else 1.2)
				effets.pics(v.pieds(), c.lightened(0.25), c.darkened(0.2), 1.2 if v.boss else 0.7)
				effets.etincelles(v.pieds(), c, 20, 6.0, 0.12)
			await attendre(0.16)
		Sort.Animation_.VAGUE:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c, 1.5)
			p.poser(Poses.ARME_LEVEE, 0.26, Tween.EASE_OUT)
			await attendre(0.3)
			p.poser(Poses.COUP, 0.1, Tween.EASE_IN)
			cadrer(1.6, 1.08)
			effets.vague(u.place.x + 1.2, 7.0, c, 0.55)
			await attendre(0.4)
		Sort.Animation_.TORNADE:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c, 1.5)
			p.poser(Poses.BRAS_LEVES, 0.3, Tween.EASE_OUT)
			await attendre(0.35)
			cadrer(2.2, 1.12)
			for v in victimes:
				effets.cercle(v.pieds(), c, 2.0 if v.boss else 1.3, 1.2)
				effets.tornade(v.pieds(), c, 1.5 if v.boss else 0.95, v.perso.hauteur * 1.35)
			await attendre(0.75)
			p.poser(Poses.LANCER, 0.1, Tween.EASE_IN)
		Sort.Animation_.RAYON:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c, 1.5, 1.2)
			p.poser(Poses.INCANTER, 0.35, Tween.EASE_OUT)
			await attendre(0.45)
			p.poser(Poses.LANCER, 0.08, Tween.EASE_IN)
			effets.rayon(p.milieu() + Vector3(0.6, 0.2, 0), t.perso.milieu(), c)
			effets.explosion(t.perso.milieu(), c, 1.8)
			interface.flash()
			Sons.jouer("tonnerre")
			await attendre(0.08)
		Sort.Animation_.METEORES:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c, 1.8, 1.4)
			p.poser(Poses.BRAS_LEVES, 0.35, Tween.EASE_OUT)
			await attendre(0.4)
			cadrer(2.5, 1.06)
			for i in 4:
				for v in victimes:
					var chute := v.pieds() + Vector3(randf_range(-0.8, 0.8), 0.3, randf_range(-0.6, 0.6))
					effets.projectile(chute + Vector3(-3, 8, -1), chute, c, 0.34, 0.3)
				await attendre(0.13)
				_secousse = 0.18
			await attendre(0.17)
			for v in victimes:
				effets.explosion(v.perso.milieu(), c, 1.7)
			Sons.jouer("tonnerre")
		Sort.Animation_.RAFALE:
			var pluie := 0
			for i in 5:
				p.poser(Poses.BANDER, 0.1, Tween.EASE_OUT)
				await attendre(0.12)
				p.poser(Poses.DECOCHER, 0.05, Tween.EASE_IN)
				Sons.jouer("esquive")
				effets.fleche(p.main_3d(true), t.perso.milieu() + Vector3(0, randf_range(-0.4, 0.4), 0), c, 0.16)
				await attendre(0.16)
				pluie += await _toucher(u, s, victimes, 0.2, i == 4)
				if not t.vivant():
					break
			return pluie
		Sort.Animation_.LAME_GEANTE:
			Sons.jouer("combo")
			effets.cercle(u.pieds(), c, 2.0, 1.6)
			effets.colonne(u.pieds(), c, 0.9, 7.0, 0.9)
			effets.halo(u.pieds(), c, 24)
			p.poser(Poses.DEUX_MAINS, 0.4, Tween.EASE_OUT)
			await attendre(0.5)
			cadrer(2.4, 1.02)
			var centre := Vector3.ZERO
			for v in victimes:
				centre += v.pieds() / victimes.size()
			effets.cercle(centre, c, 3.2, 1.4)
			effets.lame_geante(centre, c, 0.75)
			await attendre(0.62)
			p.poser(Poses.ABATTRE, 0.1, Tween.EASE_IN)
			await attendre(0.1)
			_secousse = 0.5
			for v in victimes:
				effets.explosion(v.perso.milieu(), c, 2.4)
				effets.colonne(v.pieds(), c, 1.3, 7.0)
			effets.etincelles(centre + Vector3.UP * 0.5, c, 50, 10.0, 0.14)
			interface.flash()
			Sons.jouer("tonnerre")
		Sort.Animation_.ECLAIR:
			Sons.jouer("magie")
			effets.cercle(u.pieds(), c)
			effets.cercle(t.pieds(), c, 1.5)
			p.poser(Poses.BRAS_LEVES, 0.35, Tween.EASE_OUT)
			await attendre(0.5)
			p.poser(Poses.LANCER, 0.1, Tween.EASE_IN)
			effets.eclair(t.perso.milieu())
			effets.colonne(t.pieds(), c, 0.9, 8.0, 0.3)
			effets.explosion(t.perso.milieu(), c, 1.4)
			interface.flash()
			Sons.jouer("tonnerre")
		Sort.Animation_.DRAIN:
			Sons.jouer("magie")
			effets.cercle(t.pieds(), c)
			p.poser(Poses.LANCER, 0.25, Tween.EASE_OUT)
			await attendre(0.3)
			for i in 4:
				effets.projectile(t.perso.milieu(), p.milieu(), c, 0.12, 0.4 + i * 0.06, 0.3 + i * 0.2)
		Sort.Animation_.SPHERE:
			Sons.jouer("magie")
			var x := 0.0
			for v in victimes:
				x += v.place.x / victimes.size()
			effets.cercle(u.pieds(), c, 1.8, 1.4)
			p.poser(Poses.DEUX_MAINS, 0.35, Tween.EASE_OUT)
			await attendre(0.35)
			effets.sphere(Vector3(x, 2.1, 1.6), c)
			effets.cercle(Vector3(x, 0, 1.6), c, 2.6)
			await attendre(0.85)
			p.poser(Poses.LANCER, 0.1, Tween.EASE_IN)
			effets.explosion(Vector3(x, 2.1, 1.6), c, 3.2)
			interface.flash()
		Sort.Animation_.FLECHE, Sort.Animation_.DEUX_FLECHES:
			var nombre := 2 if s.animation == Sort.Animation_.DEUX_FLECHES else 1
			var somme := 0
			for i in nombre:
				p.poser(Poses.BANDER, 0.26 if i == 0 else 0.15, Tween.EASE_OUT)
				await attendre(0.3 if i == 0 else 0.18)
				p.poser(Poses.DECOCHER, 0.06, Tween.EASE_IN)
				Sons.jouer("esquive")
				effets.fleche(p.main_3d(true), t.perso.milieu(), c)
				await attendre(0.22)
				somme += await _toucher(u, s, victimes, 1.0 / nombre, i == nombre - 1)
				if not t.vivant():
					break
			return somme
		Sort.Animation_.PLUIE:
			var tir := Poses.BANDER.duplicate()
			tir.merge({"arl": -2.5, "arm": -2.3, "lean": -0.3}, true)
			p.poser(tir, 0.26, Tween.EASE_OUT)
			await attendre(0.3)
			Sons.jouer("esquive")
			for i in 3:
				effets.fleche(p.main_3d(true), u.place + Vector3(2 + i * 0.5, 9, -1), c, 0.3)
			await attendre(0.3)
			cadrer(2.5, 1.1)
			for v in victimes:
				effets.cercle(v.pieds(), c, 1.8 if v.boss else 1.0)
			for i in 5:
				for v in victimes:
					var sol := v.pieds() + Vector3(randf_range(-0.7, 0.7), 0.2, randf_range(-0.6, 0.6))
					effets.fleche(sol + Vector3(-1.6, 7, 0), sol, c, 0.2)
				await attendre(0.08)
			await attendre(0.12)
		Sort.Animation_.MARQUER:
			p.poser(Poses.LANCER, 0.2, Tween.EASE_OUT)
			await attendre(0.2)
			effets.onde(t.perso.milieu(), c, 1.6)
			effets.cercle(t.pieds(), c, 1.3)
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
			total += blesser(u, t, s.degats * part, s.couleur, s.degats > 30)
		if not t.vivant() or not dernier:
			continue
		# Combos : un état posé par un héros, exploité par un autre.
		if s.degats:
			var classe := u.perso.pose_repos
			if classe in ["mage", "chevalier_mage"] and t.etats.has(Sort.Etat.BRISE):
				combos.append([Sort.Etat.BRISE, t])
			if classe == "rodeuse" and t.etats.has(Sort.Etat.EN_FEU):
				combos.append([Sort.Etat.EN_FEU, t])
			if classe == "guerrier" and t.etats.has(Sort.Etat.MARQUE) and _heros("rodeuse"):
				combos.append([Sort.Etat.MARQUE, t])
			if classe == "mage" and t.etats.has(Sort.Etat.ENSABLE):
				combos.append([Sort.Etat.ENSABLE, t])
			if classe == "chevalier_mage" and t.etats.has(Sort.Etat.RALENTI) and s.etat != Sort.Etat.RALENTI:
				combos.append([Sort.Etat.RALENTI, t])
		if s.etat != Sort.Etat.AUCUN and not t.etats.has(s.etat):
			t.etats[s.etat] = 3
			interface.texte(t, CombatInterface.NOMS_ETATS[s.etat], "or")
			if s.etat == Sort.Etat.RALENTI:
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
			effets.cercle(t.pieds(), Color("c9a0ff"), 1.8)
			await attendre(0.3)
			effets.explosion(t.perso.milieu(), Color("c9a0ff"), 2.0)
			effets.colonne(t.pieds(), Color("a93dff"), 1.0, 6.0)
			blesser(u, t, 30, Color("c9a0ff"), true)
		Sort.Etat.EN_FEU:
			interface.annoncer("Combo : Flèche ardente", "or")
			effets.cercle(t.pieds(), Color("ff8a3c"), 2.6)
			await attendre(0.3)
			for v in vivants(false):
				effets.explosion(v.perso.milieu(), Color("ff8a3c"), 1.8)
				effets.colonne(v.pieds(), Color("ff5a1e"), 1.0, 4.0)
				blesser(u, v, 18, Color("ff8a3c"), true)
		Sort.Etat.ENSABLE:
			interface.annoncer("Combo : Éclats de verre", "or")
			effets.cercle(t.pieds(), Color("ffe2a0"), 1.8)
			await attendre(0.3)
			effets.pics(t.pieds(), Color("fff6d8"), Color("9fe8f0"), 0.8)
			effets.explosion(t.perso.milieu(), Color("bff4ff"), 1.8)
			blesser(u, t, 28, Color("bff4ff"), true)
		Sort.Etat.RALENTI:
			interface.annoncer("Combo : Sables mouvants", "or")
			effets.cercle(t.pieds(), Color("e8b862"), 2.0)
			effets.tornade(t.pieds(), Color("e8b862"), 1.3, 2.6, 0.7)
			await attendre(0.5)
			blesser(u, t, 26, Color("e8b862"), true)
		Sort.Etat.MARQUE:
			var r := _heros("rodeuse")
			interface.annoncer("Combo : Tir d'exécution", "or")
			r.perso.occupe = true
			r.perso.poser(Poses.BANDER, 0.2)
			await attendre(0.22)
			r.perso.poser(Poses.DECOCHER, 0.05)
			effets.fleche(r.perso.main_3d(true), t.perso.milieu(), Color("ff5a7a"))
			await attendre(0.22)
			effets.explosion(t.perso.milieu(), Color("ff5a7a"), 1.5)
			blesser(r, t, 28, Color("ff5a7a"), true)
			r.perso.poser({}, 0.15)
			await attendre(0.15)
			r.perso.occupe = false
	await attendre(0.25)


func _heros(classe: String) -> Combattant:
	for u in vivants(true):
		if u.perso.pose_repos == classe:
			return u
	return null


func blesser(par: Combattant, t: Combattant, degats: float, couleur := Color("fff3c0"), fort := false) -> int:
	var v := degats * (par.puissance if par else 1.0) * randf_range(0.93, 1.07)
	if t.etats.has(Sort.Etat.MARQUE):
		v *= 1.2
	if par and par.etats.has(Sort.Etat.ENSABLE):
		v *= 0.85
	if t.protege:
		v *= 0.5
	var pv := maxi(1, roundi(v))
	t.pv = maxi(0, t.pv - pv)
	interface.texte(t, "-%d" % pv, "rouge" if t.heros else ("or" if fort else ""))
	effets.etincelles(t.perso.milieu(), couleur, 26 if fort else 12, 7.0 if fort else 5.0)
	Sons.jouer("blesse" if t.heros else "coup")
	_secousse = 0.22 if fort else 0.1
	ralentir(0.12 if fort else 0.06)
	if t.vivant():
		_tressaillir(t)
	else:
		t.etats.clear()
		t.protege = false
		_tomber(t)
	interface.actualiser()
	return pv


func soigner(t: Combattant, pv: int) -> void:
	pv = mini(pv, t.pv_max - t.pv)
	t.pv += pv
	interface.texte(t, "+%d" % pv, "vert")
	effets.etincelles(t.perso.milieu(), Color("9dff9a"), 16, 3.0)
	Sons.jouer("soin")
	interface.actualiser()


func _relever(t: Combattant) -> void:
	t.pv = roundi(t.pv_max / 2.0)
	t.prochain = actif.prochain + 50.0 / t.vitesse
	effets.colonne(t.pieds(), Color("ffe9a0"), 0.9, 6.0, 0.8)
	var a := create_tween().set_parallel()
	a.tween_property(t.perso, "rotation:z", 0.0, 0.4)
	a.tween_property(t.perso, "position:y", 0.0, 0.4)
	await attendre(0.4)
	t.perso.occupe = false
	interface.texte(t, "Debout !", "vert")
	Sons.jouer("soin")
	interface.actualiser()


# ---------- Tour d'un monstre et défense active ----------

func _tour_monstre(u: Combattant) -> void:
	if u.etats.has(Sort.Etat.EN_FEU):
		effets.colonne(u.pieds(), Color("ff7a2e"), 0.6, 2.4, 0.4)
		blesser(null, u, (14 if u.boss else 9) * Partie.force(Partie.niveau_equipe()), Color("ff7a2e"))
		await attendre(0.4)
		if not u.vivant():
			return
	for e in u.etats.keys():
		u.etats[e] -= 1
		if u.etats[e] <= 0:
			u.etats.erase(e)
	interface.actualiser()
	var blesse := u.pv < u.pv_max / 2.0
	var a: Attaque = u.attaques.filter(func(x: Attaque) -> bool: return blesse or not x.si_blesse).pick_random()
	var heros := vivants(true)
	var cible: Combattant = heros.pick_random()
	var proteges := heros.filter(func(h: Combattant) -> bool: return h.protege)
	if proteges:
		cible = proteges.pick_random()
	u.perso.occupe = true
	interface.annoncer(a.nom + (" (tous)" if a.touche_tous else ""), "rouge")
	interface.montrer_defense(true)
	if not Partie.explications_vues:
		Partie.explications_vues = true
		await interface.expliquer_defense()
	if a.touche_tous:
		cadrer(-1.4, 1.12)
		await _aller(u, Vector3(0.9, 0, 0), 0.4)
	else:
		cadrer(cible.place.x + 1.2, 1.4)
		await _aller(u, cible.place + Vector3(2.35 if u.boss else 1.5, 0, 0.05), 0.4)
	_coups_tous_pares = true
	for elan in a.rythme:
		var touches: Array[Combattant] = [cible]
		if a.touche_tous:
			touches = vivants(true)
		if not touches or not touches[0].vivant():
			break
		coup = {"par": u, "cibles": touches, "impact": horloge + elan, "defense": "", "parfaite": false, "fait": false,
			"degats": a.degats * (1.12 if u.boss and blesse else 1.0)}
		_elan(u, elan, a.touche_tous)
		await coup_resolu
		if a.touche_tous:
			_secousse = 0.25
	coup = {}
	interface.montrer_defense(false)
	await attendre(0.3)
	# Tout parer déclenche une contre-attaque.
	if _coups_tous_pares and vivants(true):
		interface.annoncer("Contre-attaque", "or")
		Sons.jouer("combo")
		var riposte: Array[Combattant] = [cible]
		if a.touche_tous:
			riposte = vivants(true)
		for h in riposte:
			if not u.vivant():
				break
			h.perso.occupe = true
			h.perso.poser(Poses.ARME_LEVEE, 0.12)
			await attendre(0.12)
			h.perso.poser(Poses.COUP, 0.08, Tween.EASE_IN)
			await attendre(0.08)
			effets.entaille(u.perso.milieu(), h.couleur, -0.6, 1.5)
			blesser(h, u, 14 if a.touche_tous else 26, h.couleur, true)
			await attendre(0.1)
			h.perso.poser({}, 0.12)
			await attendre(0.12)
			h.perso.occupe = false
	if u.vivant():
		u.perso.poser({}, 0.15)
		await _aller(u, u.place, 0.38)
	u.perso.occupe = false


## L'élan prend presque toute la durée ; le coup part dans les 0,13 dernières secondes.
func _elan(u: Combattant, duree: float, saute: bool) -> void:
	var haut := 0.7 if saute else 0.0
	u.perso.poser({"arm": -2.6, "arl": -2.6 if u.boss or saute else -0.6, "lean": -0.38, "dy": haut, "turn": -0.35}, duree * 0.55, Tween.EASE_OUT)
	await attendre(duree - 0.13)
	if u.vivant():
		u.perso.poser({"arm": -0.5, "arl": -0.6, "lean": 0.62, "turn": 0.3, "dy": -0.05}, 0.13, Tween.EASE_IN)


## « parade » ou « esquive », à appeler au moment exact de l'appui.
func defendre(geste: String) -> void:
	if coup.is_empty() or coup.fait or coup.defense or horloge < _verrou:
		return
	var reste: float = coup.impact - horloge
	if reste > 1.2:
		return
	if reste <= (PARADE if geste == "parade" else ESQUIVE) and reste >= -TOLERANCE:
		coup.defense = geste
		coup.parfaite = geste == "parade" and absf(reste) <= PARADE_PARFAITE
		if geste == "esquive":
			Sons.jouer("esquive")
		for t: Combattant in coup.cibles:
			if geste == "esquive":
				_bondir(t)
			else:
				t.perso.occupe = true
				t.perso.poser(Poses.PARADE, 0.05)
	else:
		_verrou = horloge + 0.4
		for t: Combattant in coup.cibles:
			interface.texte(t, "Trop tôt", "or")


func _resoudre_coup() -> void:
	coup.fait = true
	for t: Combattant in coup.cibles:
		if coup.defense == "":
			_coups_tous_pares = false
			blesser(coup.par, t, coup.degats, Color("fff3c0"), coup.degats > 30)
		elif coup.defense == "esquive":
			_coups_tous_pares = false
			stats.esquives += 1
			interface.texte(t, "Esquive", "vert")
		else:
			stats.parades += 1
			t.pa_bonus = mini(2, t.pa_bonus + 1)
			var p := t.perso.milieu() + Vector3(0.5, 0.2, 0.2)
			if coup.parfaite:
				stats.parfaites += 1
				Sons.jouer("parfaite")
				effets.etincelles(p, Color("fff6b0"), 34, 8.0)
				effets.onde(p, Color("fff2a0"), 3.0)
				interface.texte(t, "Parade parfaite", "or")
				interface.flash()
				_secousse = 0.16
				ralentir(0.17)
			else:
				Sons.jouer("parade")
				effets.etincelles(p, Color("bfe6ff"))
				effets.onde(p, Color("d6f0ff"), 1.6)
				interface.texte(t, "Parade", "vert")
				ralentir(0.07)
			_relacher(t)
	interface.actualiser()
	coup_resolu.emit()


func _relacher(t: Combattant) -> void:
	await attendre(0.25)
	if t.vivant():
		t.perso.poser({}, 0.15)
		await attendre(0.15)
		t.perso.occupe = false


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


## Déplace un personnage au sol, en courant.
func _aller(u: Combattant, but: Vector3, duree: float) -> void:
	var a := create_tween()
	a.tween_property(u.perso, "position", but, duree).set_trans(Tween.TRANS_SINE)
	u.perso.marche = 1.0
	await a.finished
	u.perso.marche = 0.0
	if u.perso.os.has("legL"):
		u.perso.os.legL.rotation.x = u.perso.repos.ll
		u.perso.os.legR.rotation.x = u.perso.repos.lr


func _bondir(t: Combattant) -> void:
	var a := create_tween()
	a.tween_method(func(k: float) -> void:
		t.perso.position = t.place + Vector3(-1.05, 0.45, 0) * sin(k * PI), 0.0, 1.0, 0.42)


func _tressaillir(t: Combattant) -> void:
	var x := t.perso.position.x
	var sens := -0.35 if t.heros else 0.35
	create_tween().tween_method(func(k: float) -> void:
		t.perso.position.x = x + sens * sin(k * PI), 0.0, 1.0, 0.22)


func _tomber(t: Combattant) -> void:
	t.perso.occupe = true
	var a := create_tween().set_parallel()
	if t.heros:
		a.tween_property(t.perso, "rotation:z", 1.45, 0.45).set_ease(Tween.EASE_OUT)
		a.tween_property(t.perso, "position", t.place + Vector3(0, 0.25, 0), 0.45)
	else:
		effets.etincelles(t.perso.milieu(), Color("fff0c0"), 22)
		a.tween_property(t.perso, "scale", Vector3.ONE * 0.01, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		a.chain().tween_property(t.perso, "visible", false, 0.0)


func cadrer(x := 0.0, zoom := 1.0) -> void:
	_vue_but = Vector3(x, 1.5, zoom)


## Ralentit tout un court instant, pour donner du poids aux coups.
func ralentir(secondes: float) -> void:
	Engine.time_scale = 0.08 * vitesse_jeu
	get_tree().create_timer(secondes, true, false, true).timeout.connect(func() -> void: Engine.time_scale = vitesse_jeu)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	horloge += delta
	if not coup.is_empty() and not coup.fait and horloge >= coup.impact + (0.0 if coup.defense else TOLERANCE):
		_resoudre_coup()
	_vue = _vue.lerp(_vue_but, 1.0 - exp(-delta * 4.0))
	_secousse *= exp(-delta * 9.0)
	var ecran := get_viewport().get_visible_rect().size
	var z := 12.6 * maxf(1.0, 1.62 / (ecran.x / ecran.y)) / _vue.z
	camera.position = Vector3(_vue.x + sin(horloge * 90) * _secousse, _vue.y + z * 0.17 + cos(horloge * 110) * _secousse, z)
	camera.look_at(Vector3(_vue.x, _vue.y - 0.75 / _vue.z, 0))


# ---------- Fin ----------

func _victoire() -> void:
	fini = true
	actif = null
	interface.actualiser()
	Sons.jouer("victoire")
	interface.annoncer("Victoire", "or")
	cadrer(-3.6, 1.3)
	for u in vivants(true):
		u.perso.occupe = true
		u.perso.poser(Poses.VICTOIRE.get(u.perso.pose_repos, {}), 0.35)
	await attendre(1.8)
	var x := roundi(_xp() * (0.6 if Partie.gagnees.has(rencontre.resource_path) else 1.0))
	var nouvelles := Partie.gagner_xp(x)
	Partie.pieces += rencontre.pieces
	var texte := "+%d XP, +%d pièces d'or." % [x, rencontre.pieces]
	if Partie.essai:
		texte = "+%d pièces d'or. Pas d'expérience en mode essai." % rencontre.pieces
	if nouvelles:
		texte += "\n\n" + "\n".join(nouvelles) + "\n"
	if rencontre.relique and not Partie.reliques.has(rencontre.relique.resource_path):
		Partie.reliques[rencontre.relique.resource_path] = true
		texte += "\n\nRelique trouvée : %s\n%s\n" % [rencontre.relique.nom, rencontre.relique.description]
	await interface.panneau("Victoire", texte + "\n" + _bilan(), "Continuer")
	Partie.finir_combat(true)


## L'expérience suit le niveau des monstres.
func _xp() -> float:
	return rencontre.xp * float(Partie.xp_requise(Partie.niveau_monstres)) / Partie.xp_requise(rencontre.niveau_conseille)


func _defaite() -> void:
	fini = true
	await attendre(0.8)
	Partie.gagner_xp(roundi(_xp() * 0.25))
	Partie.potions = maxi(Partie.potions, 3)
	Partie.plumes = maxi(Partie.plumes, 1)
	await interface.panneau("Ton équipe est à terre", _bilan() + "\nAstuce : commence par l'esquive, plus facile que la parade.", "Retour à la taverne")
	Partie.finir_combat(false)


func _bilan() -> String:
	return "%d parades, dont %d parfaites. %d esquives. %d combos." % [stats.parades, stats.parfaites, stats.esquives, stats.combos]
