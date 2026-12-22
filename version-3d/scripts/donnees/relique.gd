@tool
class_name Relique
extends Resource
## Une relique légendaire. Une fois trouvée, son pouvoir sert à toute l'équipe. Fichiers dans donnees/reliques/.

@export var nom := "Nouvelle relique"
@export_multiline var description := ""
## Dégâts et soins en plus : 0.1 = +10 %.
@export var bonus_puissance := 0.0
## Points de vie en plus : 0.1 = +10 %.
@export var bonus_pv := 0.0
