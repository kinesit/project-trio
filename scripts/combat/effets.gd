class_name Effets
extends Node2D
## Les effets visuels des sorts, dessinés par-dessus le combat. Tout est à usage unique et s'efface seul.

static var _halo: GradientTexture2D
var _lumiere := CanvasItemMaterial.new()


func _init() -> void:
	_lumiere.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


## Une tache ronde et douce de 128 pixels, blanche.
static func halo_doux() -> GradientTexture2D:
	if _halo == null:
		_halo = GradientTexture2D.new()
		_halo.width = 128
		_halo.height = 128
		_halo.fill = GradientTexture2D.FILL_RADIAL
		_halo.fill_from = Vector2(0.5, 0.5)
		_halo.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.offsets = [0.0, 0.35, 1.0]
		g.colors = [Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)]
		_halo.gradient = g
	return _halo


## Une lueur ronde de « r » pixels de rayon.
func lueur(p: Vector2, c: Color, r: float, duree := 0.35, grandit := 1.5) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = halo_doux()
	s.material = _lumiere
	s.modulate = c
	s.position = p
	s.scale = Vector2.ONE * r / 64.0
	add_child(s)
	var t := create_tween().set_parallel()
	t.tween_property(s, "scale", s.scale * grandit, duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(s, "modulate:a", 0.0, duree)
	t.chain().tween_callback(s.queue_free)
	return s


func etincelles(p: Vector2, c: Color, nombre := 16, force := 320.0, taille := 7.0, chute := 600.0) -> void:
	var e := CPUParticles2D.new()
	e.position = p
	e.texture = halo_doux()
	e.material = _lumiere
	e.amount = nombre
	e.one_shot = true
	e.explosiveness = 0.95
	e.lifetime = 0.7
	e.spread = 180.0
	e.gravity = Vector2(0, chute)
	e.initial_velocity_min = force * 0.35
	e.initial_velocity_max = force
	e.scale_amount_min = taille / 90.0
	e.scale_amount_max = taille / 36.0
	var g := Gradient.new()
	g.colors = [Color.WHITE.lerp(c, 0.35), Color(c, 0)]
	e.color_ramp = g
	add_child(e)
	e.emitting = true
	e.finished.connect(e.queue_free)


## Poussières qui montent autour des pieds.
func aura(p: Vector2, c: Color, nombre := 20) -> void:
	for i in nombre:
		var q := p + Vector2(randf_range(-80, 80), randf_range(-14, 14))
		var s := lueur(q, c, randf_range(5, 13), randf_range(0.5, 0.95), 0.6)
		create_tween().tween_property(s, "position:y", q.y - randf_range(110, 260), 0.95).set_ease(Tween.EASE_OUT)


func explosion(p: Vector2, c: Color, taille := 1.0) -> void:
	lueur(p, Color.WHITE, 60 * taille, 0.2)
	lueur(p, c, 105 * taille, 0.42, 1.7)
	onde(p, c, taille)
	etincelles(p, c, int(18 * taille), 400.0 * sqrt(taille))


## Un anneau qui s'élargit.
func onde(p: Vector2, c: Color, taille := 1.0, plat := false) -> void:
	var l := Line2D.new()
	for i in 41:
		l.add_point(Vector2.from_angle(i * TAU / 40) * 100)
	l.width = 13
	l.default_color = c
	l.material = _lumiere
	l.position = p
	var forme := Vector2(1, 0.27) if plat else Vector2.ONE
	l.scale = forme * 0.2 * taille
	add_child(l)
	var t := create_tween().set_parallel()
	t.tween_property(l, "scale", forme * 1.25 * taille, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(l, "modulate:a", 0.0, 0.45)
	t.tween_property(l, "width", 2.0, 0.45)
	t.chain().tween_callback(l.queue_free)


## Un cercle magique au sol : deux anneaux et une étoile, qui tournent.
func cercle(p: Vector2, c: Color, taille := 1.0, duree := 0.9) -> void:
	var support := Node2D.new()
	support.position = p
	support.scale = Vector2(1, 0.27) * taille
	add_child(support)
	var tourne := Node2D.new()
	support.add_child(tourne)
	for k in 4:
		var l := Line2D.new()
		if k < 2:
			for i in 49:
				l.add_point(Vector2.from_angle(i * TAU / 48) * [118.0, 92.0][k])
		else:
			for i in 4:
				l.add_point(Vector2.from_angle(i * TAU / 3 + k * PI / 3) * 92)
		l.width = 7 if k == 0 else 5
		l.default_color = Color(c, 0.95)
		l.material = _lumiere
		tourne.add_child(l)
	lueur(p, Color(c, 0.6), 90 * taille, duree)
	support.modulate.a = 0
	var t := create_tween()
	t.tween_property(support, "modulate:a", 1.0, duree * 0.2)
	t.tween_interval(duree * 0.45)
	t.tween_property(support, "modulate:a", 0.0, duree * 0.35)
	t.tween_callback(support.queue_free)
	create_tween().tween_property(tourne, "rotation", 2.2, duree)


## La trace d'une lame : un croissant qui s'ouvre puis s'efface.
func entaille(p: Vector2, c: Color, angle := 0.0, taille := 1.0) -> void:
	for k in 2:
		var g := Polygon2D.new()
		var l := PackedVector2Array()
		for i in 25:
			l.append(Vector2.from_angle(lerpf(-1.35, 1.35, i / 24.0)) * 130)
		for i in 25:
			var a := lerpf(1.35, -1.35, i / 24.0)
			l.append(Vector2.from_angle(a) * (130 - (40 - k * 22) * cos(a * 1.16)))
		g.polygon = l
		g.color = c if k == 0 else Color.WHITE
		g.material = _lumiere
		g.position = p - Vector2.from_angle(angle) * 75 * taille
		g.rotation = angle - 0.7
		g.scale = Vector2(0.75, 0.75) * taille
		add_child(g)
		var t := create_tween().set_parallel()
		t.tween_property(g, "rotation", angle + 0.35, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		t.tween_property(g, "scale", Vector2(1.15, 1.15) * taille, 0.26).set_ease(Tween.EASE_OUT)
		t.tween_property(g, "modulate:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(g.queue_free)


func projectile(de: Vector2, a: Vector2, c: Color, taille := 1.0, duree := 0.3, courbe := 60.0) -> void:
	var s := Node2D.new()
	s.position = de
	add_child(s)
	for k in [[c, 46.0], [Color.WHITE, 20.0]]:
		var h := Sprite2D.new()
		h.texture = halo_doux()
		h.material = _lumiere
		h.modulate = k[0]
		h.scale = Vector2.ONE * k[1] * taille / 64.0
		s.add_child(h)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		s.position = de.lerp(a, k) + Vector2(0, -sin(k * PI) * courbe)
		if randf() < 0.75:
			lueur(s.position, c, 24 * taille, 0.28, 0.3), 0.0, 1.0, duree)
	t.tween_callback(s.queue_free)


func fleche(de: Vector2, a: Vector2, c: Color, duree := 0.2) -> void:
	var l := Line2D.new()
	l.points = [Vector2(-95, 0), Vector2(0, 0)]
	l.width = 13
	var g := Gradient.new()
	g.colors = [Color(c, 0), Color.WHITE]
	l.gradient = g
	l.material = _lumiere
	l.position = de
	l.rotation = (a - de).angle()
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "position", a, duree)
	t.tween_callback(l.queue_free)


## Une colonne de lumière plantée au sol.
func colonne(p: Vector2, c: Color, largeur := 1.0, duree := 0.45) -> void:
	for k in [[c, 150.0], [Color.WHITE, 50.0]]:
		var s := Sprite2D.new()
		s.texture = halo_doux()
		s.material = _lumiere
		s.modulate = k[0]
		s.position = p + Vector2(0, -260)
		s.scale = Vector2(k[1] * largeur / 128.0, 6.2)
		add_child(s)
		var t := create_tween().set_parallel()
		t.tween_property(s, "scale:x", 0.0, duree).set_ease(Tween.EASE_IN)
		t.tween_property(s, "modulate:a", 0.0, duree).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(s.queue_free)


func foudre(p: Vector2, c: Color) -> void:
	for k in 3:
		var l := Line2D.new()
		var x := randf_range(-90, 90)
		for i in 10:
			l.add_point(Vector2(p.x + lerpf(x, 0, i / 9.0) + (randf_range(-34, 34) if i < 9 else 0.0), lerpf(-60, p.y + 60, i / 9.0)))
		l.width = [22, 9, 5][k]
		l.default_color = c if k == 0 else Color.WHITE
		l.material = _lumiere
		add_child(l)
		var t := create_tween()
		t.tween_property(l, "modulate:a", 0.25, 0.07)
		t.tween_property(l, "modulate:a", 1.0, 0.04)
		t.tween_property(l, "modulate:a", 0.0, 0.22)
		t.tween_callback(l.queue_free)


## Des pics qui jaillissent du sol.
func pics(p: Vector2, clair: Color, sombre: Color, taille := 1.0) -> void:
	for i in 7:
		var x := (i - 3) * 27.0 * taille
		var h := (190.0 - absf(i - 3) * 32.0) * taille * randf_range(0.85, 1.15)
		var pic := Node2D.new()
		pic.position = p + Vector2(x, 12 - absf(i - 3) * 3)
		pic.rotation = (i - 3) * 0.13
		for k in 2:
			var g := Polygon2D.new()
			g.polygon = [Vector2(-17 * taille, 0), Vector2(0, -h), Vector2(17 * taille, 0)] if k == 0 else [Vector2(0, 0), Vector2(0, -h), Vector2(17 * taille, 0)]
			g.color = clair if k == 0 else sombre
			pic.add_child(g)
		pic.scale = Vector2(1, 0.02)
		add_child(pic)
		var t := create_tween()
		t.tween_interval(absf(i - 3) * 0.02)
		t.tween_property(pic, "scale:y", 1.0, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_interval(0.35)
		t.tween_property(pic, "modulate:a", 0.0, 0.25)
		t.tween_callback(pic.queue_free)


## Une vague au sol, qui traverse les ennemis.
func vague(x1: float, x2: float, y: float, c: Color, duree := 0.5) -> void:
	for i in 16:
		var k := i / 15.0
		get_tree().create_timer(k * duree).timeout.connect(func() -> void:
			var p := Vector2(lerpf(x1, x2, k), y + randf_range(-28, 28))
			lueur(p + Vector2(0, -40), c, randf_range(60, 100), 0.45)
			etincelles(p, c, 8, 420.0, 8.0))


func tornade(p: Vector2, c: Color, taille := 1.0, duree := 0.9) -> void:
	var s := Node2D.new()
	s.position = p
	add_child(s)
	var anneaux := []
	for i in 9:
		var l := Line2D.new()
		for j in 27:
			l.add_point(Vector2.from_angle(j * TAU / 30) * Vector2(1, 0.24) * (22 + i * 12) * taille)
		l.width = 12 - i * 0.6
		l.default_color = Color(c.lerp(Color.WHITE, 0.35 if i % 2 else 0.0), 0.75)
		l.material = _lumiere
		l.position.y = -i * 32 * taille
		s.add_child(l)
		anneaux.append(l)
	s.modulate.a = 0
	var t := create_tween()
	t.tween_property(s, "modulate:a", 1.0, duree * 0.2)
	t.tween_interval(duree * 0.5)
	t.tween_property(s, "modulate:a", 0.0, duree * 0.3)
	t.tween_callback(s.queue_free)
	create_tween().tween_method(func(k: float) -> void:
		for i in anneaux.size():
			anneaux[i].position.x = sin(k * 24.0 + i * 0.7) * 17 * taille
			anneaux[i].scale.x = 1.0 + 0.14 * sin(k * 31.0 + i), 0.0, 1.0, duree)


func rayon(de: Vector2, a: Vector2, c: Color) -> void:
	for k in [[c, 80.0], [c, 42.0], [Color.WHITE, 18.0]]:
		var l := Line2D.new()
		l.points = [de, de.lerp(a, 1.35)]
		l.width = k[1]
		l.default_color = Color(k[0], 0.75)
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.material = _lumiere
		add_child(l)
		var t := create_tween()
		t.tween_property(l, "width", k[1] * 1.3, 0.1)
		t.tween_property(l, "width", 0.0, 0.32)
		t.tween_callback(l.queue_free)


## Une épée de lumière géante qui tombe du ciel.
func lame_geante(p: Vector2, c: Color, chute := 0.75) -> void:
	var s := Node2D.new()
	s.position = p + Vector2(0, -760)
	add_child(s)
	for k in [[c, 1.0], [Color.WHITE, 0.5]]:
		var g := Polygon2D.new()
		var e: float = k[1]
		g.polygon = [Vector2(0, 0), Vector2(46 * e, -80), Vector2(36 * e, -430), Vector2(110 * e, -445), Vector2(110 * e, -475), Vector2(20 * e, -475), Vector2(20 * e, -580), Vector2(-20 * e, -580), Vector2(-20 * e, -475), Vector2(-110 * e, -475), Vector2(-110 * e, -445), Vector2(-36 * e, -430), Vector2(-46 * e, -80)]
		g.color = Color(k[0], 0.85)
		g.material = _lumiere
		s.add_child(g)
	var t := create_tween()
	t.tween_property(s, "position", p + Vector2(0, -470), chute * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(s, "position", p + Vector2(0, 14), chute * 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	t.tween_interval(0.25)
	t.tween_property(s, "modulate:a", 0.0, 0.35)
	t.tween_callback(s.queue_free)


## Une sphère noire qui aspire tout.
func sphere(p: Vector2, c: Color, taille := 1.0, duree := 0.85) -> void:
	lueur(p, c, 190 * taille, duree, 0.8)
	var g := Polygon2D.new()
	var l := PackedVector2Array()
	for i in 40:
		l.append(Vector2.from_angle(i * TAU / 40) * 78)
	g.polygon = l
	g.color = Color("0a0414")
	g.position = p
	g.scale = Vector2.ZERO
	add_child(g)
	var bord := Line2D.new()
	bord.points = l
	bord.closed = true
	bord.width = 8
	bord.default_color = c
	bord.material = _lumiere
	g.add_child(bord)
	var t := create_tween()
	t.tween_property(g, "scale", Vector2.ONE * taille, duree * 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(g, "scale", Vector2.ZERO, duree * 0.2)
	t.tween_callback(g.queue_free)
	for i in 26:
		var a := Vector2.from_angle(randf() * TAU) * randf_range(180, 330) * taille
		projectile(p + a, p, c, 0.28, randf_range(0.4, duree), 0.0)


## Une carte à jouer noire et or, de 100 pixels de haut. À placer et animer soi-même.
func carte(c: Color) -> Node2D:
	var n := Node2D.new()
	var bord := PackedVector2Array([Vector2(-34, -44), Vector2(-28, -50), Vector2(28, -50), Vector2(34, -44), Vector2(34, 44), Vector2(28, 50), Vector2(-28, 50), Vector2(-34, 44)])
	var fond := Polygon2D.new()
	fond.polygon = bord
	fond.color = Color("1c1218")
	n.add_child(fond)
	for k in [[1.0, 6.0], [0.8, 2.5]]:
		var l := Line2D.new()
		l.closed = true
		for p in bord:
			l.add_point(p * k[0])
		l.width = k[1]
		l.default_color = Color("f0c060")
		n.add_child(l)
	# Le chat du Roi, au milieu.
	var chat := Polygon2D.new()
	chat.polygon = [Vector2(-17, -20), Vector2(-7, -9), Vector2(7, -9), Vector2(17, -20), Vector2(17, 4), Vector2(0, 19), Vector2(-17, 4)]
	chat.color = c
	n.add_child(chat)
	for x in [-7, 7]:
		var oeil := Polygon2D.new()
		oeil.polygon = [Vector2(x - 4, 0), Vector2(x, -3), Vector2(x + 4, 0), Vector2(x, 3)]
		oeil.color = Color("1c1218")
		n.add_child(oeil)
	add_child(n)
	return n


## Une carte qui vole en tournoyant et laisse une traînée.
func lancer_carte(de: Vector2, a: Vector2, c: Color, duree := 0.3, taille := 0.62) -> void:
	var n := carte(c)
	n.position = de
	var courbe := randf_range(-90, 40)
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		n.position = de.lerp(a, k) + Vector2(0, sin(k * PI) * courbe)
		n.rotation = k * 13.0
		n.scale = Vector2(cos(k * 9.0) * 0.35 + 0.65, 1) * taille
		lueur(n.position, c, 22, 0.25, 0.3), 0.0, 1.0, duree)
	t.tween_callback(n.queue_free)


## Une carte tirée au-dessus d'un héros : elle se retourne, puis s'envole.
func tirer_carte(p: Vector2, c: Color) -> void:
	var n := carte(c)
	n.position = p
	n.scale = Vector2(0, 1.1)
	lueur(p, c, 90, 0.7)
	var t := create_tween()
	t.tween_property(n, "scale:x", 1.1, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.42)
	t.tween_property(n, "position:y", p.y - 70, 0.22)
	t.parallel().tween_property(n, "modulate:a", 0.0, 0.22)
	t.tween_callback(n.queue_free)


## Une carte géante qui tourne dans le ciel, puis s'abat.
func carte_geante(p: Vector2, c: Color, chute := 0.8) -> void:
	var n := carte(c)
	n.position = p + Vector2(0, -430)
	n.scale = Vector2.ZERO
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		n.scale = Vector2(cos(k * TAU * 2.0), 1) * 3.0 * k, 0.0, 1.0, chute * 0.72)
	t.tween_property(n, "position", p + Vector2(0, -120), chute * 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUART)
	t.tween_interval(0.18)
	t.tween_property(n, "modulate:a", 0.0, 0.3)
	t.tween_callback(n.queue_free)
