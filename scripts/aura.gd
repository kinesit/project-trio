class_name Aura
extends Node2D
## L'aura d'un héros au niveau 100 : flammes de lumière, cercle au sol, étincelles.
## Le Roi des Cartes a en plus ses cartes qui tournent autour de lui.

const CARTES := 5

var _hauteur := 400.0
var _temps := randf() * 10.0
var _cartes: Array[CarteDuRoi] = []
## Ce qui passe devant le héros ; le reste est dessiné derrière lui.
var _devant: Node2D


## À poser sous le dessin du héros. « devant » est à ajouter par-dessus.
static func creer(classe: String, hauteur: float, devant: Node2D) -> Aura:
	var a := Aura.new()
	a._hauteur = hauteur
	a._devant = devant
	a._allumer(Partie.classe(classe).couleur, hauteur)
	if Partie.classe(classe).tire_une_carte:
		for i in CARTES:
			var c := CarteDuRoi.new()
			c.preparer(1.0)
			a.add_child(c)
			a._cartes.append(c)
	return a


## Les flammes d'un monstre : plus larges, avec plus d'étincelles.
static func de_monstre(m: Monstre, devant: Node2D) -> Aura:
	var a := Aura.new()
	a._hauteur = m.taille
	a._devant = devant
	a._allumer(m.aura, m.taille, 1.5, false)
	# Un grand feu derrière lui, et des flammes basses devant ses pattes.
	a.add_child(a._feu(m, Vector2(1.45, 1.25), 0.12, 0.85, 0.07, 1.0))
	devant.add_child(a._feu(m, Vector2(1.15, 0.3), 0.3, 0.6, 0.25, 0.8))
	return a


## « taille » : largeur et hauteur du feu, en part de la hauteur du monstre.
func _feu(m: Monstre, part: Vector2, bas: float, haut: float, sol: float, force: float) -> Polygon2D:
	var s := ShaderMaterial.new()
	s.shader = load("res://materiaux/flammes.gdshader")
	s.set_shader_parameter("bord", m.aura_bord)
	s.set_shader_parameter("couleur", m.aura)
	s.set_shader_parameter("coeur", m.aura_coeur)
	s.set_shader_parameter("bas", bas)
	s.set_shader_parameter("haut", haut)
	s.set_shader_parameter("sol", sol)
	s.set_shader_parameter("force", force)
	s.set_shader_parameter("phase", randf() * 20.0)
	return _toile(Vector2(_hauteur * part.x * 0.5, _hauteur * part.y), s)


## Un rectangle posé au sol, large de deux fois x et haut de y, pour y peindre un effet.
func _toile(t: Vector2, matiere: ShaderMaterial) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = PackedVector2Array([Vector2(-t.x, -t.y), Vector2(t.x, -t.y), Vector2(t.x, _hauteur * 0.04), Vector2(-t.x, _hauteur * 0.04)])
	# Sans image, un Polygon2D n'a pas d'UV : une texture blanche de 1 pixel en donne.
	var blanc := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	blanc.fill(Color.WHITE)
	p.texture = ImageTexture.create_from_image(blanc)
	p.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	p.material = matiere
	return p


func _allumer(couleur: Color, hauteur: float, large := 1.0, voile := true) -> void:
	var lumiere := CanvasItemMaterial.new()
	lumiere.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sol := Sprite2D.new()
	sol.texture = Effets.halo_doux()
	sol.material = lumiere
	sol.modulate = Color(couleur, 0.55)
	sol.scale = Vector2(hauteur * 0.0085 * large, hauteur * 0.0022)
	add_child(sol)
	if voile:
		var m := ShaderMaterial.new()
		m.shader = load("res://materiaux/aura.gdshader")
		m.set_shader_parameter("couleur", couleur)
		m.set_shader_parameter("phase", randf() * 20.0)
		add_child(_toile(Vector2(hauteur * 0.62, hauteur * 1.3), m))
	var p := CPUParticles2D.new()
	p.texture = Effets.halo_doux()
	p.material = lumiere
	p.color = couleur.lightened(0.3)
	p.amount = roundi(26 * large * large)
	p.lifetime = 1.8
	p.preprocess = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(hauteur * 0.32 * large, hauteur * 0.03)
	p.direction = Vector2(0, -1)
	p.spread = 8
	p.gravity = Vector2(0, -hauteur * 0.25)
	p.initial_velocity_min = hauteur * 0.15
	p.initial_velocity_max = hauteur * 0.4
	p.scale_amount_min = hauteur * 0.0001
	p.scale_amount_max = hauteur * 0.0003
	_devant.add_child(p)


func _process(d: float) -> void:
	_temps += d
	for i in _cartes.size():
		var c := _cartes[i]
		var k := _temps * 0.9 + i * TAU / CARTES
		var pres := sin(k)
		c.position = Vector2(cos(k) * _hauteur * 0.46, -_hauteur * 0.45 + pres * _hauteur * 0.09 + sin(_temps * 2.0 + i) * _hauteur * 0.02)
		c.rotation = cos(k) * 0.25
		c.scale = Vector2.ONE * _hauteur * (0.15 + 0.025 * pres)
		c.tourner(_temps * 1.7 + i * 1.3)
		c.modulate = Color.WHITE if pres > 0 else Color(0.62, 0.58, 0.7)
		var ou: Node = _devant if pres > 0 else self
		if c.get_parent() != ou:
			c.reparent(ou, false)
