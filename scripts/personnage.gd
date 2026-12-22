class_name Personnage
extends Node3D
## Un héros, un habitant ou un monstre animé. Le modèle 3D est un enfant de ce nœud.
## Les bras, jambes, tête... du modèle sont retrouvés par leur nom (armL, legR, head...).

## Pose de repos, voir scripts/poses.gd. « aucune » garde celle du modèle.
@export_enum("aucune", "guerrier", "mage", "rodeuse", "habitant", "chevalier_mage") var pose_repos := "aucune"
## Hauteur en mètres : sert à placer le nom, les dégâts et les effets.
@export var hauteur := 2.5
## Coché pour les monstres volants : ils flottent et battent des ailes.
@export var vole := false

const CANAUX := {
	"arm": ["armR", 0], "rz": ["armR", 2], "er": ["foreR", 0],
	"arl": ["armL", 0], "lz": ["armL", 2], "el": ["foreL", 0],
	"lean": ["body", 0], "turn": ["body", 1], "ll": ["legL", 0], "lr": ["legR", 0],
}

## Vrai pendant une action : l'animation de repos est alors suspendue.
var occupe := false
var garde := false
## 0 = immobile, 1 = pleine course.
var marche := 0.0
var os := {}
var repos := {}
var _temps := 0.0
var _phase := randf() * 6.0
var _pas := 0.0
var _anim: Tween


func _ready() -> void:
	for nom in ["body", "head", "armL", "armR", "foreL", "foreR", "legL", "legR"]:
		var n := find_child(nom, true, false) as Node3D
		if n:
			n.rotation_order = EULER_ORDER_XYZ
			os[nom] = n
	for canal in CANAUX:
		if os.has(CANAUX[canal][0]):
			repos[canal] = _lire(canal)
	if os.has("body"):
		repos["y"] = os.body.position.y
	_base_y = repos.get("y", 0.0)
	changer_repos(Poses.REPOS.get(pose_repos, {}))

var _base_y := 0.0


## Change la pose au repos et l'applique tout de suite.
func changer_repos(pose: Dictionary) -> void:
	for canal in pose:
		if repos.has(canal):
			repos[canal] = _base_y + pose[canal] if canal == "y" else pose[canal]
	for canal in repos:
		_ecrire(canal, repos[canal])


func _lire(canal: String) -> float:
	if canal == "y":
		return os.body.position.y
	return os[CANAUX[canal][0]].rotation[CANAUX[canal][1]]


func _ecrire(canal: String, v: float) -> void:
	if canal == "y":
		os.body.position.y = v
	else:
		os[CANAUX[canal][0]].rotation[CANAUX[canal][1]] = v


## Va vers une pose en « duree » secondes. Une pose vide ramène au repos.
func poser(pose: Dictionary, duree: float, transition := Tween.EASE_IN_OUT) -> void:
	if _anim:
		_anim.kill()
	var depart := {}
	var but := {}
	for canal in repos:
		depart[canal] = _lire(canal)
		but[canal] = repos.y + pose.get("dy", 0.0) if canal == "y" else pose.get(canal, repos[canal])
	_anim = create_tween()
	_anim.tween_method(func(k: float) -> void:
		for canal in repos:
			_ecrire(canal, lerpf(depart[canal], but[canal], k)),
		0.0, 1.0, duree).set_trans(Tween.TRANS_CUBIC).set_ease(transition)


func _process(delta: float) -> void:
	_temps += delta
	if marche > 0.01:
		_pas += delta * 11.0
		_marcher()
	elif not occupe:
		_respirer()


func _marcher() -> void:
	if not os.has("legL"):
		if os.has("body"):
			os.body.position.y = repos.y + absf(sin(_pas)) * 0.12 * marche
		return
	var s := sin(_pas) * marche
	os.legL.rotation.x = s * 0.85
	os.legR.rotation.x = -s * 0.85
	if occupe:
		return
	os.armL.rotation.x = -s * 0.6
	os.armR.rotation.x = s * 0.45
	os.body.position.y = repos.y + absf(cos(_pas)) * 0.05 * marche
	os.body.rotation.x = repos.lean + 0.1 * marche


func _respirer() -> void:
	if not os.has("body"):
		return
	var t := _temps * 2.1 + _phase
	var s := sin(t)
	if vole:
		os.body.position.y = repos.y + sin(t * 1.3) * 0.13
		var ailes := sin(_temps * 11.0 + _phase) * 0.45
		os.armL.rotation.z = ailes
		os.armR.rotation.z = -ailes
		return
	var k := 1.0 + s * 0.012
	os.body.scale = Vector3(1.0 / k, k, 1.0 / k)
	if not os.has("legL"):
		os.head.rotation.z = s * 0.05
		return
	var cible: Dictionary = Poses.GARDE if garde else {}
	for canal in repos:
		if canal != "y":
			_ecrire(canal, cible.get(canal, repos[canal]))
	os.body.position.y = repos.y
	os.armL.rotation.x += s * 0.06
	os.armR.rotation.x -= s * 0.06
	os.foreL.rotation.x += sin(t + 0.8) * 0.05
	os.head.rotation.y = sin(t * 0.45) * 0.2


## Position d'une main dans le monde (gauche = celle qui tient l'arc).
func main_3d(gauche := false) -> Vector3:
	var n: Node3D = os.get("foreL" if gauche else "foreR")
	return n.global_position if n else global_position + Vector3.UP * hauteur * 0.5


func milieu() -> Vector3:
	return global_position + Vector3(0, hauteur * 0.52, 0.2)


## L'aura du niveau maximum, dans la couleur de la classe.
func montrer_aura(couleur: Color) -> void:
	if has_node("Aura"):
		return
	var a := Aura.new()
	a.name = "Aura"
	a.couleur = couleur
	a.hauteur = hauteur
	add_child(a)
