extends Interactif
## Le tableau de la taverne : lance un combat sans passer par l'exploration.

@export var rencontres: Array[Rencontre] = []


func interagir() -> void:
	Zone.actuelle.interface.tableau(rencontres)
