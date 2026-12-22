extends Interactif
## Un marchand qui vend des potions et des plumes de réveil contre de l'or.

@export var nom := "Marchand"
@export var bonjour := "Regarde, tout est frais !"
## Prix en pièces d'or. 0 : l'objet n'est pas en vente.
@export var prix_potion := 20
@export var prix_plume := 60


func interagir() -> void:
	Zone.actuelle.interface.boutique(nom, bonjour, prix_potion, prix_plume)
