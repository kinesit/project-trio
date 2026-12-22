class_name Icone
extends TextureRect
## L'icône d'un objet, prise dans les dessins de Yacine. Ses tissus rouges prennent la couleur de l'objet.

const TEINTE := preload("res://materiaux/icone.gdshader")


## « pour » : la classe qui porterait l'objet, pour montrer la bonne arme et la bonne tenue.
static func creer(o: Dictionary, pour: String, taille: float) -> Icone:
	var i := piece(o.piece, pour, taille, int(o.rarete))
	if o.piece == "rune":
		i.texture = load("res://images/runes/%s.png" % o.modele)
		return i
	var m := ShaderMaterial.new()
	m.shader = TEINTE
	m.set_shader_parameter("couleur", Partie.modele_objet(o).get(o.piece if o.piece in Partie.VISIBLES else "arme"))
	# Une arme ou une tenue change un peu tout entière, comme sur le héros.
	m.set_shader_parameter("partout", 0.35 if o.piece in ["arme", "tenue"] else 0.0)
	i.material = m
	return i


## L'icône d'une sorte d'objet, sans couleur particulière.
static func piece(p: String, pour: String, taille: float, rarete := 0) -> Icone:
	var i := Icone.new()
	var nom := p
	if p in ["arme", "tenue"]:
		nom += "_" + (pour if pour else Partie.equipe[0])
		if not ResourceLoader.exists("res://images/objets/%s.png" % nom):
			nom = p + "_guerrier"
	elif p == "anneau" and rarete >= 2:
		nom = "anneau_rare"
	elif p == "rune":
		nom = "../runes/force"
	i.texture = load(("res://images/objets/%s.png" % nom).simplify_path())
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	i.custom_minimum_size = Vector2.ONE * taille
	i.size = i.custom_minimum_size
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i
