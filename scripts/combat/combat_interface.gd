class_name CombatInterface
extends CanvasLayer
## Tout ce qui s'affiche par-dessus le combat : vie, ordre des tours, sorts, défense, fin du combat.

const NOMS_ETATS := {Sort.Etat.BRISE: "Brisé", Sort.Etat.EN_FEU: "En feu", Sort.Etat.RALENTI: "Ralenti", Sort.Etat.MARQUE: "Marqué", Sort.Etat.ENSABLE: "Ensablé"}
const COULEURS := {"": Color("fff6e0"), "or": Color("ffd98a"), "rouge": Color("ff7a6a"), "vert": Color("a4f59a")}

var combat: Combat
var _racine := Control.new()
var _plaques := {}
var _frise := HBoxContainer.new()
var _annonce: Label
var _menu: Control
var _defense := HBoxContainer.new()
var _eclair := ColorRect.new()
## Sort choisi, en attente d'une cible.
var _vise: Sort
var _survol: Combattant
var _fleches := Node2D.new()


func preparer(c: Combat) -> void:
	combat = c
	_racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	_racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_racine)
	for u in combat.unites:
		_plaques[u] = _plaque(u)
	_frise.position = Vector2(24, 16)
	_frise.add_theme_constant_override("separation", 5)
	_racine.add_child(_frise)
	_annonce = Style.label("", 34, Style.CLAIR, true)
	_annonce.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_annonce.offset_top = 62
	_annonce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_annonce.add_theme_constant_override("outline_size", 14)
	_annonce.add_theme_color_override("font_outline_color", Color(Style.NUIT, 0.8))
	_annonce.z_index = 5
	_annonce.modulate.a = 0
	_racine.add_child(_annonce)
	_defense.position = Vector2(395, 610)
	_defense.add_theme_constant_override("separation", 14)
	for d in [["Parer  (E)", "parade"], ["Esquiver  (Espace)", "esquive"]]:
		var b := Style.bouton(d[0])
		b.custom_minimum_size = Vector2(238, 62)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_stylebox_override("normal", Style.boite(Color(Style.NUIT, 0.85), Style.OR, 12))
		b.button_down.connect(func() -> void: combat.defendre(d[1]))
		_defense.add_child(b)
	_defense.visible = false
	_racine.add_child(_defense)
	var quitter := Style.bouton("Quitter")
	quitter.add_theme_font_size_override("font_size", 16)
	quitter.focus_mode = Control.FOCUS_NONE
	quitter.position = Vector2(1180, 14)
	quitter.pressed.connect(func() -> void:
		# Un deuxième appui confirme, pour ne pas perdre un combat par erreur.
		if quitter.text == "Quitter" and not combat.entrainement and not combat.essai:
			quitter.text = "Vraiment ?"
			get_tree().create_timer(2.5, true, false, true).timeout.connect(func() -> void: quitter.text = "Quitter")
			return
		var ligne := Reseau.en_ligne
		var essai := combat.entrainement or combat.essai
		Reseau.quitter()
		Partie.aller("accueil" if ligne or essai else "aventure"))
	_racine.add_child(quitter)
	if combat.entrainement:
		var ignis := Style.bouton("Affronter Ignis", true)
		ignis.add_theme_font_size_override("font_size", 16)
		ignis.focus_mode = Control.FOCUS_NONE
		ignis.position = Vector2(1010, 14)
		ignis.pressed.connect(func() -> void:
			Reseau.preparer_essai(107)
			Partie.aller("combat"))
		_racine.add_child(ignis)
	_racine.add_child(_fleches)
	_fleches.draw.connect(_dessiner_fleches)
	_eclair.color = Color(1, 1, 1, 0)
	_eclair.set_anchors_preset(Control.PRESET_FULL_RECT)
	_eclair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.add_child(_eclair)
	actualiser()


# ---------- Vie et états ----------

func _plaque(u: Combattant) -> Dictionary:
	var l := 210.0 if u.boss else 138.0
	var n := Control.new()
	n.size = Vector2(l, 50)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_racine.add_child(n)
	var nom := Style.label(u.nom, 17)
	nom.size.x = l
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_constant_override("outline_size", 6)
	nom.add_theme_color_override("font_outline_color", Color(Style.NUIT, 0.75))
	n.add_child(nom)
	var fond := ColorRect.new()
	fond.color = Color(0, 0, 0, 0.7)
	fond.position = Vector2(-2, 24)
	fond.size = Vector2(l + 4, 13)
	n.add_child(fond)
	var barre := ColorRect.new()
	barre.color = Color("78c864") if u.heros else Color("e0483e")
	barre.position = Vector2(0, 26)
	barre.size = Vector2(l, 9)
	n.add_child(barre)
	var chiffres := Style.label("", 14, Style.CLAIR)
	chiffres.position.y = 36
	chiffres.size.x = l
	chiffres.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chiffres.add_theme_constant_override("outline_size", 5)
	chiffres.add_theme_color_override("font_outline_color", Color(Style.NUIT, 0.75))
	n.add_child(chiffres)
	return {"noeud": n, "nom": nom, "barre": barre, "chiffres": chiffres, "l": l}


