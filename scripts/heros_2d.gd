class_name Heros2D
extends Node2D
## Un héros à l'écran : son illustration, animée, avec les couleurs de ses pièces équipées.
## Le point (0, 0) est entre ses pieds.

const SHADER := preload("res://materiaux/heros.gdshader")

## Où sont les bras et les armes sur chaque illustration, en pixels : [épaule, main, bout de l'arme, autre bout].
## Le bras A est celui qui frappe ou qui lance les sorts.
const BRAS := {
	"guerrier": {"a": [Vector2(330, 300), Vector2(237, 585), Vector2(237, 585), Vector2(70, 922)], "b": [Vector2(487, 300), Vector2(594, 560), Vector2(594, 560), Vector2(750, 800)]},
	"mage": {"a": [Vector2(359, 237), Vector2(248, 400), Vector2(215, 330), Vector2(250, 400)], "b": [Vector2(544, 237), Vector2(624, 404), Vector2(739, 60), Vector2(610, 560)]},
	"chevalier_mage": {"a": [Vector2(398, 219), Vector2(361, 515), Vector2(361, 515), Vector2(83, 913)], "b": [Vector2(648, 237), Vector2(741, 515), Vector2(741, 515), Vector2(745, 530)]},
}

static var _filet: ArrayMesh

## Hauteur en pixels.
var hauteur := 400.0
var dessin := MeshInstance2D.new()
## Attitude en cours : angle_a, angle_b, buste, flexion.
var pose := {"angle_a": 0.0, "angle_b": 0.0, "buste": 0.0, "flexion": 0.0}
var _mouvement: Tween
var _temps := randf() * 10.0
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
	h.dessin.mesh = _quadrillage()
	var t := h.dessin.texture.get_size()
	h.matiere.set_shader_parameter("taille", t)
	for k in BRAS.get(classe, {}):
		var b: Array = BRAS[classe][k]
		h.matiere.set_shader_parameter("bras_" + k, Vector4(b[0].x, b[0].y, b[1].x, b[1].y))
		h.matiere.set_shader_parameter("arme_" + k, Vector4(b[2].x, b[2].y, b[3].x, b[3].y))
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


## Prend une attitude : {"angle_a": -1.2, "buste": -0.1…}. Ce qui n'est pas dit revient au repos.
func prendre_pose(p: Dictionary, duree := 0.15, elan := Tween.EASE_OUT) -> void:
	if _mouvement:
		_mouvement.kill()
	_mouvement = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(elan)
	for k: String in pose:
		_mouvement.tween_method(func(v: float) -> void: pose[k] = v, pose[k], float(p.get(k, 0.0)), duree)


func _process(d: float) -> void:
	_temps += d
	# Au repos, les bras et le buste ne sont jamais tout à fait immobiles.
	var r := sin(_temps * 1.9)
	matiere.set_shader_parameter("angle_a", pose.angle_a + r * 0.035)
	matiere.set_shader_parameter("angle_b", pose.angle_b - sin(_temps * 1.9 + 0.8) * 0.03)
	matiere.set_shader_parameter("buste", pose.buste + sin(_temps * 1.9 + 0.4) * 0.012)
	matiere.set_shader_parameter("flexion", pose.flexion + (r + 1.0) * 3.0)


## Un filet de petits triangles, le même pour tous les héros.
static func _quadrillage() -> ArrayMesh:
	if _filet:
		return _filet
	var nx := 40
	var ny := 52
	var points := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in ny + 1:
		for x in nx + 1:
			points.append(Vector2(x * 800.0 / nx - 400, y * 1000.0 / ny - 1000))
			uv.append(Vector2(float(x) / nx, float(y) / ny))
			if x < nx and y < ny:
				var i := y * (nx + 1) + x
				indices.append_array([i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = points
	t[Mesh.ARRAY_TEX_UV] = uv
	t[Mesh.ARRAY_INDEX] = indices
	_filet = ArrayMesh.new()
	_filet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return _filet
