@tool
class_name Classe
extends Resource
## Une classe jouable. Fichiers dans donnees/classes/.

@export var nom := "Nouvelle classe"
@export var couleur := Color.WHITE
@export var pv := 100
## Plus la vitesse est haute, plus le héros joue souvent.
@export var vitesse := 10.0
@export var modele: PackedScene
## Les sorts proposés en combat, dans l'ordre du menu (4 conseillés).
@export var sorts: Array[Sort] = []
