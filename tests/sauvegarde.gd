extends Node
## Vérifie que les anciennes parties s'ouvrent encore, et que l'inventaire se retrouve à l'identique.
## godot --headless res://tests/sauvegarde.tscn

func _ready() -> void:
	Partie.sauvegarde = "user://test_sauvegarde.json"
	var f := FileAccess.open(Partie.sauvegarde, FileAccess.WRITE)
	f.store_string('{"version":1,"equipe":["mage","guerrier","chevalier_mage"],"progres":{"mage":{"niveau":12,"xp":5}},"sac":[{"id":1,"modele":"de_givre","piece":"arme","rarete":2,"niveau":10,"porteur":"mage"},{"id":2,"modele":"de_miel","piece":"cape","rarete":0,"niveau":3,"porteur":""}],"etape_max":15,"etape":15,"prochain_id":3,"explications":true}')
	f.close()
	Partie.charger()
	_verifier("ancienne partie", Partie.porte("mage").has("arme") and Partie.sac.size() == 2 and Partie.niveau_de("mage") == 12)
	_verifier("dragon 1 ouvert, dragon 2 fermé", Partie.ouverte(101) and not Partie.ouverte(102))
	var gagnee := Partie.tirer_rune(101)
	_verifier("première victoire : une rune", gagnee.piece == "rune" and 101 in Partie.dragons_battus)
	for k: String in Partie.RUNES:
		Partie.ajouter_rune(k, 1)
		Partie.ajouter_rune(k, 4)
	for i in 30:
		Partie.tirer_objet(15, i % 2 == 0)
	Partie.equiper_au_mieux("mage")
	var p := Partie.porte("mage")
	var sortes := {}
	for c in Partie.CASES_RUNES:
		sortes[p[c].modele] = p[c].niveau
	_verifier("six runes différentes, les plus fortes", sortes.size() == 6 and sortes.values().all(func(n: int) -> bool: return n == 4))
	var avant := JSON.stringify([Partie.stats("mage"), Partie.dragons_battus, p.keys().size()])
	Partie.sauver()
	Partie.charger()
	_verifier("même équipement après rechargement", avant == JSON.stringify([Partie.stats("mage"), Partie.dragons_battus, Partie.porte("mage").keys().size()]))
	var arme: Dictionary = Partie.porte("mage").arme
	Partie.equiper(arme, "guerrier")
	_verifier("un objet passe d'un héros à l'autre", not Partie.porte("mage").has("arme") and Partie.porte("guerrier").arme == arme)
	get_tree().quit()


func _verifier(nom: String, ok: bool) -> void:
	print("OK : " if ok else "ÉCHEC : ", nom)
