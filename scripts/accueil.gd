extends Node2D
## Écran d'accueil : le village. Chaque lieu de l'image est cliquable et ouvre une partie du jeu.

const FOND := preload("res://images/fonds/village.webp")
## Les lieux, dessinés sur l'image d'origine (1672 x 941 pixels).
## « etiquette » : où s'affiche le nom, dans l'écran de 1280 x 720.
const LIEUX := [
	{"id": "aventure", "nom": "Aventure", "bouton": "Aventure", "etiquette": Vector2(764, 122),
		"forme": [Vector2(815, 580), Vector2(835, 390), Vector2(890, 285), Vector2(940, 300), Vector2(940, 245), Vector2(998, 212), Vector2(1055, 245), Vector2(1055, 300), Vector2(1100, 282), Vector2(1165, 390), Vector2(1180, 580), Vector2(1125, 592), Vector2(870, 592)]},
	{"id": "inventaire", "nom": "Armurerie", "bouton": "Inventaire", "etiquette": Vector2(1130, 66),
		"forme": [Vector2(1185, 292), Vector2(1345, 205), Vector2(1392, 40), Vector2(1550, 100), Vector2(1672, 60), Vector2(1672, 740), Vector2(1450, 690), Vector2(1205, 655), Vector2(1240, 350)]},
	{"id": "equipe", "nom": "Taverne", "bouton": "Équipe", "etiquette": Vector2(250, 78),
		"forme": [Vector2(30, 300), Vector2(130, 185), Vector2(390, 100), Vector2(480, 190), Vector2(575, 240), Vector2(692, 392), Vector2(655, 420), Vector2(655, 590), Vector2(430, 615), Vector2(330, 625), Vector2(60, 610), Vector2(20, 440)]},
	{"id": "sorts", "nom": "Tes héros", "bouton": "Sorts", "etiquette": Vector2(934, 345), "forme": []},
	{"id": "entrainement", "nom": "Entraînement", "bouton": "Tester les sorts", "etiquette": Vector2(867, 566), "forme": []},
	{"id": "plusieurs", "nom": "À plusieurs", "bouton": "À plusieurs", "etiquette": Vector2(612, 428),
		"forme": [Vector2(728, 645), Vector2(765, 590), Vector2(790, 640), Vector2(850, 622), Vector2(880, 655), Vector2(855, 680), Vector2(855, 790), Vector2(822, 835), Vector2(790, 800), Vector2(780, 880), Vector2(752, 880), Vector2(755, 690)]},
]
const PLACES: Array[Vector2] = [Vector2(1062, 636), Vector2(934, 628), Vector2(800, 636)]

var _survol := -1
var _heros_survole := -1
var _lueurs: Array[Polygon2D] = []
var _heros: Array[Heros2D] = []
var _boutons: Array[Button] = []
var _etiquette := VBoxContainer.new()
var _nom: Label
var _detail: Label
var _echelle := 1280.0 / FOND.get_width()


func _ready() -> void:
	var fond := Sprite2D.new()
	fond.texture = FOND
	fond.centered = false
	fond.scale = Vector2.ONE * _echelle
	fond.material = ShaderMaterial.new()
	fond.material.shader = load("res://materiaux/village.gdshader")
	add_child(fond)
	for l in LIEUX:
		_lueurs.append(_lueur(l.forme))
	_petales()
	_etincelles()
	for i in [1, 2, 0]:
		if i < Partie.equipe.size():
			_placer_heros(i)
	var titre := Style.label("Project Trio", 44, Style.OR, true)
	titre.position = Vector2(28, 12)
	titre.add_theme_constant_override("outline_size", 12)
	titre.add_theme_color_override("font_outline_color", Color(Style.NUIT, 0.85))
	add_child(titre)
	_barre()
	var quitter := Style.bouton("Quitter")
	quitter.add_theme_stylebox_override("normal", Style.boite(Color(Style.NUIT, 0.75), Color(Style.OR, 0.5), 10))
	quitter.position = Vector2(1168, 18)
	quitter.pressed.connect(func() -> void:
		Partie.sauver()
		get_tree().quit())
	add_child(quitter)
	_nom = Style.label("", 26, Style.OR, true)
	_detail = Style.label("", 18)
	for l in [_nom, _detail]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_etiquette.add_child(l)
	_etiquette.add_theme_constant_override("separation", 0)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", Style.boite(Color(Style.NUIT, 0.88), Style.OR, 10))
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.add_child(_etiquette)
	cadre.name = "Cadre"
	add_child(cadre)
	_survoler(-1)


## Le lieu lui-même, en plus clair, posé par-dessus l'image et caché tant que la souris est ailleurs.
func _lueur(forme: Array) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array(forme)
	p.uv = p.polygon
	p.texture = FOND
	p.scale = Vector2.ONE * _echelle
	p.material = CanvasItemMaterial.new()
	p.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.modulate = Color(1, 0.92, 0.75, 0)
	add_child(p)
	return p


func _placer_heros(i: int) -> void:
	var id := Partie.equipe[i]
	var ombre := Polygon2D.new()
	for k in 24:
		ombre.polygon += PackedVector2Array([PLACES[i] + Vector2.from_angle(k * TAU / 24) * Vector2(62, 13) + Vector2(0, -4)])
	ombre.color = Color(0.1, 0.05, 0.15, 0.4)
	add_child(ombre)
	var h := Heros2D.creer(id, Combat.HAUTEURS.get(id, 330.0) * 0.63)
	h.position = PLACES[i]
	h.habiller(Partie.fiche(id))
	add_child(h)
	while _heros.size() < Partie.equipe.size():
		_heros.append(null)
	_heros[i] = h


