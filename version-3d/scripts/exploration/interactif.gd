class_name Interactif
extends Node3D
## Base de tout ce que l'on utilise avec E. Pour créer un nouvel objet : extends Interactif, puis réécris interagir().

## Texte affiché quand l'équipe est assez près.
@export var invite := "Utiliser"
## Distance en mètres à partir de laquelle on peut l'utiliser.
@export var rayon := 2.6


func _enter_tree() -> void:
	add_to_group("interactif")


func disponible() -> bool:
	return true


func interagir() -> void:
	pass
