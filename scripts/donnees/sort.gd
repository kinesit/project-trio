@tool
class_name Sort
extends Resource
## Un sort ou un objet utilisable en combat. À régler dans l'inspecteur, fichiers dans donnees/sorts/.

enum Cible { ENNEMI, TOUS_LES_ENNEMIS, ALLIE, ALLIE_A_TERRE, SOI }
enum Etat { AUCUN, BRISE, EN_FEU, RALENTI, MARQUE }
enum Animation_ { COUP, COUP_LOURD, DEUX_COUPS, TOURBILLON, DISPARITION, PROJECTILE, GLACE, ECLAIR, DRAIN, SPHERE, FLECHE, DEUX_FLECHES, PLUIE, MARQUER, SOIN, PROTECTION, OBJET }

@export var nom := "Nouveau sort"
@export_multiline var description := ""
## Coût en points d'action (5 par tour).
@export_range(0, 7) var pa := 2
@export var cible := Cible.ENNEMI
## Dégâts au niveau 1. 0 = pas de dégâts.
@export var degats := 0
## Points de vie rendus au niveau 1.
@export var soin := 0
## Part des dégâts rendue au lanceur : 0.6 = 60 %.
@export_range(0.0, 1.0, 0.05) var vol_de_vie := 0.0
## Effet laissé sur la cible. Certains déclenchent un combo avec une autre classe.
@export var etat := Etat.AUCUN
@export_group("Apparence")
@export var animation := Animation_.COUP
@export var couleur := Color.WHITE
@export_group("Objet")
## Vide pour un sort. Sinon « potion » ou « plume » : utilise le stock de l'équipe.
@export var objet := ""
