class_name Heros2D
extends Node2D
## Un héros à l'écran : son illustration, animée, avec les couleurs de ses pièces équipées.
## Le point (0, 0) est entre ses pieds.

const SHADER := preload("res://materiaux/heros.gdshader")

## Hauteur en pixels.
var hauteur := 400.0
var dessin := Sprite2D.new()
var matiere := ShaderMaterial.new()


static func creer(classe: String, hauteur_ := 400.0) -> Heros2D:
	var h := Heros2D.new()
	h.hauteur = hauteur_
	h.dessin.texture = load("res://images/personnages/%s.png" % classe)
	h.matiere.shader = SHADER
	h.matiere.set_shader_parameter("masque", load("res://images/personnages/%s_masque.png" % classe))
	h.matiere.set_shader_parameter("phase", randf() * 10.0)
	h.dessin.material = h.matiere
	h.dessin.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	h.dessin.centered = false
	var t := h.dessin.texture.get_size()
	h.dessin.offset = Vector2(-t.x * 0.5, -t.y)
	h.dessin.scale = Vector2.ONE * hauteur_ / t.y
	h.add_child(h.dessin)
	return h


## Montre une pièce équipée. « piece » : arme, cape, tenue ou contour. Une couleur transparente remet le dessin d'origine.
func porter(piece: String, couleur: Color) -> void:
	matiere.set_shader_parameter(piece, couleur)


## Montre tous les objets d'une fiche de héros (voir Partie.fiche). Un objet épique ou légendaire fait briller le contour.
func habiller(objets: Array) -> void:
	for p in ["arme", "cape", "tenue", "contour"]:
		porter(p, Color.TRANSPARENT)
	var plus_rare := 1
	for o: Dictionary in objets:
		var m: ModeleObjet = load("res://donnees/modeles/%s.tres" % o.modele)
		porter(o.piece, m.get(o.piece))
		if int(o.rarete) > plus_rare:
			plus_rare = int(o.rarete)
			porter("contour", Color(m.arme, 0.55 if plus_rare == 2 else 1.0))


func eclair() -> void:
	create_tween().tween_method(func(k: float) -> void: matiere.set_shader_parameter("eclat", k), 0.9, 0.0, 0.25)
