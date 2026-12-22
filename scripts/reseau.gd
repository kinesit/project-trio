extends Node
## Le jeu à plusieurs. Accessible partout sous le nom « Reseau ».
## Un joueur héberge, les autres le rejoignent avec un code. Ensuite chaque PC joue le même combat,
## avec le même tirage au sort ; seuls les choix des joueurs voyagent.

## Un choix de combat est arrivé.
signal recu(cle: String, valeur: Variant)
## La liste des joueurs du salon a changé.
signal joueurs_changes
## La connexion a échoué ou s'est coupée. « raison » est à montrer au joueur.
signal coupe(raison: String)
signal joueur_parti(id: int)
## Le code à donner aux amis est connu.
signal code_pret

const PORT := 24680
const MAX_JOUEURS := 3
## À augmenter quand les règles changent : deux versions différentes ne peuvent pas jouer ensemble.
## Bonus les plus forts qu'un équipement complet peut donner.
const STATS_MAX := {"degats": 1.4, "pv": 1.4, "vitesse": 0.7, "vol": 0.15, "critique": 0.4, "pa": 2}
const VERSION := 4
const LETTRES := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

## Vrai pendant une partie à plusieurs.
var en_ligne := false
## Combat préparé : {"numero", "etape", "graine", "fiches", "joueurs"}. « joueurs » dit qui dirige chaque héros.
var combat := {}
## Numéro de joueur -> {"nom", "pret", "fiche"}. L'hôte est le numéro 1.
var joueurs := {}
var mon_nom := "Joueur"
## Étape choisie par l'hôte.
var etape := 1
var code := ""
## Vrai si la box a bien voulu ouvrir le port toute seule.
var port_ouvert := false
var _tampon: Array = []
var _adresses: Array[String] = []
var _essai := 0
var _fil: Thread
var _upnp: UPNP


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_disconnected.connect(_deconnecte)
	multiplayer.connected_to_server.connect(_connecte)
	multiplayer.connection_failed.connect(_essayer_adresse)
	multiplayer.server_disconnected.connect(func() -> void: _couper("L'hôte a quitté la partie."))


func moi() -> int:
	return multiplayer.get_unique_id() if en_ligne else 1


func hote() -> bool:
	return moi() == 1


func nom_de(joueur: int) -> String:
	return joueurs.get(joueur, {}).get("nom", "Un joueur")


# ---------- Combat ----------

## Prépare un combat en solo : les trois héros sont à moi.
func preparer_solo(n: int) -> void:
	combat = {"numero": 0, "etape": n, "graine": randi(), "fiches": Partie.equipe.map(func(c: String) -> Dictionary: return Partie.fiche(c)), "joueurs": Partie.equipe.map(func(_c: String) -> int: return 1)}


## Un combat pour essayer les sorts : l'équipe au niveau 100, sans rien gagner ni perdre.
func preparer_entrainement() -> void:
	preparer_solo(93)
	combat.entrainement = true
	for f in combat.fiches:
		f.niveau = Partie.NIVEAU_MAX


## Un vrai combat contre un dragon, avec une équipe de niveau 100 bien équipée. Rien n'y est gagné ni perdu.
func preparer_essai(n: int) -> void:
	preparer_solo(n)
	combat.essai = true
	for f in combat.fiches:
		f.niveau = Partie.NIVEAU_MAX
		f.stats = f.stats.duplicate()
		f.stats.degats = maxf(f.stats.degats, 0.7)
		f.stats.pv = maxf(f.stats.pv, 0.7)
		f.stats.vitesse = maxf(f.stats.vitesse, 0.3)


## Envoie un choix de combat aux autres.
func publier(cle: String, valeur: Variant) -> void:
	if en_ligne:
		_message.rpc(int(combat.numero), cle, valeur)


## Les choix arrivés pendant que ce PC chargeait encore le combat.
func vider_tampon() -> void:
	var l := _tampon
	_tampon = []
	for m in l:
		if m[0] == int(combat.numero):
			recu.emit(m[1], m[2])


@rpc("any_peer", "call_remote", "reliable")
func _message(numero: int, cle: String, valeur: Variant) -> void:
	if not (valeur is String or valeur is Array):
		return
	if numero != int(combat.get("numero", -1)) or recu.get_connections().is_empty():
		_tampon.append([numero, cle, valeur])
	else:
		recu.emit(cle, valeur)


# ---------- Salon ----------

