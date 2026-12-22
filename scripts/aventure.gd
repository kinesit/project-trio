extends Node2D
## Entre deux combats : choisir une étape, équiper ses héros, lire leurs sorts.

const PLACES: Array[Vector2] = [Vector2(620, 590), Vector2(385, 640), Vector2(165, 585)]
const VILLAGE := preload("res://images/fonds/village.webp")
const PANNEAU := Rect2(806, 84, 450, 612)
const ONGLETS: Array[String] = ["Étapes", "Inventaire", "Sorts"]

var _onglet := 0
## Numéro du héros choisi dans l'équipe.
var _choisi := 0
var _zone: Zone
var _piece := "arme"
var _heros: Array[Heros2D] = []
var _etiquettes: Array[Label] = []
var _fond := Sprite2D.new()
var _voile := ColorRect.new()
var _titre: Label
var _contenu := VBoxContainer.new()
var _boutons_onglets: Array[Button] = []


func _ready() -> void:
	Partie.etape = clampi(Partie.etape, 1, Partie.etape_max)
	_zone = Partie.zone_de(Partie.etape)
	_fond.centered = false
	add_child(_fond)
	_voile.color = Color(Style.NUIT, 0.32)
	_voile.size = Vector2(1280, 720)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_voile)
	_titre = Style.label("", 36, Style.OR, true)
	_titre.position = Vector2(36, 18)
	add_child(_titre)
	for i in [2, 0, 1]:
		if i < Partie.equipe.size():
			_placer_heros(i)
	var retour := Style.bouton("Retour au village")
	retour.add_theme_stylebox_override("normal", Style.boite(Color(Style.NUIT, 0.75), Color(Style.OR, 0.5), 12))
	retour.position = Vector2(1086, 22)
	retour.pressed.connect(func() -> void:
		Partie.sauver()
		Partie.aller("accueil"))
	add_child(retour)
	var cadre := Panel.new()
	cadre.position = PANNEAU.position
	cadre.size = PANNEAU.size
	cadre.add_theme_stylebox_override("panel", Style.boite(Color(Style.NUIT, 0.9), Color(Style.OR, 0.4)))
	add_child(cadre)
	var haut := HBoxContainer.new()
	haut.position = Vector2(14, 14)
	haut.add_theme_constant_override("separation", 6)
	cadre.add_child(haut)
	for i in ONGLETS.size():
		var b := Style.bouton(ONGLETS[i])
		b.custom_minimum_size = Vector2(136, 44)
		b.pressed.connect(_ouvrir.bind(i))
		haut.add_child(b)
		_boutons_onglets.append(b)
	_contenu.position = Vector2(18, 74)
	_contenu.size = Vector2(PANNEAU.size.x - 36, PANNEAU.size.y - 92)
	_contenu.add_theme_constant_override("separation", 10)
	cadre.add_child(_contenu)
	_choisi = Partie.heros_choisi
	_ouvrir(Partie.onglet)


func _placer_heros(i: int) -> void:
	var id := Partie.equipe[i]
	var h := Heros2D.creer(id, Combat.HAUTEURS.get(id, 330.0) * 1.22)
	h.position = PLACES[i]
	add_child(h)
	while _heros.size() < Partie.equipe.size():
		_heros.append(null)
		_etiquettes.append(null)
	_heros[i] = h
	var l := Style.label("", 20)
	l.size.x = 240
	l.position = PLACES[i] + Vector2(-120, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(Style.NUIT, 0.8))
	add_child(l)
	_etiquettes[i] = l
	var clic := Button.new()
	clic.flat = true
	clic.focus_mode = Control.FOCUS_NONE
	clic.position = PLACES[i] + Vector2(-95, -400)
	clic.size = Vector2(190, 440)
	clic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clic.pressed.connect(func() -> void:
		_choisi = i
		Sons.jouer("clic")
		_ouvrir(maxi(_onglet, 1)))
	add_child(clic)


func _actualiser_heros() -> void:
	for i in _heros.size():
		var id := Partie.equipe[i]
		_heros[i].habiller(Partie.fiche(id).objets)
		_heros[i].modulate = Color.WHITE if _onglet == 0 or i == _choisi else Color(0.5, 0.48, 0.58)
		_etiquettes[i].text = "%s, niveau %d" % [Partie.classe(id).nom, Partie.niveau_de(id)]
		_etiquettes[i].add_theme_color_override("font_color", Style.OR if _onglet > 0 and i == _choisi else Style.CLAIR)


