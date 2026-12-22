extends "res://tests/robot.gd"
## Montre la seconde forme d'un monstre, en images : -- <étape> <dossier> <secondes entre deux images> <nombre>

func _jouer() -> void:
	var a := OS.get_cmdline_user_args()
	Partie.sauvegarde = "user://renaissance.json"
	Partie.recommencer()
	Partie.explications_vues = true
	Partie.equipe.assign(["guerrier", "mage", "roi_des_cartes"])
	_equiper_pour(100)
	Combat.vitesse_jeu = 1.0
	adresse = 1.0
	_photos(a[1], float(a[2]), int(a[3]))
	await _combattre(int(a[0]))


func _photos(dossier: String, pas: float, nombre: int) -> void:
	await get_tree().create_timer(0.5).timeout
	for i in nombre:
		if i == 3:
			for u in combat.vivants(false):
				u.pv = 1
		await get_tree().create_timer(pas, true, false, true).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%03d.jpg" % [dossier, i], 0.92)
	get_tree().quit()
