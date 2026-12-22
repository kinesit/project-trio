class_name Aura
extends Node2D
## L'aura d'un héros au niveau 100 : flammes de lumière, cercle au sol, étincelles.
## Le Roi des Cartes a en plus ses cartes qui tournent autour de lui.

const CARTES := 5

var _hauteur := 400.0
var _temps := randf() * 10.0
var _cartes: Array[Sprite2D] = []
## Ce qui passe devant le héros ; le reste est dessiné derrière lui.
var _devant: Node2D


## À poser sous le dessin du héros. « devant » est à ajouter par-dessus.
static func creer(classe: String, hauteur: float, devant: Node2D) -> Aura:
	var a := Aura.new()
	a._hauteur = hauteur
	a._devant = devant
	var couleur := Partie.classe(classe).couleur
	var lumiere := CanvasItemMaterial.new()
	lumiere.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var sol := Sprite2D.new()
	sol.texture = Effets.halo_doux()
	sol.material = lumiere
	sol.modulate = Color(couleur, 0.55)
	sol.scale = Vector2(hauteur * 0.0085, hauteur * 0.0022)
	a.add_child(sol)
	var flammes := Polygon2D.new()
	var l := hauteur * 0.62
	var h := hauteur * 1.3
	flammes.polygon = PackedVector2Array([Vector2(-l, -h), Vector2(l, -h), Vector2(l, hauteur * 0.04), Vector2(-l, hauteur * 0.04)])
	# Sans image, un Polygon2D n'a pas d'UV : une texture blanche de 1 pixel en donne.
	var blanc := Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	blanc.fill(Color.WHITE)
	flammes.texture = ImageTexture.create_from_image(blanc)
	flammes.uv = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	var m := ShaderMaterial.new()
	m.shader = load("res://materiaux/aura.gdshader")
	m.set_shader_parameter("couleur", couleur)
	m.set_shader_parameter("phase", randf() * 20.0)
	flammes.material = m
	a.add_child(flammes)
	var p := CPUParticles2D.new()
	p.texture = Effets.halo_doux()
	p.material = lumiere
	p.color = couleur.lightened(0.3)
	p.amount = 26
	p.lifetime = 1.8
	p.preprocess = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(hauteur * 0.32, hauteur * 0.03)
	p.direction = Vector2(0, -1)
	p.spread = 8
	p.gravity = Vector2(0, -hauteur * 0.25)
	p.initial_velocity_min = hauteur * 0.15
	p.initial_velocity_max = hauteur * 0.4
	p.scale_amount_min = hauteur * 0.0001
	p.scale_amount_max = hauteur * 0.0003
	devant.add_child(p)
	if Partie.classe(classe).tire_une_carte:
		for i in CARTES:
			var c := Sprite2D.new()
			c.texture = Effets.CARTE
			c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			a.add_child(c)
			a._cartes.append(c)
	return a


func _process(d: float) -> void:
	_temps += d
	for i in _cartes.size():
		var c := _cartes[i]
		var k := _temps * 0.9 + i * TAU / CARTES
		var pres := sin(k)
		c.position = Vector2(cos(k) * _hauteur * 0.46, -_hauteur * 0.45 + pres * _hauteur * 0.09 + sin(_temps * 2.0 + i) * _hauteur * 0.02)
		c.rotation = cos(k) * 0.25
		# Vue de côté, une carte paraît plus étroite.
		var taille := _hauteur * (0.15 + 0.025 * pres) / c.texture.get_height()
		c.scale = Vector2(taille * (0.45 + 0.55 * absf(sin(k))), taille)
		c.modulate = Color.WHITE if pres > 0 else Color(0.62, 0.58, 0.7)
		var ou: Node = _devant if pres > 0 else self
		if c.get_parent() != ou:
			c.reparent(ou, false)