func _barre() -> void:
	var fond := Polygon2D.new()
	fond.polygon = PackedVector2Array([Vector2(0, 630), Vector2(1280, 630), Vector2(1280, 720), Vector2(0, 720)])
	fond.vertex_colors = PackedColorArray([Color(Style.NUIT, 0), Color(Style.NUIT, 0), Color(Style.NUIT, 0.9), Color(Style.NUIT, 0.9)])
	add_child(fond)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.position = Vector2(112, 652)
	add_child(h)
	for i in LIEUX.size():
		var b := Style.bouton(LIEUX[i].bouton, i == 0)
		if i:
			b.add_theme_stylebox_override("normal", Style.boite(Color(Style.NUIT, 0.8), Color(Style.OR, 0.5), 12))
		b.custom_minimum_size = Vector2(166, 50)
		b.pressed.connect(_ouvrir.bind(i))
		b.mouse_entered.connect(_survoler.bind(i))
		b.mouse_exited.connect(_survoler.bind(-1))
		h.add_child(b)
		_boutons.append(b)


func _detail_de(i: int) -> String:
	match LIEUX[i].id:
		"aventure":
			return "Étape %d, %s" % [Partie.etape, Partie.zone_de(Partie.etape).nom]
		"inventaire":
			var libres := Partie.sac.filter(func(o: Dictionary) -> bool: return not o.porteur).size()
			return "Équiper tes héros" if libres == 0 else "%d objet%s à équiper" % [libres, "s" if libres > 1 else ""]
		"equipe":
			return "Choisir tes trois héros"
		"sorts":
			return "Voir les sorts de l'équipe"
		"entrainement":
			return "Ton équipe au niveau 100, sans danger"
	return "En ligne, un héros chacun"


func _survoler(i: int, heros := -1) -> void:
	_survol = i
	_heros_survole = heros
	for k in _lueurs.size():
		create_tween().tween_property(_lueurs[k], "modulate:a", 0.38 if k == i else 0.0, 0.15)
	for k in _heros.size():
		if _heros[k]:
			_heros[k].modulate = Color(1.25, 1.2, 1.1) if i >= 0 and LIEUX[i].id == "sorts" and (heros < 0 or heros == k) else Color.WHITE
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if i >= 0 else Input.CURSOR_ARROW)
	var cadre: PanelContainer = $Cadre
	cadre.visible = i >= 0
	if i < 0:
		return
	_nom.text = LIEUX[i].nom
	_detail.text = _detail_de(i)
	var milieu: Vector2 = LIEUX[i].etiquette
	if heros >= 0:
		_nom.text = Partie.classe(Partie.equipe[heros]).nom
		_detail.text = "Niveau %d, voir ses sorts" % Partie.niveau_de(Partie.equipe[heros])
		milieu.x = PLACES[heros].x
	cadre.size = Vector2.ZERO
	cadre.position = milieu - Vector2(cadre.get_combined_minimum_size().x / 2, 0)


func _ouvrir(i: int) -> void:
	Sons.jouer("clic")
	match LIEUX[i].id:
		"aventure":
			Partie.onglet = 0
			Partie.aller("aventure")
		"inventaire":
			Partie.onglet = 1
			Partie.aller("aventure")
		"sorts":
			Partie.onglet = 2
			Partie.heros_choisi = maxi(_heros_survole, 0)
			Partie.aller("aventure")
		"equipe":
			Partie.aller("choix")
		"entrainement":
			Reseau.preparer_entrainement()
			Partie.aller("combat")
		"plusieurs":
			Partie.aller("salon")


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## La souris sur l'image. Les boutons du bas passent avant.
func _unhandled_input(e: InputEvent) -> void:
	if e is not InputEventMouse:
		return
	var p := (make_input_local(e) as InputEventMouse).position
	var lieu := -1
	var heros := -1
	for i in LIEUX.size():
		if LIEUX[i].forme and Geometry2D.is_point_in_polygon(p / _echelle, _lueurs[i].polygon):
			lieu = i
	for i in _heros.size():
		if _heros[i] and Rect2(PLACES[i] + Vector2(-58, -225), Vector2(116, 230)).has_point(p):
			lieu = LIEUX.find_custom(func(l: Dictionary) -> bool: return l.id == "sorts")
			heros = i
	if lieu != _survol or heros != _heros_survole:
		_survoler(lieu, heros)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and lieu >= 0:
		_ouvrir(lieu)


## Les feuilles rouges de l'arbre qui tombent.
func _petales() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(330, 10)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(330, 20)
	p.amount = 16
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.direction = Vector2(0.5, 1)
	p.spread = 25
	p.gravity = Vector2(3, 6)
	p.initial_velocity_min = 25
	p.initial_velocity_max = 50
	p.angular_velocity_min = -120
	p.angular_velocity_max = 120
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	p.texture = _feuille()
	p.color = Color("c4384a")
	add_child(p)


## Une petite feuille blanche en amande, que les particules colorent.
func _feuille() -> ImageTexture:
	var i := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var large := 5.0 * sin((x + 0.5) / 16.0 * PI)
			i.set_pixel(x, y, Color(1, 1, 1, clampf(large - absf(y - 7.5) + 0.5, 0, 1)))
	return ImageTexture.create_from_image(i)


## Les étincelles de la forge, à droite.
func _etincelles() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(1262, 490)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(22, 8)
	p.amount = 18
	p.lifetime = 1.8
	p.preprocess = 2.0
	p.direction = Vector2(-0.2, -1)
	p.spread = 25
	p.gravity = Vector2(0, -20)
	p.initial_velocity_min = 25
	p.initial_velocity_max = 75
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.4
	p.texture = _feuille()
	p.color = Color("ffb04a")
	add_child(p)
