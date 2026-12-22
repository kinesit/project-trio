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
## Le dragon de la zone : s'ouvre une fois le boss battu. Lui seul donne des objets runiques.
@export var dragon: Monstre
## La sorte de rune que donne ce dragon (voir Partie.RUNES).
@export var rune := ""
## Ce que les monstres de la zone peuvent laisser tomber.
@export var objets: Array[ModeleObjet] = []