func actualiser() -> void:
	for u in combat.unites:
		var p: Dictionary = _plaques[u]
		create_tween().tween_property(p.barre, "size:x", p.l * u.pv / u.pv_max, 0.2)
		var details: Array[String] = ["%d / %d" % [u.pv, u.pv_max]]
		if u.protege:
			details.append("Protégé")
		for e in u.etats:
			details.append(NOMS_ETATS[e])
		p.chiffres.text = "  ".join(details)
		p.nom.text = u.nom
		p.nom.add_theme_color_override("font_color", Style.OR if u == combat.actif else Style.CLAIR)
		p.noeud.visible = u.heros or u.vivant()
	for n in _frise.get_children():
		n.queue_free()
	var premier := true
	for u in combat.ordre(7):
		var l := Style.label(u.nom, 15)
		var s := Style.boite(Color(u.couleur.darkened(0.4), 0.92), Style.OR if premier else Color.TRANSPARENT, 6)
		s.content_margin_left = 12
		s.content_margin_right = 12
		l.add_theme_stylebox_override("normal", s)
		_frise.add_child(l)
		premier = false


func _process(_d: float) -> void:
	for u: Combattant in _plaques:
		var p: Dictionary = _plaques[u]
		var ecran: Vector2 = u.get_parent().get_global_transform() * Vector2(u.position.x, u.sommet().y)
		# Le nom d'un monstre qui fonce sur un héros cacherait celui du héros.
		p.noeud.modulate.a = 0.0 if not u.heros and u.position.distance_to(u.place) > 60 else 1.0
		p.noeud.position = Vector2(clampf(ecran.x - p.l / 2, 6, 1274 - p.l), maxf(ecran.y - 58, 54))
	_fleches.queue_redraw()


# ---------- Messages ----------

func annoncer(t: String, genre := "") -> void:
	_annonce.text = t
	_annonce.add_theme_color_override("font_color", COULEURS[genre])
	_annonce.modulate.a = 1
	var a := create_tween()
	a.tween_interval(0.9)
	a.tween_property(_annonce, "modulate:a", 0.0, 0.35)


## Un nombre ou un mot qui s'envole au-dessus d'un combattant.
func texte(u: Combattant, t: String, genre := "") -> void:
	var chiffre := t.is_valid_int()
	var l := Style.label(t, (40 if genre == "or" else 33) if chiffre else 25, COULEURS[genre], chiffre)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(Style.NUIT, 0.85))
	l.size.x = 260
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.pivot_offset = Vector2(130, 24)
	var p: Vector2 = u.get_parent().get_global_transform() * u.milieu()
	l.position = p + Vector2(-130 + randf_range(-26, 26), -70 if chiffre else -115)
	l.scale = Vector2.ONE * 1.5
	_racine.add_child(l)
	var a := create_tween()
	a.tween_property(l, "scale", Vector2.ONE, 0.13)
	a.tween_property(l, "position:y", l.position.y - 62, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	a.parallel().tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.4)
	a.tween_callback(l.queue_free)


func flash() -> void:
	_eclair.color.a = 0.32
	create_tween().tween_property(_eclair, "color:a", 0.0, 0.2)


# ---------- Choix d'une action ----------

func demander(u: Combattant) -> void:
	fermer_menu()
	if not combat.a_moi(u):
		_menu = Style.label("%s réfléchit…" % Reseau.nom_de(u.joueur), 24, Style.PALE)
		_menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_menu.offset_top = -80
		_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_racine.add_child(_menu)
		return
	var actions: Array = combat.actions(u)
	var colonnes := 5
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", Style.boite(Color(Style.NUIT, 0.9), Color(Style.OR, 0.45), 10))
	var v := VBoxContainer.new()
	f.add_child(v)
	var tete := HBoxContainer.new()
	v.add_child(tete)
	tete.add_child(Style.label(u.nom, 19, Style.OR))
	var points := Style.label("     %d points d'action     " % u.pa, 17)
	tete.add_child(points)
	var aide := Style.label("", 16, Style.PALE)
	aide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aide.clip_text = true
	tete.add_child(aide)
	var g := GridContainer.new()
	g.columns = colonnes
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 5)
	v.add_child(g)
	for s: Sort in actions + [null]:
		var b := Style.bouton(s.nom if s else "Finir le tour", s == null)
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(240, 36) if s else Vector2(170, 34)
		for e in ["normal", "hover", "pressed", "focus"]:
			var boite: StyleBoxFlat = b.get_theme_stylebox(e).duplicate()
			boite.set_content_margin_all(5)
			boite.content_margin_left = 12
			b.add_theme_stylebox_override(e, boite)
		if s:
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if s.objet:
				b.text = "%s x%d" % [s.nom, combat.stock(s)]
			b.disabled = not combat.utilisable(u, s)
			b.add_theme_stylebox_override("disabled", Style.boite(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.08), 5))
			b.get_theme_stylebox("disabled").content_margin_left = 12
			b.add_theme_color_override("font_disabled_color", Color(Style.PALE, 0.5))
			var cout := Style.label("%d PA" % s.pa, 15, Color(Style.OR, 0.4) if b.disabled else Style.OR)
			cout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			cout.offset_right = -10
			cout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			cout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.add_child(cout)
			b.mouse_entered.connect(func() -> void: aide.text = s.resume().replace("\n", " "))
		b.pressed.connect(_presser.bind(s, aide))
		(g if s else tete).add_child(b)
	_menu = f
	_racine.add_child(f)
	f.reset_size()
	f.position = Vector2(640 - f.size.x / 2, 708 - f.size.y)
	f.modulate.a = 0
	create_tween().tween_property(f, "modulate:a", 1.0, 0.12)


