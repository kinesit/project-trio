extends Node2D
## La taverne : choisir les trois héros de l'équipe.

const CLASSES := [
	{"id": "guerrier", "nom": "Guerrier", "texte": "Encaisse et frappe au sabre", "couleur": "c8202f", "x": 14.0, "h": 640.0},
	{"id": "mage", "nom": "Mage", "texte": "Arcanes, feu et glace", "couleur": "6d2fc0", "x": 30.0, "h": 650.0},
	{"id": "chevalier_mage", "nom": "Chevalier mage", "texte": "Cimeterre et magie du sable", "couleur": "c98a2e", "x": 6.0, "h": 650.0},
	{"id": "roi_des_cartes", "nom": "Roi des Cartes", "texte": "Joue sa chance aux cartes", "couleur": "b8356f", "x": -16.0, "h": 640.0},
	{"id": "rodeuse", "nom": "Rôdeuse", "texte": "Tire à l'arc, marque et soigne", "couleur": "2f8a5c", "x": 0.0, "h": 640.0},
]
const PENTE := 70.0
const HAUT := 92.0
const BAS := 612.0

var choisis: Array[int] = [0, 1, 2]
var _survol := -1
var _bandes: Array[Polygon2D] = []
var _heros := []
var _numeros: Array[Label] = []
var _solo: Button


func _ready() -> void:
	var fond := Sprite2D.new()
	fond.texture = load("res://images/fonds/village.webp")
	fond.centered = false
	fond.scale = Vector2.ONE * 1280.0 / fond.texture.get_width()
	add_child(fond)
	var voile := ColorRect.new()
	voile.color = Color(Style.NUIT, 0.72)
	voile.size = Vector2(1280, 720)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(voile)
	var titre := Style.label("Taverne", 40, Style.OR, true)
	titre.position = Vector2(44, 20)
	add_child(titre)
	var aide := Style.label("Choisis tes trois héros", 22)
	aide.position = Vector2(290, 34)
	add_child(aide)
	choisis.clear()
	for c in Partie.equipe:
		choisis.append(CLASSES.find_custom(func(x: Dictionary) -> bool: return x.id == c))
	for i in CLASSES.size():
		_bande(i)
	var solo := Style.bouton("Valider l'équipe", true)
	solo.position = Vector2(724, 640)
	solo.pressed.connect(_jouer)
	_solo = solo
	add_child(solo)
	var retour := Style.bouton("Retour au village")
	retour.position = Vector2(554, 640)
	retour.pressed.connect(Partie.aller.bind("accueil"))
	add_child(retour)
	_actualiser()


func _bande(i: int) -> void:
	var c: Dictionary = CLASSES[i]
	var ouverte := Partie.classe(c.id).jouable()
	var l := 226.0
	var x := 66.0 + i * (l + 6)
	var couleur := Color(c.couleur)
	var forme := PackedVector2Array([Vector2(x + PENTE / 2, HAUT), Vector2(x + l + PENTE / 2, HAUT), Vector2(x + l - PENTE / 2, BAS), Vector2(x - PENTE / 2, BAS)])
	var p := Polygon2D.new()
	p.polygon = forme
	p.vertex_colors = PackedColorArray([couleur.darkened(0.45), couleur.lightened(0.12), couleur.darkened(0.35), couleur.darkened(0.6)])
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	add_child(p)
	_bandes.append(p)
	if ouverte:
		var h := Heros2D.creer(c.id, c.h)
		h.habiller(Partie.fiche(c.id).objets)
		h.position = Vector2(x + l / 2 + c.x, HAUT + c.h + 6)
		p.add_child(h)
		_heros.append(h)
	else:
		_heros.append(null)
		var q := Style.label("?", 190, Color(couleur, 0.55), true)
		q.position = Vector2(x + 58, 190)
		p.add_child(q)
	# Bas de la bande assombri pour lire le nom.
	var ombre := Polygon2D.new()
	ombre.polygon = PackedVector2Array([Vector2(x - 60, BAS - 200), Vector2(x + l + 60, BAS - 200), Vector2(x + l + 60, BAS), Vector2(x - 60, BAS)])
	ombre.vertex_colors = PackedColorArray([Color(Style.NUIT, 0), Color(Style.NUIT, 0), Color(Style.NUIT, 0.96), Color(Style.NUIT, 0.96)])
	p.add_child(ombre)
	var nom := Style.label(c.nom, 22, Style.CLAIR, true)
	nom.position = Vector2(x + 4, BAS - 78)
	add_child(nom)
	var texte := Style.label("Bientôt" if not ouverte else c.texte if Partie.niveau_de(c.id) == 1 else "Niveau %d" % Partie.niveau_de(c.id), 16, couleur.lightened(0.6))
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


func _jouer() -> void:
	Partie.equipe.assign(choisis.map(func(i: int) -> String: return CLASSES[i].id))
	Partie.sauver()
	Partie.aller("accueil")


func _actualiser() -> void:
	_solo.disabled = choisis.size() < 3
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
			if Geometry2D.is_point_in_polygon((make_input_local(e) as InputEventMouse).position, _bandes[i].polygon):
				s = i
		if s != _survol:
			_survol = s
			_actualiser()
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and s >= 0 and _heros[s]:
			if s in choisis:
				choisis.erase(s)
			else:
				# Équipe pleine : le nouveau prend la dernière place.
				if choisis.size() == 3:
					choisis.pop_back()
				choisis.append(s)
			_actualiser()
