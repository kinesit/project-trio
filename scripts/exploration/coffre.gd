extends Interactif
## Un coffre qui ne s'ouvre qu'une fois.

@export var potions := 1
@export var plumes := 0


func _ready() -> void:
	if not disponible():
		_couvercle().rotation.x = -1.7


func _id() -> String:
	return Zone.identifiant(self)


func _couvercle() -> Node3D:
	return find_child("couvercle", true, false)


func disponible() -> bool:
	return not Partie.coffres.has(_id())


func interagir() -> void:
	Partie.coffres[_id()] = true
	Partie.potions += potions
	Partie.plumes += plumes
	Partie.sauver()
	Sons.jouer("combo")
	create_tween().tween_property(_couvercle(), "rotation:x", -1.7, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var l: Array[String] = []
	if potions:
		l.append("%d potion%s" % [potions, "s" if potions > 1 else ""])
	if plumes:
		l.append("%d plume%s de réveil" % [plumes, "s" if plumes > 1 else ""])
	Zone.actuelle.interface.dialogue("Coffre", ["Tu trouves " + (" et ".join(l) if l else "de la poussière") + "."])