func _ouvrir(onglet: int) -> void:
	_onglet = onglet
	_choisi = clampi(_choisi, 0, Partie.equipe.size() - 1)
	for i in _boutons_onglets.size():
		_boutons_onglets[i].add_theme_color_override("font_color", Style.OR if i == onglet else Style.CLAIR)
		_boutons_onglets[i].add_theme_stylebox_override("normal", Style.boite(Color(Style.OR, 0.16) if i == onglet else Color(1, 1, 1, 0.05), Style.OR if i == onglet else Color(Style.OR, 0.25), 8))
	for n in _contenu.get_children():
		n.queue_free()
	Partie.onglet = onglet
	Partie.heros_choisi = _choisi
	_fond.texture = _zone.fond if onglet == 0 else VILLAGE
	_fond.scale = Vector2.ONE * 1280.0 / _fond.texture.get_width()
	_voile.color.a = 0.32 if onglet == 0 else 0.55
	_titre.text = [_zone.nom, "Armurerie", "Sorts"][onglet]
	_actualiser_heros()
	match onglet:
		0:
			_etapes()
		1:
			_equipement()
		2:
			_sorts()


func _texte(t: String, taille := 17, couleur := Style.PALE) -> Label:
	var l := Style.label(t, taille, couleur)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = _contenu.size.x
	return l


# ---------- Étapes ----------

func _etapes() -> void:
	var zones := Partie.zones()
	var i := zones.find(_zone)
	var ligne := HBoxContainer.new()
	_contenu.add_child(ligne)
	for d in [-1, 0, 1]:
		if d == 0:
			var n := Style.label("Zone %d sur %d" % [i + 1, zones.size()], 19)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ligne.add_child(n)
			continue
		var b := Style.bouton("Avant" if d < 0 else "Après")
		b.custom_minimum_size.x = 92
		b.add_theme_font_size_override("font_size", 17)
		b.disabled = i + d < 0 or i + d >= zones.size()
		b.pressed.connect(func() -> void:
			_zone = zones[i + d]
			_ouvrir(0))
		ligne.add_child(b)
	_contenu.add_child(_texte(_zone.description, 18))
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	_contenu.add_child(g)
	for n in range(_zone.debut, _zone.fin + 1):
		var b := Style.bouton(str(n) if n < _zone.fin else "Boss", n == Partie.etape)
		b.custom_minimum_size = Vector2(78, 46)
		b.disabled = n > Partie.etape_max
		b.add_theme_stylebox_override("disabled", Style.boite(Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.08), 8))
		b.add_theme_color_override("font_disabled_color", Color(Style.PALE, 0.4))
		b.pressed.connect(func() -> void:
			Partie.etape = n
			Sons.jouer("clic")
			_ouvrir(0))
		g.add_child(b)
	if Partie.etape < _zone.debut or Partie.etape > _zone.fin:
		if _zone.debut > Partie.etape_max:
			_contenu.add_child(_texte("Bats le boss de la zone précédente pour entrer ici.", 18, Style.CLAIR))
		return
	var monstres := HBoxContainer.new()
	monstres.alignment = BoxContainer.ALIGNMENT_CENTER
	_contenu.add_child(monstres)
	var noms := []
	for m in Partie.monstres_de(Partie.etape):
		var t := TextureRect.new()
		t.texture = m.image
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.custom_minimum_size = Vector2(118, 92)
		monstres.add_child(t)
		if m.nom not in noms:
			noms.append(m.nom)
	var faible := Partie.equipe.any(func(c: String) -> bool: return Partie.niveau_de(c) < Partie.etape - 2)
	var info := _texte("%s. Niveau conseillé : %d" % [" et ".join(noms), Partie.etape], 17, Color("ff9a7a") if faible else Style.CLAIR)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_contenu.add_child(info)
	var go := Style.bouton("Combattre", true)
	go.custom_minimum_size.y = 56
	go.add_theme_font_size_override("font_size", 24)
	go.pressed.connect(func() -> void:
		Partie.sauver()
		Reseau.preparer_solo(Partie.etape)
		Partie.aller("combat"))
	_contenu.add_child(go)


