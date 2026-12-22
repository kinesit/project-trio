@tool
class_name GroupeMonstres
extends Node3D
## Des monstres posés dans une zone. Les toucher lance le combat choisi dans « rencontre ».

@export var rencontre: Rencontre:
	set(v):
		rencontre = v
		if is_inside_tree():
			_afficher()
## Distance à laquelle le combat se lance.
@export var rayon := 2.2

var _parti := false


func _ready() -> void:
	if not Engine.is_editor_hint() and Partie.battus.has(Zone.identifiant(self)):
		queue_free()
		return
	_afficher()


## Montre les monstres de la rencontre, aussi dans l'éditeur.
func _afficher() -> void:
	for e in get_children(true):
		if e.has_meta("apercu"):
			e.queue_free()
	if rencontre == null:
		return
	var n := rencontre.monstres.size()
	for i in n:
		if rencontre.monstres[i] == null or rencontre.monstres[i].modele == null:
			continue
		var m: Node3D = rencontre.monstres[i].modele.instantiate()
		m.set_meta("apercu", true)
		m.position = Vector3((i - (n - 1) / 2.0) * 1.7, 0, -0.8 * (i % 2))
		add_child(m, false, Node.INTERNAL_MODE_BACK)


func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or _parti or rencontre == null:
		return
	var e := Zone.actuelle.equipe
	if not e.bloque and e.global_position.distance_to(global_position) < rayon:
		_parti = true
		e.bloque = true
		Sons.jouer("combo")
		Partie.lancer_combat(rencontre, Zone.identifiant(self))
