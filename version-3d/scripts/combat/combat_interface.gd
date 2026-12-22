class_name CombatInterface
extends CanvasLayer
## Tout ce qui s'affiche par-dessus le combat : ordre des tours, cartes, menu, cercles de parade.

const NOMS_ETATS := {Sort.Etat.BRISE: "Brisé", Sort.Etat.EN_FEU: "En feu", Sort.Etat.RALENTI: "Ralenti", Sort.Etat.MARQUE: "Marqué", Sort.Etat.ENSABLE: "Ensablé"}
const COULEURS := {"": Color("fff4df"), "or": Color("ffd35c"), "rouge": Color("ffa08c"), "vert": Color("9dff9a")}
const FOND := Color("2c1838")

var combat: Combat
var _heros: Combattant
var _sort: Sort
var _cibles: Array[Combattant] = []
var _vise := 0
var _plaques := {}
var _cartes := {}
var _anim_annonce: Tween

@onready var _ordre: HBoxContainer = %Ordre
@onready var _annonce: Label = %Annonce
@onready var _equipe: HBoxContainer = %Equipe
@onready var _menu: PanelContainer = %Menu
@onready var _nom: Label = %Nom
@onready var _pa: Label = %PA
@onready var _liste: GridContainer = %Liste
@onready var _aide: Label = %Aide
@onready var _fin: Button = %FinDuTour
@onready var _defense: HBoxContainer = %Defense
@onready var _flash: ColorRect = %Flash
@onready var _panneau: PanelContainer = %Panneau
@onready var _monde: Control = %Monde


func preparer(c: Combat) -> void:
	combat = c
	_menu.hide()
	_defense.hide()
	_panneau.hide()
	_flash.color.a = 0.0
	_annonce.modulate.a = 0.0
	_fin.pressed.connect(_finir)
	%Parade.button_down.connect(func() -> void: combat.defendre("parade"))
	%Esquive.button_down.connect(func() -> void: combat.defendre("esquive"))
	_monde.draw.connect(_dessiner_cercles)
	for u: Combattant in combat.unites:
		if u.heros:
			_creer_carte(u)
		else:
			_creer_plaque(u)
	actualiser()


func _boite(couleur: Color, marge := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = couleur
	s.set_corner_radius_all(12)
	s.content_margin_left = marge
	s.content_margin_right = marge
	s.content_margin_top = marge * 0.5
	s.content_margin_bottom = marge * 0.6
	return s


func _barre(couleur: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, 10)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := _boite(couleur)
	s.set_corner_radius_all(5)
	b.add_theme_stylebox_override("fill", s)
	return b


func _creer_carte(u: Combattant) -> void:
	var c := PanelContainer.new()
	c.custom_minimum_size = Vector2(158, 0)
	var s := _boite(Color(FOND, 0.92), 13)
	s.border_width_bottom = 5
	s.border_color = u.couleur
	c.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	var nom := Label.new()
	nom.theme_type_variation = "Titre"
	nom.add_theme_font_size_override("font_size", 21)
	nom.text = u.nom
	nom.clip_text = true
	var barre := _barre(Color("6fdc7a"))
	var pv := Label.new()
	pv.add_theme_font_size_override("font_size", 16)
	for e in [nom, barre, pv]:
		v.add_child(e)
	c.add_child(v)
	_equipe.add_child(c)
	_cartes[u] = {"carte": c, "boite": s, "barre": barre, "pv": pv}


func _creer_plaque(u: Combattant) -> void:
	var b := PanelContainer.new()
	b.custom_minimum_size = Vector2(136, 0)
	var s := _boite(Color(FOND, 0.8))
	b.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	var nom := Label.new()
	nom.text = u.nom
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.add_theme_font_size_override("font_size", 16)
	var barre := _barre(Color("ff6b52"))
	var etat := Label.new()
	etat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etat.add_theme_font_size_override("font_size", 14)
	etat.add_theme_color_override("font_color", COULEURS.or)
	for e in [nom, barre, etat]:
		v.add_child(e)
	b.add_child(v)
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_cliquer(u))
	b.mouse_entered.connect(func() -> void: _viser(_cibles.find(u)))
	_monde.add_child(b)
	_plaques[u] = {"boite": b, "style": s, "barre": barre, "etat": etat}