# ---------- Équipement ----------

func _equipement() -> void:
	var id := Partie.equipe[_choisi]
	var niveau := Partie.niveau_de(id)
	var porte := Partie.porte(id)
	for p in Partie.PIECES:
		var o = porte.get(p)
		var b := Style.bouton("")
		b.custom_minimum_size.y = 54
		b.add_theme_stylebox_override("normal", Style.boite(Color(Style.OR, 0.14) if p == _piece else Color(1, 1, 1, 0.05), Style.OR if p == _piece else Color(1, 1, 1, 0.12), 8))
		var vide: String = {"arme": "Arme", "cape": "Écharpe", "tenue": "Tenue"}[p] + " : aucune"
		_deux_lignes(b, Partie.nom_objet(o) if o else vide, Partie.texte_bonus(o, niveau) if o else "", Partie.COULEURS_RARETE[o.rarete] if o else Style.PALE)
		b.pressed.connect(func() -> void:
			_piece = p
			Sons.jouer("clic")
			_ouvrir(1))
		_contenu.add_child(b)
	var liste := Partie.sac.filter(func(o: Dictionary) -> bool: return o.piece == _piece)
	liste.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Partie.bonus(a, 100) > Partie.bonus(b, 100))
	_contenu.add_child(_texte("Dans le sac" if liste else "Rien dans le sac pour l'instant. Les monstres laissent tomber un objet à chaque victoire.", 18, Style.CLAIR))
	var v := _defilant(296)
	for o in liste:
		var b := Style.bouton("")
		b.custom_minimum_size = Vector2(396, 52)
		var note := Partie.texte_bonus(o, niveau) + ", " + Partie.RARETES[o.rarete]
		if o.porteur == id:
			note += ". Clique pour l'enlever"
		elif o.porteur:
			note += ". Porté par : %s" % Partie.classe(o.porteur).nom
		_deux_lignes(b, Partie.nom_objet(o, id), note, Partie.COULEURS_RARETE[o.rarete])
		b.pressed.connect(func() -> void:
			Partie.equiper(o, id)
			Sons.jouer("parade")
			_heros[_choisi].eclair()
			_ouvrir(1))
		v.add_child(b)


func _deux_lignes(b: Button, haut: String, bas: String, couleur: Color) -> void:
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", -3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(Style.label(haut, 18, couleur))
	if bas:
		v.add_child(Style.label(bas, 15, Style.PALE))
	b.add_child(v)


func _defilant(hauteur: float) -> VBoxContainer:
	var d := ScrollContainer.new()
	d.custom_minimum_size = Vector2(_contenu.size.x, hauteur)
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_contenu.add_child(d)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	d.add_child(v)
	return v


# ---------- Sorts ----------

func _sorts() -> void:
	var id := Partie.equipe[_choisi]
	var c := Partie.classe(id)
	var niveau := Partie.niveau_de(id)
	_contenu.add_child(_texte("%s, niveau %d" % [c.nom, niveau] + ("" if niveau >= Partie.NIVEAU_MAX else ". Encore %d XP avant le prochain." % (Partie.xp_requise(niveau) - Partie.xp_de(id))), 18, Style.OR))
	var v := _defilant(470)
	for i in c.sorts.size():
		var s := c.sorts[i]
		var requis := Classe.niveau_du_sort(i)
		var f := PanelContainer.new()
		var appris := niveau >= requis
		f.add_theme_stylebox_override("panel", Style.boite(Color(s.couleur.darkened(0.65), 0.6) if appris else Color(1, 1, 1, 0.03), Color(s.couleur, 0.6 if appris else 0.12), 9))
		var w := VBoxContainer.new()
		w.add_theme_constant_override("separation", 0)
		f.add_child(w)
		w.add_child(Style.label("%s   %d PA" % [s.nom, s.pa] if appris else "%s   au niveau %d" % [s.nom, requis], 18, Style.CLAIR if appris else Style.PALE))
		var d := _texte(s.resume(), 15, Style.PALE if appris else Color(Style.PALE, 0.6))
		d.custom_minimum_size.x = 376
		w.add_child(d)
		v.add_child(f)
