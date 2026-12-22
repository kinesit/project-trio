extends Control
## La carte du monde : on clique sur un lieu ouvert pour y aller.

## Dans l'ordre du voyage. Le chemin en pointillés les relie.
@export var lieux: Array[Lieu] = []

@onready var _dessin: Control = %Dessin


func _ready() -> void:
	_dessin.draw.connect(_dessiner)
	var premier: Button = null
	for i in lieux.size():
		var l := lieux[i]
		var b := Button.new()
		b.text = l.nom if ouvert(l) else (l.nom + "\n(à venir)" if l.scene == "" else l.nom + "\n(fermé)")
		b.disabled = not ouvert(l)
		b.pressed.connect(func() -> void: Partie.aller(l.scene))
		var decrire := func() -> void: %Description.text = _description(l)
		b.mouse_entered.connect(decrire)
		b.focus_entered.connect(decrire)
		_dessin.add_child(b)
		b.set_meta("lieu", l)
		if ouvert(l):
			premier = b
	resized.connect(_ranger)
	_ranger.call_deferred()
	%Reliques.text = "Reliques trouvées : %d" % Partie.reliques.size()
	if premier:
		premier.grab_focus()


func ouvert(l: Lieu) -> bool:
	return l.scene != "" and (l.condition == null or Partie.gagnees.has(l.condition.resource_path))


func _description(l: Lieu) -> String:
	if l.scene == "":
		return l.description + " Ce lieu n'est pas encore construit."
	if not ouvert(l):
		return l.description + " Pour y aller, gagne d'abord : %s." % l.condition.nom
	return l.description


func _point(l: Lieu) -> Vector2:
	return l.place * _dessin.size


func _ranger() -> void:
	for b in _dessin.get_children():
		b.reset_size()
		b.position = _point(b.get_meta("lieu")) + Vector2(-b.size.x / 2, 30)
	_dessin.queue_redraw()


func _dessiner() -> void:
	var encre := Color("6b3f2a")
	for i in range(1, lieux.size()):
		_dessin.draw_dashed_line(_point(lieux[i - 1]), _point(lieux[i]), encre, 5, 16)
	for l in lieux:
		var p := _point(l)
		_dessin.draw_circle(p, 27, encre)
		_dessin.draw_circle(p, 22, l.couleur if ouvert(l) else l.couleur.lerp(Color("cdb68c"), 0.65))
		if not ouvert(l):
			for a in [Vector2(-9, -9), Vector2(-9, 9)]:
				_dessin.draw_line(p + a, p - a, encre, 4, true)