func heberger() -> bool:
	quitter()
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, MAX_JOUEURS - 1) != OK:
		coupe.emit("Impossible d'héberger : une autre partie est peut-être déjà ouverte sur ce PC.")
		return false
	multiplayer.multiplayer_peer = p
	en_ligne = true
	etape = mini(Partie.etape, Partie.etape_max)
	joueurs = {1: _presentation()}
	joueurs_changes.emit()
	# Demander à la box d'ouvrir le port prend quelques secondes : on le fait à part.
	_fil = Thread.new()
	_fil.start(_ouvrir_port)
	return true


func rejoindre(code_: String) -> bool:
	quitter()
	_adresses = _lire_code(code_)
	if _adresses.is_empty():
		coupe.emit("Ce code n'est pas valable. Vérifie chaque lettre.")
		return false
	en_ligne = true
	_essai = 0
	_essayer_adresse()
	return true


## Un code contient l'adresse internet de l'hôte, puis son adresse à la maison. On essaie les deux.
func _essayer_adresse() -> void:
	if not en_ligne:
		return
	if _essai >= _adresses.size():
		_couper("Impossible de joindre l'hôte. Vérifiez que sa partie est ouverte ; sinon sa box bloque peut-être la connexion.")
		return
	var p := ENetMultiplayerPeer.new()
	var adresse := _adresses[_essai]
	_essai += 1
	if p.create_client(adresse, PORT) != OK:
		_essayer_adresse.call_deferred()
		return
	multiplayer.multiplayer_peer = p
	# Sans réponse au bout de 6 secondes, on passe à l'adresse suivante.
	var numero := _essai
	await get_tree().create_timer(6.0, true, false, true).timeout
	if en_ligne and numero == _essai and joueurs.is_empty():
		p.close()
		_essayer_adresse()


func _connecte() -> void:
	_se_presenter.rpc_id(1, VERSION, _presentation())


func quitter() -> void:
	en_ligne = false
	joueurs = {}
	combat = {}
	code = ""
	_tampon = []
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _fil:
		_fil.wait_to_finish()
		_fil = null
	if _upnp:
		_upnp.delete_port_mapping(PORT, "UDP")
		_upnp = null


func _couper(raison: String) -> void:
	if not en_ligne:
		return
	quitter()
	coupe.emit(raison)


func _presentation() -> Dictionary:
	return {"nom": mon_nom, "pret": false, "fiche": Partie.fiche(Partie.equipe[0])}


## Change ma classe ou dis que je suis prêt.
func me_mettre_a_jour(classe: String, pret: bool) -> void:
	var p := _presentation()
	p.fiche = Partie.fiche(classe)
	p.pret = pret
	if hote():
		_enregistrer(1, p)
	else:
		_se_presenter.rpc_id(1, VERSION, p)


