@tool
class_name Rencontre
extends Resource
## Un combat : quels monstres, quelle difficulté, quelle récompense. Fichiers dans donnees/rencontres/.

@export var nom := "Nouveau combat"
## De 1 à 4 monstres.
@export var monstres: Array[Monstre] = []
@export var niveau_conseille := 1
## Multiplie les points de vie des monstres.
@export var force_pv := 1.0
## Multiplie les dégâts des monstres.
@export var force_degats := 1.0
@export var xp := 80
## Pièces d'or gagnées.
@export var pieces := 15
## Donnée à la première victoire.
@export var relique: Relique
@export_group("Après la première victoire")
@export var orateur := ""
## Une ligne = une bulle, affichée au retour dans la zone.
@export_multiline var dialogue := ""
@export_group("")
## Le lieu affiché derrière le combat.
@export var decor: PackedScene
