extends "res://tests/robot.gd"
## Joue un combat à vitesse normale et enregistre des images : -- <étape> <dossier> <secondes entre deux images> <nombre> [classe,classe,classe]

func _jouer() -> void:
	var a := OS.get_cmdline_user_args()
	Partie.sauvegarde = "user://film.json"
	Partie.recommencer()
	Partie.explications_vues = true
	if a.size() > 4:
		Partie.equipe.assign(a[4].split(","))
	seed(5)
	_de.seed = 5
	var n := int(a[0])
	_equiper_pour(Partie.niveau_etape(n))
	Partie.sac.clear()
	Partie.etape_max = mini(n, Partie.DERNIERE_ETAPE)
	for i in 9:
		Partie.equiper(Partie.tirer_objet(maxi(1, Partie.niveau_etape(n) - i), i < 5), Partie.equipe[i % 3])
	adresse = 0.7
	_photos(a[1], float(a[2]), int(a[3]))
	Combat.vitesse_jeu = 1.0
	await _combattre(n)


func _photos(dossier: String, pas: float, nombre: int) -> void:
	for i in nombre:
		await get_tree().create_timer(pas, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [dossier, i], 0.92)
	get_tree().quit()
