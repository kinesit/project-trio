extends Interactif
## Un habitant qui parle, ou un panneau à lire.

@export var nom := ""
## Une ligne = une bulle de dialogue.
@export_multiline var texte := "Bonjour !"


func interagir() -> void:
	Zone.actuelle.interface.dialogue(nom, texte.split("\n", false))
