class_name Equipe
extends CharacterBody3D
## Le trio en exploration : la première classe choisie mène, les deux autres suivent ses pas.
## Flèches ou ZQSD (WASD sur un clavier anglais) pour marcher, Maj pour marcher lentement, clic droit pour tourner la vue.

@export var vitesse := 6.0
@export var vitesse_lente := 2.8
## Distance entre le meneur et ceux qui le suivent.
@export var ecart := 1.5
## Décalage des suiveurs sur les côtés.
@export var largeur := 0.85

var angle_camera := 0.0
## Vrai pendant un dialogue ou un menu.
var bloque := false
var _hauteur_camera := -0.36
var _traces: Array[Vector3] = []
var _suiveurs: Array[Personnage] = []
var _proche: Interactif

var _meneur: Personnage

@onready var _pivot: Node3D = $Pivot
@onready var _bras: SpringArm3D = $Pivot/Bras


func _ready() -> void:
	add_to_group("equipe")
	_bras.add_excluded_object(get_rid())
	Partie.equipe_changee.connect(_recomposer)
	_composer()
	placer(global_position, rotation.y)


## Fait apparaître les trois classes choisies.
func _composer() -> void:
	for p: Personnage in [_meneur] + _suiveurs:
		if p:
			p.queue_free()
	_suiveurs.clear()
	var classes := Partie.classes()
	for i in classes.size():
		var p: Personnage = classes[i].modele.instantiate()
		p.top_level = i > 0
		add_child(p)
		p.changer_repos(Poses.DEBOUT)
		if Partie.niveau_de(Partie.equipe[i]) == Partie.NIVEAU_MAX:
			p.montrer_aura(classes[i].couleur)
		if i == 0:
			_meneur = p
		else:
			_suiveurs.append(p)


func _recomposer() -> void:
	_composer()
	placer(global_position, angle_camera)


## Pose le trio à un endroit, regard et caméra tournés vers « angle ».
func placer(position_: Vector3, angle: float) -> void:
	rotation = Vector3.ZERO
	global_position = position_
	velocity = Vector3.ZERO
	angle_camera = angle
	_meneur.rotation.y = angle + PI
	_traces.clear()
	var arriere := Vector3(sin(angle), 0, cos(angle))
	for i in 60:
		_traces.push_back(position_ + arriere * i * 0.1)
	for i in _suiveurs.size():
		_suiveurs[i].global_position = _place(i)
		_suiveurs[i].rotation.y = angle + PI
	_placer_camera()


func _physics_process(delta: float) -> void:
	var d := Vector2.ZERO
	if not bloque:
		d = Vector2(
			_touche(KEY_D, KEY_RIGHT) - _touche(KEY_A, KEY_LEFT),
			_touche(KEY_S, KEY_DOWN) - _touche(KEY_W, KEY_UP)).limit_length()
	var v := vitesse_lente if Input.is_key_pressed(KEY_SHIFT) else vitesse
	var dir := Vector3(d.x, 0, d.y).rotated(Vector3.UP, angle_camera)
	velocity.x = move_toward(velocity.x, dir.x * v, delta * 40)
	velocity.z = move_toward(velocity.z, dir.z * v, delta * 40)
	velocity.y = -0.5 if is_on_floor() else velocity.y - 20 * delta
	move_and_slide()
	var allure := Vector2(velocity.x, velocity.z).length()
	_meneur.marche = clampf(allure / vitesse, 0, 1)
	if allure > 0.3:
		_meneur.rotation.y = lerp_angle(_meneur.rotation.y, atan2(velocity.x, velocity.z), delta * 12)
		# La vue se recale doucement derrière le trio quand on tourne.
		angle_camera -= d.x * delta * 1.1
	if _traces[0].distance_to(global_position) > 0.1:
		_traces.push_front(global_position)
		_traces.resize(mini(_traces.size(), 80))
	_suivre(delta)
	_placer_camera()
	_chercher()


func _touche(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


## Le point du chemin parcouru situé à « distance » mètres derrière le meneur.
func _trace(distance: float) -> Vector3:
	var p := global_position
	for t in _traces:
		var l := p.distance_to(t)
		if l >= distance:
			return p.lerp(t, distance / l)
		distance -= l
		p = t
	return p


## La place d'un suiveur : derrière le meneur, un de chaque côté.
func _place(i: int) -> Vector3:
	var distance := ecart * (1.0 + 0.25 * i)
	var p := _trace(distance)
	var avant := _trace(distance - 0.6) - p
	avant.y = 0
	return p + avant.normalized().cross(Vector3.UP) * largeur * (1 if i == 0 else -1)


func _suivre(delta: float) -> void:
	for i in _suiveurs.size():
		var s := _suiveurs[i]
		var but := _place(i)
		var avant := s.global_position
		s.global_position = avant.lerp(but, 1.0 - exp(-delta * 12))
		var pas := s.global_position - avant
		pas.y = 0
		var allure := pas.length() / delta
		s.marche = lerpf(s.marche, clampf(allure / vitesse, 0, 1) if allure > 0.4 else 0.0, 0.3)
		if allure > 0.4:
			s.rotation.y = lerp_angle(s.rotation.y, atan2(pas.x, pas.z), delta * 10)


func _placer_camera() -> void:
	_pivot.global_position = global_position + Vector3(0, 2.3, 0)
	_pivot.global_rotation = Vector3(_hauteur_camera, angle_camera, 0)


## Trouve l'objet utilisable le plus proche et affiche son invite.
func _chercher() -> void:
	var meilleur: Interactif = null
	var min_d := INF
	if not bloque:
		for n: Interactif in get_tree().get_nodes_in_group("interactif"):
			var d := n.global_position.distance_to(global_position)
			if n.disponible() and d < n.rayon and d < min_d:
				meilleur = n
				min_d = d
	_proche = meilleur
	Zone.actuelle.interface.inviter("E : " + meilleur.invite if meilleur else "")


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		angle_camera -= e.relative.x * 0.006
		_hauteur_camera = clampf(_hauteur_camera - e.relative.y * 0.004, -1.0, -0.05)
	if e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_E and _proche and not bloque:
		get_viewport().set_input_as_handled()
		_proche.interagir()
