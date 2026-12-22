extends Node
## Joue les bruitages du dossier sons/. Pour changer un son, remplace le fichier .wav du même nom.

const NOMS := ["parfaite", "parade", "esquive", "blesse", "coup", "magie", "combo", "soin", "clic", "victoire", "tonnerre"]
var _sons := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nom in NOMS:
		var j := AudioStreamPlayer.new()
		j.stream = load("res://sons/%s.wav" % nom)
		j.max_polyphony = 4
		j.volume_db = -4.0
		add_child(j)
		_sons[nom] = j


func jouer(nom: String) -> void:
	_sons[nom].play()
