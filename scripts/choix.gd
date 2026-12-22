extends Node2D
## Premier écran : choisir les classes.

const CLASSES := [
	{"id": "guerrier", "nom": "Guerrier", "texte": "Encaisse et frappe au sabre", "couleur": "c8202f", "x": 14.0, "h": 640.0},
	{"id": "mage", "nom": "Mage", "texte": "Arcanes, feu et glace", "couleur": "6d2fc0", "x": 30.0, "h": 650.0},
	{"id": "chevalier_mage", "nom": "Chevalier mage", "texte": "Cimeterre et magie du sable", "couleur": "c98a2e", "x": 6.0, "h": 650.0},
	{"id": "", "nom": "Rôdeuse", "texte": "Bientôt", "couleur": "2f8a5c", "x": 0.0, "h": 0.0},
]
const PENTE := 70.0
const HAUT := 92.0
const BAS := 612.0

var choisis: Array[int] = [0, 1, 2]
var _survol := -1
var _bandes: Array[Polygon2D] = []
var _heros := []
var _numeros: Array[Label] = []


func _ready() -> void:
	var fond := Sprite2D.new()
	fond.texture = load("res://images/fonds/menu.webp")
	fond.centered = false
	fond.scale = Vector2.ONE * 1280.0 / fond.texture.get_width()
	add_child(fond)
	var titre := Style.label("Project Trio", 40, Style.OR, true)
	titre.position = Vector2(44, 20)
	add_child(titre)
	var aide := Style.label("Choisis tes trois héros", 22)
	aide.position = Vector2(360, 34)
	add_child(aide)
	for i in CLASSES.size():
		_bande(i)
	var solo := Style.bouton("Jouer seul, avec les trois héros", true)
	solo.position = Vector2(724, 640)
	add_child(solo)
	var multi := Style.bouton("Jouer à plusieurs, un héros chacun")
	multi.position = Vector2(400, 640)
	add_child(multi)
	_actualiser()


func _bande(i: int) -> void:
	var c: Dictionary = CLASSES[i]
	var l := 285.0
	var x := 66.0 + i * (l + 6)
	var couleur := Color(c.couleur)
	var forme := PackedVector2Array([Vector2(x + PENTE / 2, HAUT), Vector2(x + l + PENTE / 2, HAUT), Vector2(x + l - PENTE / 2, BAS), Vector2(x - PENTE / 2, BAS)])
	var p := Polygon2D.new()
	p.polygon = forme
	p.vertex_colors = PackedColorArray([couleur.darkened(0.45), couleur.lightened(0.12), couleur.darkened(0.35), couleur.darkened(0.6)])
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(p)
	_bandes.append(p)
	if c.id:
		var h := Heros2D.creer(c.id, c.h)
		h.position = Vector2(x + l / 2 + c.x, HAUT + c.h + 6)
		p.add_child(h)
		_heros.append(h)
	else:
		_heros.append(null)
		var q := Style.label("?", 190, Color(couleur, 0.55), true)
		q.position = Vector2(x + 86, 190)
		p.add_child(q)
	# Bas de la bande assombri pour lire le nom.
	var ombre := Polygon2D.new()
	ombre.polygon = PackedVector2Array([Vector2(x - 60, BAS - 200), Vector2(x + l + 60, BAS - 200), Vector2(x + l + 60, BAS), Vector2(x - 60, BAS)])
	ombre.vertex_colors = PackedColorArray([Color(Style.NUIT, 0), Color(Style.NUIT, 0), Color(Style.NUIT, 0.96), Color(Style.NUIT, 0.96)])
	p.add_child(ombre)
	var nom := Style.label(c.nom, 27, Style.CLAIR, true)
	nom.position = Vector2(x + 4, BAS - 84)
	add_child(nom)
	var texte := Style.label(c.texte, 18, couleur.lightened(0.6))
	texte.position = Vector2(x + 1, BAS - 42)
	add_child(texte)
	var bord := Line2D.new()
	bord.points = forme
	bord.closed = true
	bord.width = 2.5
	bord.antialiased = true
	bord.default_color = Color(Style.OR, 0.55)
	add_child(bord)
	p.set_meta("bord", bord)
	var n := Style.label("", 30, Style.OR, true)
	n.position = Vector2(x + 52, HAUT + 10)
	add_child(n)
	_numeros.append(n)


func _actualiser() -> void:
	for i in CLASSES.size():
		var place := choisis.find(i)
		_numeros[i].text = str(place + 1) if place >= 0 else ""
		_bandes[i].modulate = Color.WHITE if place >= 0 or i == _survol else Color(0.55, 0.52, 0.6)
		var bord: Line2D = _bandes[i].get_meta("bord")
		bord.default_color = Style.OR if place >= 0 else Color(Style.PALE, 0.35)


func _input(e: InputEvent) -> void:
	if e is InputEventMouse:
		var s := -1
		for i in _bandes.size():
			if Geometry2D.is_point_in_polygon(get_global_mouse_position(), _bandes[i].polygon):
				s = i
		if s != _survol:
			_survol = s
			_actualiser()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and s >= 0 and _heros[s]:
			if s in choisis:
				choisis.erase(s)
			elif choisis.size() < 3:
				choisis.append(s)
			_actualiser()
