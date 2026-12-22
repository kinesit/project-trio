class_name Combattant
extends RefCounted
## Un héros ou un monstre pendant un combat : ses points de vie, ses états et son personnage 3D.

var nom := ""
var heros := false
var perso: Personnage
var place := Vector3.ZERO
var pv := 1
var pv_max := 1
var vitesse := 10.0
var puissance := 1.0
var niveau := 1
var boss := false
var couleur := Color.WHITE
## Sorts d'un héros, ou attaques d'un monstre.
var sorts: Array[Sort] = []
var attaques: Array[Attaque] = []
var pa := 0
## PA gagnés par les parades, ajoutés au prochain tour.
var pa_bonus := 0
## Vrai avec Rempart : attire les attaques et réduit les dégâts de moitié.
var protege := false
## Sort.Etat -> nombre de tours restants.
var etats := {}
## Moment de son prochain tour : le plus petit joue en premier.
var prochain := 0.0


func vivant() -> bool:
	return pv > 0


## Angle du corps : les héros regardent à droite, les monstres à gauche.
func angle() -> float:
	if heros:
		return 0.72
	return -0.75 if boss else -1.02


func pieds() -> Vector3:
	return Vector3(perso.global_position.x, 0, perso.global_position.z)
