extends Interactif
## Une porte ou un chemin vers une autre zone.

## La scène de destination, par exemple res://scenes/zones/foret.tscn.
@export_file("*.tscn") var destination := ""
## Nom du nœud « Arrivee » où apparaître dans l'autre zone. Vide : le départ normal.
@export var arrivee := ""


func interagir() -> void:
	if destination == "":
		push_warning("Ce passage n'a pas de destination : règle-la dans l'inspecteur.")
		return
	Zone.actuelle.equipe.bloque = true
	Partie.aller(destination, arrivee)