@rpc("any_peer", "call_remote", "reliable")
func _se_presenter(version: int, p: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not hote():
		return
	if version != VERSION:
		_refuser.rpc_id(id, "Vous n'avez pas la même version du jeu. Mettez-la à jour tous les deux.")
	elif joueurs.has(id) or joueurs.size() < MAX_JOUEURS:
		_enregistrer(id, p)


@rpc("authority", "call_remote", "reliable")
func _refuser(raison: String) -> void:
	_couper.call_deferred(raison)


func _enregistrer(id: int, p: Dictionary) -> void:
	var fiche := _verifier_fiche(p.get("fiche"))
	if fiche.is_empty():
		return
	# Une classe par joueur : le premier arrivé la garde.
	var prises := []
	for autre in joueurs:
		if autre != id:
			prises.append(joueurs[autre].fiche.classe)
	if fiche.classe in prises:
		if joueurs.has(id):
			fiche = joueurs[id].fiche
		else:
			for c: String in Partie.toutes_les_classes():
				if c not in prises and Partie.classe(c).jouable():
					_changer_classe.rpc_id(id, c)
					return
	joueurs[id] = {"nom": str(p.get("nom", "Joueur")).strip_edges().left(16), "pret": bool(p.get("pret", false)), "fiche": fiche}
	_diffuser()


## L'hôte demande à un joueur de prendre une classe libre.
@rpc("authority", "call_remote", "reliable")
func _changer_classe(classe: String) -> void:
	me_mettre_a_jour(classe, false)


## Ne garde d'une fiche reçue que des valeurs possibles.
func _verifier_fiche(f: Variant) -> Dictionary:
	if f is not Dictionary or f.get("classe") not in Partie.toutes_les_classes() or not Partie.classe(f.classe).jouable():
		return {}
	var objets := []
	for o in f.get("objets", []):
		if o is Dictionary and o.get("piece") in Partie.VISIBLES and str(o.get("modele")).is_valid_identifier() and ResourceLoader.exists("res://donnees/modeles/%s.tres" % o.modele):
			objets.append({"modele": o.modele, "piece": o.piece, "rarete": clampi(int(o.get("rarete", 0)), 0, 3)})
	var r := {"classe": f.classe, "niveau": clampi(int(f.get("niveau", 1)), 1, Partie.NIVEAU_MAX), "objets": objets}
	var s = f.get("stats")
	r.stats = {}
	for k in STATS_MAX:
		r.stats[k] = clampf(float(s.get(k, 0.0)), 0.0, STATS_MAX[k]) if s is Dictionary else 0.0
	r.stats.pa = int(r.stats.pa)
	return r


func choisir_etape(n: int) -> void:
	etape = clampi(n, 1, Partie.etape_max)
	_diffuser()


func _diffuser() -> void:
	_liste.rpc(joueurs, etape)
	joueurs_changes.emit()


@rpc("authority", "call_remote", "reliable")
func _liste(l: Dictionary, n: int) -> void:
	joueurs = l
	etape = n
	joueurs_changes.emit()


func tous_prets() -> bool:
	return joueurs.size() > 1 and joueurs.keys().all(func(id: int) -> bool: return id == 1 or joueurs[id].pret)


## L'hôte lance le combat pour tout le monde.
func lancer() -> void:
	var ids := joueurs.keys()
	ids.sort()
	var c := {"numero": randi() % 1000000 + 1, "etape": etape, "graine": randi(), "fiches": ids.map(func(id: int) -> Dictionary: return joueurs[id].fiche), "joueurs": ids}
	for id in ids:
		joueurs[id].pret = false
	_diffuser()
	_commencer.rpc(c)


@rpc("authority", "call_local", "reliable")
func _commencer(c: Dictionary) -> void:
	combat = c
	Partie.aller("combat")


func _deconnecte(id: int) -> void:
	if not joueurs.has(id):
		return
	joueur_parti.emit(id)
	if hote():
		joueurs.erase(id)
		_diffuser()


# ---------- Code et box internet ----------

func _ouvrir_port() -> void:
	var u := UPNP.new()
	var internet := ""
	var ouvert := false
	if u.discover(2500, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() and u.get_gateway().is_valid_gateway():
		ouvert = u.add_port_mapping(PORT, PORT, "Project Trio", "UDP") == UPNP.UPNP_RESULT_SUCCESS
		internet = u.query_external_address()
	_port_fait.call_deferred(u if ouvert else null, internet)


func _port_fait(u: UPNP, internet: String) -> void:
	if not en_ligne:
		return
	_upnp = u
	port_ouvert = u != null and internet != ""
	code = _faire_code(internet if internet else "0.0.0.0", _adresse_maison())
	code_pret.emit()


func _adresse_maison() -> String:
	var choix := "127.0.0.1"
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and int(a.split(".")[1]) in range(16, 32)):
			choix = a
			if a.begins_with("192.168."):
				break
	return choix


## Écrit deux adresses en 13 lettres faciles à recopier.
func _faire_code(a: String, b: String) -> String:
	var bits := ""
	for n in a.split(".") + b.split("."):
		bits += String.num_int64(int(n), 2).lpad(8, "0")
	bits = bits.rpad(65, "0")
	var t := ""
	for i in 13:
		t += LETTRES[bits.substr(i * 5, 5).bin_to_int()]
	return "%s-%s-%s" % [t.substr(0, 4), t.substr(4, 4), t.substr(8)]


func _lire_code(c: String) -> Array[String]:
	var bits := ""
	for l in c.to_upper().replace("-", "").replace(" ", ""):
		var i := LETTRES.find(l)
		if i < 0:
			return []
		bits += String.num_int64(i, 2).lpad(5, "0")
	if bits.length() != 65:
		return []
	var l: Array[String] = []
	for k in 2:
		var n: Array[String] = []
		for i in 4:
			n.append(str(bits.substr(k * 32 + i * 8, 8).bin_to_int()))
		if n[0] != "0":
			l.append(".".join(n))
	return l


func _exit_tree() -> void:
	quitter()
