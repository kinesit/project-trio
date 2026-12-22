class_name Zone
extends Node3D
## À mettre sur la racine de chaque lieu explorable. Fait apparaître l'équipe au nœud « Depart ».

const EQUIPE := preload("res://scenes/equipe.tscn")
const INTERFACE := preload("res://scenes/interface_zone.tscn")

## La zone où se trouve l'équipe.
static var actuelle: Zone

## Nom affiché en arrivant.
@export var nom := "Nouvelle zone"

var equipe: Equipe
var interface: InterfaceZone


func _enter_tree() -> void:
	actuelle = self


func _ready() -> void:
	interface = INTERFACE.instantiate()
	add_child(interface)
	equipe = EQUIPE.instantiate()
	add_child(equipe)
	var retour := Partie.reprendre()
	var point := find_child(Partie.arrivee if Partie.arrivee else "Depart", true, false) as Node3D
	if retour:
		equipe.placer(retour.position, retour.angle)
	elif point:
		equipe.placer(point.global_position, point.global_rotation.y)
	else:
		push_warning("Cette zone n'a pas de nœud « Depart » : l'équipe apparaît au centre.")
	interface.titre(nom)


## Nom unique d'un objet de la zone, pour la sauvegarde.
static func identifiant(n: Node) -> String:
	return actuelle.scene_file_path + ":" + String(actuelle.get_path_to(n))
