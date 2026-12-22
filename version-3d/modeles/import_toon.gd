@tool
extends EditorScenePostImport
## Appelé par Godot à l'import de chaque .glb : remplace les matériaux par ceux du style cartoon.

const RUBAN := preload("res://materiaux/ruban.gdshader")


func _post_import(scene: Node) -> Object:
	_parcourir(scene)
	return scene


func _parcourir(n: Node) -> void:
	if n is MeshInstance3D:
		if String(n.name).begins_with("ruban"):
			_ruban(n)
		else:
			for i in n.mesh.get_surface_count():
				_habiller(n.mesh, i)
	for e in n.get_children():
		_parcourir(e)


func _habiller(mesh: ArrayMesh, i: int) -> void:
	var ancien := mesh.surface_get_material(i) as BaseMaterial3D
	if ancien == null:
		return
	# Les noms viennent de l'export ; un modèle trouvé ailleurs garde ses propres matériaux.
	var nom := ancien.resource_name
	if nom not in ["toon", "toon_double", "lueur", "flamme"]:
		return
	var m: ShaderMaterial = load("res://materiaux/%s.tres" % nom)
	if ancien.albedo_texture:
		m = m.duplicate()
		m.set_shader_parameter("motif", ancien.albedo_texture)
	mesh.surface_set_material(i, m)


func _ruban(n: MeshInstance3D) -> void:
	var r: Dictionary = n.get_meta("extras", {}).get("ruban", {})
	var m := ShaderMaterial.new()
	m.shader = RUBAN
	m.set_shader_parameter("couleur", Color(String(r.c)))
	m.set_shader_parameter("bord", Color(String(r.edge)))
	m.set_shader_parameter("attache", Vector3(r.x, r.y, r.z))
	m.set_shader_parameter("longueur", r.l)
	m.set_shader_parameter("largeur", r.w)
	m.set_shader_parameter("cote", r.sx)
	m.set_shader_parameter("montee", r.get("rise", 0.0))
	m.set_shader_parameter("chute", r.drop)
	m.set_shader_parameter("decalage", r.ph)
	n.mesh.surface_set_material(0, m)
	# Le ruban se déforme hors de son rectangle d'origine : on élargit sa zone de visibilité.
	n.custom_aabb = AABB(Vector3(-1.5, -1.5, -1.5), Vector3(3, 3, 3))