func fermer_menu() -> void:
	_vise = null
	_survol = null
	if _menu:
		_menu.queue_free()
		_menu = null


func _presser(s: Sort, aide: Label) -> void:
	Sons.jouer("clic")
	if s == null:
		combat.choisir(null)
		return
	var l := combat.cibles(s)
	if l.size() <= 1:
		combat.choisir(s, l[0] if l else null)
		return
	_vise = s
	aide.text = "%s : clique sur ta cible." % s.nom
	aide.add_theme_color_override("font_color", Style.OR)


func _input(e: InputEvent) -> void:
	if not _vise or e is not InputEventMouse:
		return
	_survol = null
	for u in combat.cibles(_vise):
		var p: Vector2 = u.get_parent().get_global_transform().affine_inverse() * (_racine.make_input_local(e) as InputEventMouse).position
		if absf(p.x - u.position.x) < u.hauteur * 0.45 and p.y < u.position.y + 12 and p.y > u.sommet().y - 40:
			if _survol == null or absf(p.x - u.position.x) < absf(p.x - _survol.position.x):
				_survol = u
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _survol:
		get_viewport().set_input_as_handled()
		combat.choisir(_vise, _survol)


## Une flèche au-dessus de chaque cible possible, et le cercle qui se referme avant un coup.
func _dessiner_fleches() -> void:
	if _vise:
		for u in combat.cibles(_vise):
			var p: Vector2 = u.get_parent().get_global_transform() * Vector2(u.position.x, u.sommet().y - 74)
			p.y = maxf(p.y, 40) + sin(Time.get_ticks_msec() * 0.007) * 6
			var t := 1.35 if u == _survol else 0.9
			_fleches.draw_colored_polygon([p + Vector2(-17, -14) * t, p + Vector2(17, -14) * t, p + Vector2(0, 14) * t], Style.OR if u == _survol else Style.CLAIR)
	var c := combat.coup
	if c and not c.fait:
		var reste: float = c.impact - combat.horloge
		for u: Combattant in c.cibles:
			if not combat.a_moi(u):
				continue
			var p: Vector2 = u.get_parent().get_global_transform() * u.milieu()
			var k := clampf(reste / maxf(c.impact - c.debut, 0.01), 0, 1)
			var pret := reste <= Combat.PARADE
			_fleches.draw_arc(p, 62, 0, TAU, 48, Color(1, 1, 1, 0.55), 4, true)
			_fleches.draw_arc(p, 62 + 130 * k, 0, TAU, 64, Color("fff2a0") if pret else (Color("a4f59a") if reste <= Combat.ESQUIVE else Color("ff7a6a")), 10 if pret else 6, true)


# ---------- Défense ----------

func montrer_defense(oui: bool) -> void:
	_defense.visible = oui


func expliquer_defense() -> void:
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", Style.boite(Color(Style.NUIT, 0.96), Style.OR, 28))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	f.add_child(v)
	v.add_child(Style.label("Un monstre attaque", 30, Style.OR, true))
	var t := Style.label("Un cercle se referme sur ton héros. Appuie au bon moment.\n\nParer (E) : quand le cercle devient doré. Aucun dégât, et 1 PA de plus au prochain tour.\nEsquiver (Espace) : dès que le cercle est vert. Plus facile, mais sans bonus.\n\nSi tu pares tous les coups d'une attaque, tu contre-attaques.", 20)
	v.add_child(t)
	var b := Style.bouton("Compris", true)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size.x = 160
	v.add_child(b)
	_racine.add_child(f)
	f.reset_size()
	f.position = Vector2(640, 340) - f.size / 2
	b.grab_focus()
	await b.pressed
	f.queue_free()


# ---------- Fin du combat ----------

func montrer_fin(gagne: bool) -> void:
	fermer_menu()
	montrer_defense(false)
	Sons.jouer("victoire" if gagne else "blesse")
	var fin := FinCombat.new()
	_racine.add_child(fin)
	fin.montrer(combat, gagne)
