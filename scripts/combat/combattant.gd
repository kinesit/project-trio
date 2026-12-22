class_name Combattant
extends Node2D
## Un héros ou un monstre pendant le combat : ses points de vie, ses états, et son image à l'écran.
## Le point (0, 0) est au sol, entre ses pieds.

## Attitudes des héros, à donner à poser(). Voir Heros2D.pose. Vers l'intérieur, un bras ne dépasse pas -0.3.
const ELAN := {"angle_a": 1.55, "angle_b": -0.25, "buste": -0.13, "flexion": 22.0}
const ELAN_HAUT := {"angle_a": 1.95, "angle_b": -0.7, "buste": -0.2, "flexion": 6.0}
const FRAPPE := {"angle_a": -0.28, "angle_b": -0.55, "buste": 0.24, "flexion": 46.0}
const REVERS := {"angle_a": 0.95, "angle_b": 0.12, "buste": 0.15, "flexion": 34.0}
const INCANTE := {"angle_a": 0.85, "angle_b": -0.75, "buste": -0.12, "flexion": -8.0}
const LANCE := {"angle_a": -0.2, "angle_b": 0.3, "buste": 0.2, "flexion": 26.0}
const COURSE := {"angle_a": 0.7, "angle_b": -0.3, "buste": 0.2, "flexion": 24.0}
const TOUCHE := {"angle_a": 0.45, "angle_b": -0.5, "buste": -0.2, "flexion": 18.0}
const GARDE := {"angle_a": 0.95, "angle_b": -0.6, "buste": -0.05, "flexion": 34.0}
const VICTOIRE := {"angle_a": 1.75, "angle_b": -0.3, "buste": -0.06, "flexion": 0.0}

var nom := ""
var heros := false
var classe := ""
## Numéro du joueur qui dirige ce héros.
var joueur := 1
var niveau := 1
var place := Vector2.ZERO
var pv := 1
var pv_max := 1
var pa := 0
var pa_bonus := 0
## Bonus des objets runiques : PA à chaque tour, part des dégâts rendue en vie, chances de coup critique.
var pa_runes := 0
var vol := 0.0
var critique := 0.0
var vitesse := 10.0
var puissance := 1.0
## Moment de son prochain tour.
var prochain := 0.0
var protege := false
## Multiplie ses dégâts et ses soins jusqu'à la fin de son tour (carte tirée).
var elan_de_chance := 1.0
## Pour le récapitulatif de fin.
var pv_perdus := 0
var pv_soignes := 0
var chutes := 0
var degats_faits := 0
var boss := false
var couleur := Color.WHITE
var sorts: Array[Sort] = []
var attaques: Array[Attaque] = []
## La forme sous laquelle un monstre revient quand il tombe.
var renait: Monstre
## Sort.Etat -> tours restants.
var etats := {}

var hauteur := 300.0
var vole := false
var image: Node2D
var _ombre: Sprite2D
var _temps := randf() * 10.0
var _corps := Node2D.new()


func vivant() -> bool:
	return pv > 0


func milieu() -> Vector2:
	return position + Vector2(0, -hauteur * 0.5 - (30.0 if vole else 0.0))


func sommet() -> Vector2:
	return position + Vector2(0, -hauteur - (30.0 if vole else 0.0))


func sens() -> float:
	return 1.0 if heros else -1.0


func installer(image_: Node2D, hauteur_: float) -> void:
	image = image_
	hauteur = hauteur_
	_ombre = Sprite2D.new()
	_ombre.texture = Effets.halo_doux()
	_ombre.modulate = Color(0.04, 0.02, 0.08, 0.75)
	_ombre.scale = Vector2(hauteur * 0.0052, hauteur * 0.0011)
	_ombre.position.y = -4
	add_child(_ombre)
	add_child(_corps)
	_corps.add_child(image)


## Change d'apparence en plein combat (seconde forme d'un monstre).
func remplacer(image_: Node2D, hauteur_: float) -> void:
	image.queue_free()
	image = image_
	hauteur = hauteur_
	_ombre.scale = Vector2(hauteur * 0.0052, hauteur * 0.0011)
	_corps.add_child(image)


func _process(d: float) -> void:
	_temps += d
	if not vivant():
		return
	if heros:
		_corps.scale.y = 1.0 + sin(_temps * 2.0) * 0.006
	else:
		# Les monstres respirent plus fort ; ceux qui volent flottent.
		var r := sin(_temps * 3.2) * (0.012 if boss else 0.028)
		_corps.scale = Vector2(1.0 - r, 1.0 + r)
		if vole:
			_corps.position.y = -30 + sin(_temps * 4.0) * 9


## Penche et décale l'image. Sert à toutes les attitudes : élan, coup, recul.
func poser(angle: float, decalage := Vector2.ZERO, duree := 0.12, echelle := Vector2.ONE, attitude := {}) -> void:
	if image is Heros2D:
		(image as Heros2D).prendre_pose(attitude, duree)
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(image, "rotation", angle * sens(), duree)
	t.tween_property(image, "position", decalage * Vector2(sens(), 1), duree)
	t.tween_property(image, "scale", echelle, duree)


func eclair() -> void:
	if image is Heros2D:
		image.eclair()
	else:
		image.modulate = Color(3, 3, 3)
		create_tween().tween_property(image, "modulate", Color.WHITE, 0.22)
