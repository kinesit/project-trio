@tool
class_name Sort
extends Resource
## Un sort ou un objet utilisable en combat. À régler dans l'inspecteur, fichiers dans donnees/sorts/.

enum Nature { PHYSIQUE, MAGIQUE }
enum Cible { ENNEMI, TOUS_LES_ENNEMIS, ALLIE, ALLIE_A_TERRE, SOI, TOUS_LES_ALLIES }
enum Etat { AUCUN, BRISE, EN_FEU, RALENTI, MARQUE, ENSABLE }
enum Animation_ { COUP, COUP_LOURD, DEUX_COUPS, TOURBILLON, DISPARITION, PROJECTILE, GLACE, ECLAIR, DRAIN, SPHERE, FLECHE, DEUX_FLECHES, PLUIE, MARQUER, SOIN, PROTECTION, OBJET, VAGUE, TORNADE, PICS, RAYON, METEORES, RAFALE, LAME_GEANTE, CARTES, CARTE_GEANTE }

@export var nom := "Nouveau sort"
@export_multiline var description := ""
## Physique ou magique : affiché au joueur.
@export var nature := Nature.PHYSIQUE
## Coût en points d'action (5 par tour).
@export_range(0, 7) var pa := 2
@export var cible := Cible.ENNEMI
## Dégâts au niveau 1. 0 = pas de dégâts.
@export var degats := 0
## Points de vie rendus au niveau 1.
@export var soin := 0
## Part des dégâts rendue au lanceur : 0.6 = 60 %.
@export_range(0.0, 1.0, 0.05) var vol_de_vie := 0.0
## Effet laissé sur la cible (Ensablé : ses coups font 15 % de dégâts en moins). Certains déclenchent un combo avec une autre classe.
@export var etat := Etat.AUCUN
@export_group("Hasard")
## La chance : dégâts et soins sont multipliés par un nombre tiré entre ces deux valeurs. 1 et 1 = pas de hasard.
@export_range(0.0, 3.0, 0.05) var chance_min := 1.0
@export_range(0.0, 3.0, 0.05) var chance_max := 1.0
## Coché : pose un état tiré au hasard (Brisé, En feu, Ralenti ou Ensablé).
@export var etat_au_hasard := false
@export_group("Apparence")
@export var animation := Animation_.COUP
@export var couleur := Color.WHITE
@export_group("Objet")
## Vide pour un sort. Sinon « potion » ou « plume » : utilise le stock de l'équipe.
@export var objet := ""


## La nature du sort et sa description, pour les menus.
func resume() -> String:
	if objet:
		return description
	return ("Physique. " if nature == Nature.PHYSIQUE else "Magique. ") + description
