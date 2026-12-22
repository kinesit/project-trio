@tool
class_name Lieu
extends Resource
## Un lieu de la carte du monde. Fichiers dans donnees/lieux/, affichés par scenes/carte.tscn.

@export var nom := "Nouveau lieu"
@export_multiline var description := ""
## La zone à ouvrir. Vide : le lieu est affiché « à venir ».
@export_file("*.tscn") var scene := ""
## Place sur la carte : 0,0 en haut à gauche, 1,1 en bas à droite.
@export var place := Vector2(0.5, 0.5)
@export var couleur := Color("7fb24d")
## Le combat à gagner pour ouvrir ce lieu. Vide : toujours ouvert.
@export var condition: Rencontre
