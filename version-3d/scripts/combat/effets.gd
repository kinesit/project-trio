class_name Effets
extends Node3D
## Les effets visuels des sorts. Chaque fonction affiche un effet qui disparaît tout seul.

const SHADER := preload("res://materiaux/effet.gdshader")

var camera: Camera3D
var _bille := SphereMesh.new()
var _eclat := SphereMesh.new()
var _plan := QuadMesh.new()
var _colonne := CylinderMesh.new()


func _init() -> void:
	_bille.radius = 1.0
	_bille.height = 2.0
	_bille.radial_segments = 24
	_bille.rings = 12
	_eclat.radius = 1.0
	_eclat.height = 2.0
	_eclat.radial_segments = 4
	_eclat.rings = 1
	_plan.size = Vector2(2, 2)
	_colonne.top_radius = 1.0
	_colonne.bottom_radius = 1.0
	_colonne.height = 1.0
	_colonne.cap_top = false
	_colonne.cap_bottom = false


func _matiere(couleur: Color, forme: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("couleur", couleur)
	m.set_shader_parameter("forme", forme)
	return m


## Affiche une forme pendant « duree » ; « maj » reçoit l'objet et l'avancement (0 à 1).
func _montrer(mesh: Mesh, couleur: Color, forme: int, duree: float, maj: Callable) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	var m := _matiere(couleur, forme)
	o.material_override = m
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	var pas := func(k: float) -> void:
		var alpha: float = maj.call(o, k)
		m.set_shader_parameter("couleur", Color(couleur, alpha))
	pas.call(0.0)
	var t := create_tween()
	t.tween_method(pas, 0.0, 1.0, duree)
	t.tween_callback(o.queue_free)
	return o


func etincelles(p: Vector3, couleur: Color, nombre := 14, force := 5.0, taille := 0.09) -> void:
	var essaim := MultiMesh.new()
	essaim.transform_format = MultiMesh.TRANSFORM_3D
	essaim.mesh = _eclat
	essaim.instance_count = nombre
	var vitesses: Array[Vector3] = []
	for i in nombre:
		var a := randf() * TAU
		var h := randf_range(-1.0, 1.0)
		var r := sqrt(1.0 - h * h)
		vitesses.append(Vector3(cos(a) * r, h + 0.35, sin(a) * r) * force * randf_range(0.4, 1.0))
	var o := MultiMeshInstance3D.new()
	o.multimesh = essaim
	o.material_override = _matiere(couleur, 0)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	o.global_position = p
	var t := create_tween()
	t.tween_method(func(s: float) -> void:
		for i in nombre:
			var echelle := taille * (0.6 + 0.8 * i / nombre) * (1.0 - s / 0.7) + 0.001
			var position_ := vitesses[i] * s + Vector3.DOWN * 4.5 * s * s
			essaim.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, s * 9.0).scaled(Vector3.ONE * echelle), position_)),
		0.0, 0.7, 0.7)
	t.tween_callback(o.queue_free)


## Anneau qui grandit face à la caméra.
func onde(p: Vector3, couleur: Color, rayon := 2.0) -> void:
	_montrer(_plan, couleur, 1, 0.35, func(o: MeshInstance3D, k: float) -> float:
		o.global_position = p
		o.global_basis = camera.global_basis.scaled_local(Vector3.ONE * (0.2 + rayon * ease(k, 0.4)))
		return 1.0 - k)


## Cercle magique au sol.
func cercle(p: Vector3, couleur: Color, rayon := 1.3, duree := 0.9) -> void:
	_montrer(_plan, couleur, 2, duree, func(o: MeshInstance3D, k: float) -> float:
		o.global_position = Vector3(p.x, 0.06, p.z)
		o.rotation = Vector3(-PI / 2, 0, 0)
		o.scale = Vector3.ONE * rayon * minf(1.0, 0.3 + k * 5.0)
		return minf(1.0, (1.0 - k) * 3.0))


## Trace courbe d'une lame.
func entaille(p: Vector3, couleur: Color, angle: float, taille := 1.4) -> void:
	_montrer(_plan, couleur, 3, 0.3, func(o: MeshInstance3D, k: float) -> float:
		o.global_position = p + Vector3(0, 0, 0.6)
		o.global_basis = (camera.global_basis * Basis(Vector3.BACK, angle)).scaled_local(Vector3(taille, taille * minf(1.0, 0.4 + k * 4.0), 1))
		return minf(1.0, (1.0 - k) * 2.0))


func explosion(p: Vector3, couleur: Color, rayon := 1.2) -> void:
	_montrer(_bille, couleur, 0, 0.4, func(o: MeshInstance3D, k: float) -> float:
		o.global_position = p
		o.scale = Vector3.ONE * rayon * (0.2 + 0.8 * ease(k, 0.3))
		return 0.75 * (1.0 - k))
	onde(p, couleur, rayon * 1.6)


