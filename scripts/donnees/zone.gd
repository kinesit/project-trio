@tool
class_name Zone
extends Resource
## Une zone de l'aventure : une suite d'étapes qui se termine par un boss. Fichiers dans donnees/zones/.

@export var nom := "Nouvelle zone"
@export_multiline var description := ""
@export var fond: Texture2D
@export var couleur := Color.WHITE
## Première et dernière étape. Le boss attend à la dernière.
@export var debut := 1
@export var fin := 14
@export var monstres: Array[Monstre] = []
@export var boss: Monstre
## Ce que les monstres de la zone peuvent laisser tomber.
@export var objets: Array[ModeleObjet] = []
