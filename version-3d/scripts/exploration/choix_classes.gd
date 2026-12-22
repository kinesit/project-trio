extends Interactif
## L'estrade de la taverne : on y choisit les trois classes de l'équipe. Les classes laissées de côté y attendent.

const ECRAN := preload("res://scenes/choix_equipe.tscn")

## Largeur sur laquelle se rangent les classes en attente.
@export var largeur := 2.2

var _attente: Array[Node3D] = []


func _ready() -> void:
	Partie.equipe_changee.connect(_ranger)
	_ranger()


func _ranger() -> void:
	for p in _attente:
		p.queue_free()
	_attente.clear()
	var reste := Partie.CLASSES.filter(func(c: String) -> bool: return c not in Partie.equipe)
	for i in reste.size():
		var c: Classe = load(reste[i])
		var p: Personnage = c.modele.instantiate()
		add_child(p)
		p.position = Vector3((i - (reste.size() - 1) / 2.0) * largeur / maxi(1, reste.size() - 1), 0.25, 0)
		if Partie.niveau_de(reste[i]) == Partie.NIVEAU_MAX:
			p.montrer_aura(c.couleur)
		_attente.append(p)


func interagir() -> void:
	Zone.actuelle.add_child(ECRAN.instantiate())
