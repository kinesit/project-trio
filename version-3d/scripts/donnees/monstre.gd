@tool
class_name Monstre
extends Resource
## Une espèce de monstre. Fichiers dans donnees/monstres/.

@export var nom := "Nouveau monstre"
@export var pv := 150
@export var vitesse := 10.0
@export var modele: PackedScene
## Coché pour un boss : plus lourd, moins ralenti, plus fort quand il est blessé.
@export var boss := false
@export var attaques: Array[Attaque] = []
