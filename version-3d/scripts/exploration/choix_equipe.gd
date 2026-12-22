class_name ChoixEquipe
extends CanvasLayer
## L'écran où l'on choisit les trois classes de l'équipe, ouvert depuis l'estrade de la taverne.

const OR := Color("ffd35c")
const PALE := Color("b9a6c4")

## Fichier de la classe affichée.
var _vue := ""
var _perso: Personnage


func _ready() -> void:
	Zone.actuelle.equipe.bloque = true
	Zone.actuelle.interface.hide()
	%Fermer.pressed.connect(fermer)
	%Essai.set_pressed_no_signal(Partie.essai)
	%Essai.toggled.connect(_essayer)
	for i in 3:
		%Places.get_child(i).pressed.connect(_placer.bind(i))
	for c in Partie.CLASSES:
		var b := Button.new()
		b.custom_minimum_size = Vector2(230, 74)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.pressed.connect(voir.bind(c))
		%Classes.add_child(b)
	var absente: Array = Partie.CLASSES.filter(func(c: String) -> bool: return c not in Partie.equipe)
	voir(absente[0] if absente else Partie.equipe[0])
	%Fermer.grab_focus()


## Affiche une classe : son personnage, ses chiffres et tous ses sorts.
func voir(chemin: String) -> void:
	_vue = chemin
	var c: Classe = load(chemin)
	var niveau := Partie.niveau_de(chemin)
	if _perso:
		_perso.queue_free()
	_perso = c.modele.instantiate()
	%Socle.add_child(_perso)
	if niveau == Partie.NIVEAU_MAX:
		_perso.montrer_aura(c.couleur)
	%Nom.text = c.nom
	%Description.text = c.description
	%Chiffres.text = "Niveau %d sur %d     %d PV     Vitesse %d" % [niveau, Partie.NIVEAU_MAX, roundi(c.pv * Partie.vigueur(niveau)), roundi(c.vitesse)]
	%Progres.max_value = Partie.xp_requise(niveau)
	%Progres.value = Partie.xp_requise(niveau) if niveau == Partie.NIVEAU_MAX else Partie.xp_de(chemin)
	for e in %Sorts.get_children():
		%Sorts.remove_child(e)
		e.queue_free()
	for i in c.sorts.size():
		_ligne(c.sorts[i], Classe.niveau_du_sort(i), niveau)
	%Defile.scroll_vertical = 0
	_actualiser()


func _ligne(s: Sort, requis: int, niveau: int) -> void:
	var appris := niveau >= requis
	var haut := HBoxContainer.new()
	var nom := Label.new()
	nom.text = s.nom
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nom.add_theme_color_override("font_color", s.couleur.lightened(0.35) if appris else PALE)
	var droite := Label.new()
	droite.text = "%d PA" % s.pa if appris else "niveau %d" % requis
	droite.add_theme_color_override("font_color", OR if appris else PALE)
	haut.add_child(nom)
	haut.add_child(droite)
	var bas := Label.new()
	bas.text = s.resume()
	bas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bas.add_theme_font_size_override("font_size", 15)
	bas.add_theme_color_override("font_color", Color("e6d8ea") if appris else PALE)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.add_child(haut)
	v.add_child(bas)
	%Sorts.add_child(v)


func _actualiser() -> void:
	for i in Partie.CLASSES.size():
		var chemin := Partie.CLASSES[i]
		var place := Partie.equipe.find(chemin)
		var b: Button = %Classes.get_child(i)
		b.text = "%s\nNiveau %d%s" % [load(chemin).nom, Partie.niveau_de(chemin), ", place %d" % (place + 1) if place >= 0 else ", en attente"]
		b.set_pressed_no_signal(chemin == _vue)
	for i in 3:
		var b: Button = %Places.get_child(i)
		var ici := Partie.equipe[i] == _vue
		b.text = "Place %d\n%s" % [i + 1, "déjà ici" if ici else load(Partie.equipe[i]).nom]
		b.disabled = ici


func _placer(i: int) -> void:
	Sons.jouer("clic")
	Partie.placer_classe(_vue, i)
	_actualiser()


func _essayer(oui: bool) -> void:
	Partie.essai = oui
	Partie.equipe_changee.emit()
	voir(_vue)


func fermer() -> void:
	Zone.actuelle.equipe.bloque = false
	Zone.actuelle.interface.show()
	Zone.actuelle.interface.actualiser()
	queue_free()


func _process(delta: float) -> void:
	%Socle.rotation.y += delta * 0.5


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fermer()
