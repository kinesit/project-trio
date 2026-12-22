class_name Aura
extends Node3D
## L'aura d'un héros au niveau maximum : flammes d'énergie, cercle au sol et éclats qui montent.

const FLAMMES := preload("res://materiaux/aura.gdshader")
const FORMES := preload("res://materiaux/effet.gdshader")
const ECLATS := 18

var couleur := Color("ffcf6a")
var hauteur := 2.5
var _essaim := MultiMesh.new()
var _temps := randf() * 10.0


func _ready() -> void:
	for i in 2:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.95 - i * 0.25
		cone.bottom_radius = 0.72 - i * 0.14
		cone.height = hauteur * (1.15 - i * 0.2)
		cone.cap_top = false
		cone.cap_bottom = false
		cone.radial_segments = 28
		var m := ShaderMaterial.new()
		m.shader = FLAMMES
		m.set_shader_parameter("couleur", couleur if i == 0 else couleur.lightened(0.2))
		m.set_shader_parameter("vitesse", 0.7 + i * 0.35)
		m.set_shader_parameter("force", 0.72 - i * 0.2)
		_ajouter(cone, m).position.y = cone.height / 2
	var plan := QuadMesh.new()
	plan.size = Vector2(2.3, 2.3)
	var sol := _ajouter(plan, _matiere(2, Color(couleur, 0.85)))
	sol.rotation.x = -PI / 2
	sol.position.y = 0.04
	var eclat := SphereMesh.new()
	eclat.radius = 0.05
	eclat.height = 0.16
	eclat.radial_segments = 4
	eclat.rings = 1
	_essaim.transform_format = MultiMesh.TRANSFORM_3D
	_essaim.mesh = eclat
	_essaim.instance_count = ECLATS
	var o := MultiMeshInstance3D.new()
	o.multimesh = _essaim
	o.material_override = _matiere(0, couleur.lightened(0.4))
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)


func _matiere(forme: int, c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FORMES
	m.set_shader_parameter("forme", forme)
	m.set_shader_parameter("couleur", c)
	return m


func _ajouter(mesh: Mesh, m: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	return o


func _process(delta: float) -> void:
	_temps += delta
	for i in ECLATS:
		var k := fmod(_temps * (0.35 + (i % 5) * 0.06) + i * 0.618, 1.0)
		var a := i * 2.4 + _temps * 0.8
		var r := 0.75 + (i % 3) * 0.14
		var taille := sin(k * PI) * (0.7 + (i % 4) * 0.2)
		_essaim.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(taille, 0.001)), Vector3(cos(a) * r, k * hauteur * 1.15, sin(a) * r)))
