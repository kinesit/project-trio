@tool
class_name Attaque
extends Resource
## Une attaque de monstre. Se règle dans la fiche du monstre.

@export var nom := "Coup"
## Dégâts de chaque coup.
@export var degats := 20
## Secondes d'élan avant chaque coup : c'est le rythme que les joueurs apprennent à parer.
## Trois valeurs = trois coups à la suite.
@export var rythme: PackedFloat32Array = [1.0]
@export var touche_tous := false
## Coché : seulement quand le monstre a perdu la moitié de sa vie.
@export var si_blesse := false