func colonne(p: Vector3, couleur: Color, rayon := 0.9, hauteur := 4.0, duree := 0.5) -> void:
	_montrer(_colonne, couleur, 4, duree, func(o: MeshInstance3D, k: float) -> float:
		var h := hauteur * minf(1.0, k * 4.0) + 0.01
		o.global_position = Vector3(p.x, h / 2, p.z)
		o.scale = Vector3(rayon * (1.0 - k * 0.5), h, rayon * (1.0 - k * 0.5))
		return 0.8 * (1.0 - k))


func eclair(p: Vector3) -> void:
	for i in 3:
		var a := Vector3(p.x + (i - 1) * 0.6, 8, p.z - 0.4)
		for j in 6:
			var b := a.lerp(p, 1.0 / (6 - j)) + (Vector3(randf_range(-0.4, 0.4), 0, 0) if j < 5 else Vector3.ZERO)
			_segment(a, b, Color("fff3a0") if i == 1 else Color("ffe45c"), 0.09 - 0.025 * absi(i - 1), 0.28)
			a = b


func _segment(a: Vector3, b: Vector3, couleur: Color, r: float, duree: float) -> void:
	_montrer(_colonne, couleur, 0, duree, func(o: MeshInstance3D, k: float) -> float:
		_orienter(o, a, b, r * (1.0 - k * 0.5))
		return 1.0 - k * k)


func _orienter(o: MeshInstance3D, a: Vector3, b: Vector3, r: float) -> void:
	o.global_position = (a + b) / 2
	o.global_basis = Basis(Quaternion(Vector3.UP, (b - a).normalized())).scaled_local(Vector3(r, a.distance_to(b), r))


## Boule d'énergie avec sa traînée. Arrive après « duree » secondes.
func projectile(a: Vector3, b: Vector3, couleur: Color, rayon := 0.2, duree := 0.3, arc := 0.0) -> void:
	var trajet := func(k: float) -> Vector3: return a.lerp(b, k) + Vector3.UP * sin(k * PI) * arc
	for i in 6:
		var retard := i * 0.045
		_montrer(_bille, Color.WHITE.lerp(couleur, minf(1.0, 0.4 + i * 0.3)), 0, duree, func(o: MeshInstance3D, k: float) -> float:
			o.global_position = trajet.call(maxf(0.0, k - retard))
			o.scale = Vector3.ONE * rayon * (1.0 - i * 0.14)
			return 1.0 - i * 0.14)


func fleche(a: Vector3, b: Vector3, couleur := Color("fff4df"), duree := 0.22) -> void:
	_montrer(_colonne, couleur, 0, duree, func(o: MeshInstance3D, k: float) -> float:
		var d := (b - a).normalized()
		var p := a.lerp(b, k)
		_orienter(o, p - d * 0.7, p, 0.035)
		return 1.0)


## Petites lumières qui montent autour d'un héros.
func halo(p: Vector3, couleur: Color, nombre := 16) -> void:
	for i in nombre:
		var a := i * TAU / nombre * 2.0
		_montrer(_eclat, couleur, 0, 0.7 + (i % 5) * 0.06, func(o: MeshInstance3D, k: float) -> float:
			o.global_position = p + Vector3(cos(a + k * 4.0) * 0.75, 0.1 + k * (1.6 + (i % 4) * 0.3), sin(a + k * 4.0) * 0.75)
			o.scale = Vector3.ONE * 0.08 * (1.2 - k)
			return 1.0)


## Pics de glace ou de roche qui sortent du sol.
func pics(p: Vector3, clair: Color, fonce: Color, rayon := 0.7) -> void:
	var pic := CylinderMesh.new()
	pic.top_radius = 0.0
	pic.bottom_radius = 1.0
	pic.height = 1.0
	pic.radial_segments = 5
	for i in 7:
		var a := i * 0.9
		var h := 0.9 + (i * 37 % 10) * 0.09
		_montrer(pic, clair if i % 2 else fonce, 0, 0.85, func(o: MeshInstance3D, k: float) -> float:
			var g := minf(1.0, k * 6.0)
			o.global_position = Vector3(p.x + cos(a) * rayon, h * g / 2, p.z + sin(a) * rayon)
			o.rotation = Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4)
			o.scale = Vector3(0.18, h * g + 0.01, 0.18)
			return 0.92 if k < 0.75 else (1.0 - k) * 3.6)


## Sphère sombre qui grossit puis éclate.
func sphere(p: Vector3, couleur := Color("b14dff"), duree := 0.85) -> void:
	_montrer(_bille, Color("0d0616"), 0, duree, func(o: MeshInstance3D, k: float) -> float:
		o.global_position = p
		o.scale = Vector3.ONE * (0.05 + 0.85 * k)
		return 1.0)
	for i in 3:
		_montrer(_plan, [couleur, couleur.lightened(0.6), couleur.darkened(0.4)][i], 1, duree, func(o: MeshInstance3D, k: float) -> float:
			o.global_position = p
			o.rotation = Vector3(1.2 + i * 0.35, i * 0.5, k * 12.0)
			o.scale = Vector3.ONE * (1.0 + i * 0.28) * minf(1.0, k * 3.0)
			return minf(1.0, (1.0 - k) * 6.0))


