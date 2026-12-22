extends Node
func _ready() -> void:
	_go.call_deferred()
func _go() -> void:
	var a := OS.get_cmdline_user_args()
	Partie.sauvegarde = "user://photo.json"
	Partie.recommencer()
	Partie.explications_vues = true
	if a.size() > 3:
		# Une partie avancée, avec des objets.
		seed(int(a[3]))
		Partie.etape_max = int(a[3])
		Partie.etape = Partie.etape_max
		for c in Partie.equipe:
			Partie.progres[c] = {"niveau": Partie.etape, "xp": 30}
		for k in 8:
			var r := Partie.ajouter_rune(Partie.RUNES.keys()[k % 6], 1 + k % 7)
			if k < 4:
				Partie.equiper(r, Partie.equipe[0])
		for i in 40:
			var o := Partie.tirer_objet(maxi(1, Partie.etape - i * 2), i % 3 == 0)
			if i < 24:
				Partie.equiper(o, Partie.equipe[i % 3])
	if a[0] == "combat" and a.size() <= 3:
		Partie.equipe.assign(["roi_des_cartes", "mage", "guerrier"])
		Reseau.preparer_entrainement()
	if a.size() > 4 and int(a[4]) >= 0:
		get_tree().create_timer(0.2).timeout.connect(func() -> void: 
			if a[0] == "accueil":
				get_tree().current_scene._survoler(int(a[4]))
			else:
				get_tree().current_scene._ouvrir(int(a[4])))
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
	await get_tree().create_timer(float(a[2]) if a.size() > 2 else 0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
