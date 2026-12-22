extends Node3D
## Fait tourner une partie du modèle, comme les ailes du moulin.

@export var partie := "ailes"
## Tours par minute.
@export var vitesse := 5.0


func _process(delta: float) -> void:
	var n := find_child(partie, true, false) as Node3D
	if n:
		n.rotate_object_local(Vector3.BACK, delta * vitesse * TAU / 60.0)