## Mur de sable, de feu ou d'énergie qui avance vers les monstres.
func vague(depart: float, distance: float, couleur: Color, duree := 0.55) -> void:
	for i in 26:
		var z := -2.8 + (i % 13) * 0.42
		var retard := (i / 13) * 0.12 + absf(z) * 0.03
		var taille := 0.55 + (i * 37 % 10) * 0.05
		_montrer(_bille, couleur.lightened(0.25) if i % 3 == 0 else couleur, 0, duree + 0.2, func(o: MeshInstance3D, k: float) -> float:
			var a := clampf((k - retard) / (1.0 - retard), 0.0, 1.0)
			var h := sin(a * PI)
			o.global_position = Vector3(depart + a * distance, taille * h * 0.8, z)
			o.scale = Vector3(taille * 0.9, taille * (0.3 + 1.7 * h), taille * 0.8) * (0.2 + 0.8 * h)
			return 0.85 * minf(1.0, h * 2.0))


## Tourbillon qui enferme un combattant.
func tornade(p: Vector3, couleur: Color, rayon := 1.0, hauteur := 3.4, duree := 0.95) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 1.15
	cone.bottom_radius = 0.4
	cone.height = 1.0
	for i in 2:
		_montrer(cone, couleur.lightened(0.2 * i), 0, duree, func(o: MeshInstance3D, k: float) -> float:
			var large := rayon * (1.0 - i * 0.3) * minf(1.0, k * 4.0)
			o.global_position = p + Vector3(sin(k * 14.0) * 0.1, hauteur / 2, 0)
			o.scale = Vector3(large, hauteur, large)
			return 0.32 * minf(1.0, (1.0 - k) * 4.0))
	for i in 9:
		var e := i / 8.0
		_montrer(_plan, couleur.lightened(0.35) if i % 3 == 0 else couleur, 1, duree, func(o: MeshInstance3D, k: float) -> float:
			o.global_position = p + Vector3(sin(k * 14.0 + i) * 0.12, 0.1 + e * hauteur, cos(k * 14.0 + i) * 0.12)
			o.rotation = Vector3(-PI / 2 + sin(k * 9.0 + i) * 0.16, 0, 0)
			o.scale = Vector3.ONE * rayon * (0.45 + e * 0.85) * minf(1.0, k * 4.0)
			return minf(1.0, (1.0 - k) * 4.0))
	for i in 34:
		var e := (i * 0.618034) - floorf(i * 0.618034)
		_montrer(_eclat, couleur.lightened(0.3) if i % 2 else couleur.darkened(0.15), 0, duree, func(o: MeshInstance3D, k: float) -> float:
			var h := fmod(e + k * 0.7, 1.0)
			var a := i * 2.4 + k * 15.0
			o.global_position = p + Vector3(cos(a) * rayon * (0.4 + h * 0.8), h * hauteur, sin(a) * rayon * (0.4 + h * 0.8))
			o.scale = Vector3.ONE * (0.09 + (i % 4) * 0.025) * minf(1.0, k * 5.0)
			return minf(1.0, (1.0 - k) * 4.0))


## Rayon continu entre deux points.
func rayon(a: Vector3, b: Vector3, couleur: Color) -> void:
	var bout := b + (b - a).normalized() * 0.6
	for i in 3:
		_montrer(_bille, [couleur, couleur.lightened(0.5), Color.WHITE][i], 0, 0.5, func(o: MeshInstance3D, k: float) -> float:
			var l := clampf(k * 7.0, 0.05, 1.0)
			var c := a.lerp(bout, l)
			_orienter(o, a, c.lerp(a, 0.001), (0.36 - i * 0.12) * (1.0 - k * k) + 0.01)
			o.scale.y *= 0.55
			return [0.45, 0.8, 1.0][i] * (1.0 - k * k))
	explosion(a, couleur, 0.6)


## Une immense lame de lumière tombe du ciel et se plante dans le sol.
func lame_geante(p: Vector3, couleur: Color, duree := 0.75) -> void:
	var lame := PrismMesh.new()
	lame.size = Vector3(1.0, 1.0, 1.0)
	for i in 2:
		_montrer(lame, couleur if i == 0 else couleur.lightened(0.65), 0, duree + 0.45, func(o: MeshInstance3D, k: float) -> float:
			var a := minf(1.0, k * (duree + 0.45) / duree)
			var chute := a * a * a
			o.global_position = p + Vector3(0, lerpf(12.0, 2.6, chute), -0.2 + i * 0.12)
			o.rotation = Vector3(0, 0, PI)
			o.scale = Vector3(1.7 - i * 0.7, 6.4 - i * 0.9, 0.25)
			return 0.9 if k < 0.75 else (1.0 - k) * 3.6)
	_montrer(_colonne, couleur.lightened(0.4), 0, duree + 0.45, func(o: MeshInstance3D, k: float) -> float:
		var a := minf(1.0, k * (duree + 0.45) / duree)
		_orienter(o, p + Vector3(-1.5, lerpf(15.2, 5.8, a * a * a), -0.1), p + Vector3(1.5, lerpf(15.2, 5.8, a * a * a), -0.1), 0.16)
		return 0.95 if k < 0.75 else (1.0 - k) * 3.8)