func actualiser() -> void:
	for u: Combattant in _cartes:
		var c: Dictionary = _cartes[u]
		c.barre.value = 100.0 * u.pv / u.pv_max
		var infos: Array[String] = ["%d / %d PV" % [u.pv, u.pv_max] if u.vivant() else "À terre"]
		if u.protege:
			infos.append("protégé")
		if u.pa_bonus:
			infos.append("+%d PA" % u.pa_bonus)
		c.pv.text = ", ".join(infos)
		c.boite.bg_color = Color("5d3a70") if combat.actif == u else Color(FOND, 0.92)
		c.carte.modulate.a = 1.0 if u.vivant() else 0.55
	for u: Combattant in _plaques:
		var p: Dictionary = _plaques[u]
		p.boite.visible = u.vivant()
		p.barre.value = 100.0 * u.pv / u.pv_max
		p.etat.text = ", ".join(u.etats.keys().map(func(e: int) -> String: return NOMS_ETATS[e]))
		p.etat.visible = not u.etats.is_empty()
	for e in _ordre.get_children():
		_ordre.remove_child(e)
		e.queue_free()
	for u: Combattant in combat.ordre():
		var l := Label.new()
		l.text = u.nom
		l.add_theme_font_size_override("font_size", 16)
		var s := _boite(u.couleur.darkened(0.15), 12)
		if u == combat.actif and _ordre.get_child_count() == 0:
			s.set_border_width_all(3)
			s.border_color = Color.WHITE
		l.add_theme_stylebox_override("normal", s)
		_ordre.add_child(l)


# ---------- Messages ----------

func annoncer(texte: String, couleur := "") -> void:
	_annonce.text = texte
	_annonce.add_theme_color_override("font_color", COULEURS[couleur])
	if _anim_annonce:
		_anim_annonce.kill()
	_anim_annonce = create_tween()
	_annonce.modulate.a = 1.0
	_anim_annonce.tween_interval(1.0)
	_anim_annonce.tween_property(_annonce, "modulate:a", 0.0, 0.4)


## Petit texte qui s'envole au-dessus d'un combattant.
func texte(u: Combattant, t: String, couleur := "") -> void:
	var l := Label.new()
	l.text = t
	l.theme_type_variation = "Titre"
	l.add_theme_font_size_override("font_size", 32)
	l.add_theme_color_override("font_color", COULEURS[couleur])
	l.add_theme_color_override("font_outline_color", FOND)
	l.add_theme_constant_override("outline_size", 9)
	_monde.add_child(l)
	l.position = _ecran(u, u.perso.hauteur * 0.85) + Vector2(randf_range(-20, 20) - l.get_minimum_size().x / 2, 0)
	var a := create_tween().set_parallel()
	a.tween_property(l, "position:y", l.position.y - 60, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	a.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.6)
	a.chain().tween_callback(l.queue_free)


func flash() -> void:
	_flash.color.a = 0.35
	create_tween().tween_property(_flash, "color:a", 0.0, 0.25)


## Fenêtre au centre. Met le jeu en pause jusqu'au clic.
func panneau(titre: String, corps: String, bouton: String) -> void:
	%PanneauTitre.text = titre
	%PanneauTexte.text = corps
	%PanneauBouton.text = bouton
	_panneau.show()
	%PanneauBouton.grab_focus()
	get_tree().paused = true
	await %PanneauBouton.pressed
	get_tree().paused = false
	_panneau.hide()
	Sons.jouer("clic")


func expliquer_defense() -> void:
	await panneau("Défends-toi au bon moment", "Quand un monstre frappe, un cercle se referme sur ton héros. Appuie quand il touche le héros.\n\nE : parade. Difficile, mais donne 1 PA au prochain tour. Si tu pares tous les coups, ton héros contre-attaque.\n\nEspace : esquive. Plus facile, mais ne rapporte rien.", "J'ai compris")


func montrer_defense(oui: bool) -> void:
	_defense.visible = oui


# ---------- Menu du héros ----------

func demander(u: Combattant) -> void:
	_heros = u
	_sort = null
	_cibles = []
	_menu.show()
	_remplir()


func _remplir() -> void:
	for e in _liste.get_children():
		_liste.remove_child(e)
		e.queue_free()
	_nom.text = _heros.nom
	_pa.text = "%d PA" % _heros.pa
	if _sort:
		_aide.text = "%s : choisis la cible. Échap pour revenir." % _sort.nom
		_fin.text = "Retour"
		for i in _cibles.size():
			var t := _cibles[i]
			var b := _bouton("%d. %s" % [i + 1, t.nom], "%d PV" % t.pv)
			b.pressed.connect(_cliquer.bind(t))
			b.mouse_entered.connect(_viser.bind(i))
			b.focus_entered.connect(_viser.bind(i))
	else:
		_aide.text = "Choisis une action. Tu peux en faire plusieurs tant qu'il te reste des PA."
		_fin.text = "Finir le tour (F)"
		var l: Array[Sort] = combat.actions(_heros)
		for i in l.size():
			var s := l[i]
			# Les touches 1 à 9, puis 0, choisissent les dix premières actions.
			var nom := ("%d. " % ((i + 1) % 10) if i < 10 else "") + s.nom + (" ×%d" % combat.stock(s) if s.objet else "")
			var b := _bouton(nom, "%d PA" % s.pa, l.size() > 9)
			b.disabled = not combat.utilisable(_heros, s)
			b.pressed.connect(_prendre.bind(s))
			b.mouse_entered.connect(func() -> void: _aide.text = s.resume())
			b.focus_entered.connect(func() -> void: _aide.text = s.resume())


