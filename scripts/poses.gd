class_name Poses
## Poses des personnages. Les angles sont en radians.
## arm/arl : épaule droite/gauche (négatif = vers l'avant), rz/lz : écart du bras,
## er/el : coude, lean : buste penché, turn : buste tourné, y : hauteur, ll/lr : jambes.

const REPOS := {
	"guerrier": {"arm": 0.42, "rz": -0.5, "er": -0.35, "arl": -0.5, "lz": 0.42, "el": -0.45, "lean": 0.16, "turn": 0.3, "y": -0.07, "ll": -0.42, "lr": 0.36},
	"mage": {"arm": -0.3, "rz": -0.32, "er": -0.65, "arl": -0.45, "lz": 0.4, "el": -1.1, "lean": -0.05, "turn": -0.2, "y": 0.0, "ll": -0.14, "lr": 0.1},
	"rodeuse": {"arm": 0.5, "rz": -0.42, "er": -1.05, "arl": -0.3, "lz": 0.26, "el": -0.3, "lean": 0.02, "turn": 0.5, "y": -0.02, "ll": -0.24, "lr": 0.14},
	"chevalier_mage": {"arm": 0.12, "rz": -0.55, "er": -0.1, "arl": 0.1, "lz": 0.36, "el": -0.5, "lean": -0.04, "turn": 0.22, "y": -0.03, "ll": -0.22, "lr": 0.2},
	"habitant": {"arm": 0.05, "rz": -0.18, "er": -0.25, "arl": 0.05, "lz": 0.18, "el": -0.25, "lean": 0.0, "turn": 0.0, "y": 0.0, "ll": 0.0, "lr": 0.0},
}
## En exploration, les trois héros marchent buste droit.
const DEBOUT := {"arm": 0.0, "rz": -0.2, "er": -0.35, "arl": 0.0, "lz": 0.2, "el": -0.35, "lean": 0.04, "turn": 0.0, "y": 0.0, "ll": 0.0, "lr": 0.0}
const VICTOIRE := {
	"guerrier": {"arm": -2.9, "er": 0.0, "rz": -0.25, "arl": 0.2, "lean": -0.08},
	"mage": {"arl": -2.2, "el": -0.5, "lz": 0.6, "arm": -0.8, "lean": -0.12},
	"rodeuse": {"arl": -2.7, "el": 0.0, "lz": 0.3, "arm": 0.4, "er": -1.4, "lean": -0.05},
	"chevalier_mage": {"arm": -2.6, "er": -0.2, "rz": -0.4, "arl": -0.3, "el": -1.3, "lean": -0.1},
}
const GARDE := {"arm": -1.15, "er": -1.25, "rz": 0.15, "arl": -1.15, "el": -1.25, "lz": -0.15, "lean": 0.2}
const PARADE := {"arm": -1.5, "er": -1.3, "rz": 0.1, "arl": -1.5, "el": -1.3, "lz": -0.1, "lean": -0.12}
const ARME_LEVEE := {"arm": -2.7, "er": -0.5, "rz": -0.3, "arl": 0.4, "el": -0.4, "lean": -0.22, "turn": -0.55}
const COUP := {"arm": 0.3, "er": 0.0, "rz": 0.35, "arl": 0.6, "lean": 0.42, "turn": 0.55}
const ARME_LEVEE_2 := {"arl": -2.6, "el": -0.5, "lz": 0.4, "arm": 0.5, "lean": -0.15, "turn": 0.6}
const COUP_2 := {"arl": 0.3, "el": 0.0, "lz": -0.4, "arm": 0.5, "lean": 0.42, "turn": -0.4}
const DEUX_MAINS := {"arm": -2.9, "er": -0.4, "rz": -0.05, "arl": -2.9, "el": -0.4, "lz": 0.05, "lean": -0.35, "dy": 0.35}
const ABATTRE := {"arm": -0.1, "er": 0.0, "rz": 0.0, "arl": -0.1, "el": 0.0, "lz": 0.0, "lean": 0.6, "dy": -0.12}
const INCANTER := {"arm": -2.3, "er": -0.3, "rz": -0.35, "arl": -1.2, "el": -0.8, "lean": -0.16}
const LANCER := {"arm": -1.35, "er": -0.05, "rz": -0.1, "arl": -1.55, "el": -0.05, "lz": 0.1, "lean": 0.22, "turn": 0.1}
const BANDER := {"arl": -1.6, "el": 0.0, "lz": -0.35, "arm": -1.5, "er": -1.9, "rz": -0.75, "turn": -0.75, "lean": -0.04}
const DECOCHER := {"arl": -1.6, "el": 0.0, "lz": -0.35, "arm": -0.9, "er": -1.2, "rz": -1.2, "turn": -0.75, "lean": -0.1}
const BRAS_LEVES := {"arm": -2.4, "arl": -2.4, "rz": -0.5, "lz": 0.5, "el": -0.2, "er": -0.2, "lean": -0.1}
const TOURNOYER := {"arm": -0.2, "rz": -1.5, "er": 0.0, "arl": -0.2, "lz": 1.5, "el": 0.0, "dy": 0.1}
