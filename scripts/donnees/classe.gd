@tool
class_name Classe
extends Resource
## Une classe jouable. Fichiers dans donnees/classes/.

@export var nom := "Nouvelle classe"
## Une phrase, affichée quand on choisit son équipe.
@export var description := ""
@export var couleur := Color.WHITE
@export var pv := 100
## Plus la vitesse est haute, plus le héros joue souvent.
@export var vitesse := 10.0
## Comment s'appellent ses armes : « Sabres » donne « Sabres de givre ».
@export var arme := "Arme"
@export var tenue := "Tenue"
## Coché : tire une carte bonus au début de chacun de ses tours.
@export var tire_une_carte := false
## Les sorts dans l'ordre où on les apprend : 3 au départ, puis un tous les 10 niveaux.
@export var sorts: Array[Sort] = []

## Le nom du fichier. L'illustration s'appelle pareil dans images/personnages/.
var id: String:
	get:
		return resource_path.get_file().get_basename()

const SORTS_DE_BASE := 3
const NIVEAUX_PAR_SORT := 10


## Le niveau auquel s'apprend le sort numéro « i », en partant de 0.
static func niveau_du_sort(i: int) -> int:
	return maxi(1, (i - SORTS_DE_BASE + 1) * NIVEAUX_PAR_SORT)


func sorts_appris(niveau: int) -> Array[Sort]:
	return sorts.slice(0, SORTS_DE_BASE + niveau / NIVEAUX_PAR_SORT)


func jouable() -> bool:
	return ResourceLoader.exists("res://images/personnages/%s.png" % id)