## « petit » : pour faire tenir tous les sorts d'un héros de haut niveau.
func _bouton(gauche: String, droite: String, petit := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(214 if petit else 196, 32 if petit else 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text = gauche
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 15 if petit else 18)
	if petit:
		for etat in ["normal", "hover", "pressed", "disabled"]:
			var s: StyleBox = b.get_theme_stylebox(etat).duplicate()
			s.content_margin_left = 9
			s.content_margin_top = 3
			s.content_margin_bottom = 3
			b.add_theme_stylebox_override(etat, s)
	var l := Label.new()
	l.text = droite
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_right = -12
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 14 if petit else 16)
	l.add_theme_color_override("font_color", COULEURS.or)
	b.add_child(l)
	_liste.add_child(b)
	return b


func _prendre(s: Sort) -> void:
	if not combat.attend_choix or _sort or not combat.utilisable(_heros, s):
		return
	Sons.jouer("clic")
	var l: Array[Combattant] = combat.cibles(s)
	if l.size() <= 1:
		_valider(s, l[0] if l else null)
		return
	_sort = s
	_cibles = l
	_remplir()
	_viser(0)


func _cliquer(u: Combattant) -> void:
	if _sort and u in _cibles:
		_valider(_sort, u)


func _valider(s: Sort, t: Combattant) -> void:
	_menu.hide()
	_viser(-1)
	_sort = null
	_cibles = []
	combat.choisir(s, t)


func _finir() -> void:
	if _sort:
		_viser(-1)
		_sort = null
		_cibles = []
		_remplir()
	else:
		_valider(null, null)


func _viser(i: int) -> void:
	if _sort and i >= 0:
		_vise = i
	for u: Combattant in _plaques:
		var oui := _sort != null and i >= 0 and _cibles[i] == u
		_plaques[u].style.set_border_width_all(3 if oui else 0)
		_plaques[u].style.border_color = COULEURS.or


func _unhandled_input(e: InputEvent) -> void:
	if not combat.attend_choix:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _sort:
		# Clic directement sur un personnage.
		for t in _cibles:
			if _ecran(t, t.perso.hauteur * 0.5).distance_to(e.position) < 80:
				_cliquer(t)
				return
	if e is not InputEventKey or not e.pressed or e.echo:
		return
	var n: int = e.physical_keycode - KEY_1
	if e.physical_keycode >= KEY_KP_1 and e.physical_keycode <= KEY_KP_9:
		n = e.physical_keycode - KEY_KP_1
	if e.physical_keycode in [KEY_0, KEY_KP_0]:
		n = 9
	if n >= 0 and n < 10:
		if _sort and n < _cibles.size():
			_cliquer(_cibles[n])
		elif not _sort and n < combat.actions(_heros).size():
			_prendre(combat.actions(_heros)[n])
	elif e.keycode == KEY_ESCAPE and _sort:
		_finir()
	elif e.physical_keycode == KEY_F and not _sort:
		_finir()


# ---------- Éléments accrochés aux personnages ----------

func _ecran(u: Combattant, hauteur: float) -> Vector2:
	return combat.camera.unproject_position(u.perso.global_position + Vector3.UP * hauteur)


func _process(_delta: float) -> void:
	if not combat:
		return
	var ecran := _monde.size
	for u: Combattant in _plaques:
		var b: Control = _plaques[u].boite
		var p := _ecran(u, u.perso.hauteur + 0.35) - Vector2(b.size.x / 2, b.size.y)
		b.position = p.clamp(Vector2(4, 70), ecran - b.size)
	_monde.queue_redraw()


## Le cercle se referme sur le héros visé ; il devient vert quand la parade est possible.
func _dessiner_cercles() -> void:
	if not combat or combat.coup.is_empty() or combat.coup.fait:
		return
	var reste: float = combat.coup.impact - combat.horloge
	if reste > 0.7:
		return
	for t: Combattant in combat.coup.cibles:
		var p := _ecran(t, t.perso.hauteur * 0.5)
		var vert: bool = reste < combat.PARADE
		_monde.draw_arc(p, 46, 0, TAU, 48, Color(1, 1, 1, 0.55), 3, true)
		_monde.draw_arc(p, 46 * (1.0 + 2.2 * clampf(reste / 0.7, 0.0, 1.0)), 0, TAU, 64, Color("6fff8a") if vert else COULEURS.or, 9 if vert else 6, true)
