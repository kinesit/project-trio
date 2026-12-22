@tool
class_name Monstre
extends Resource
## Une espèce de monstre. Fichiers dans donnees/monstres/.

@export var nom := "Nouveau monstre"
@export var image: Texture2D
## Points de vie à l'étape 1. Ils montent tout seuls avec les étapes.
@export var pv := 100
@export var vitesse := 10.0
## Hauteur à l'écran, en pixels.
@export var taille := 190.0
@export var vole := false
## Coché pour un boss : moins ralenti, plus fort quand il est blessé.
@export var boss := false
## Couleur des flammes autour de lui. Transparente : pas de flammes.
@export var aura := Color.TRANSPARENT
## Couleurs du bord et du cœur de ces flammes.
@export var aura_bord := Color("c8240a")
@export var aura_coeur := Color("ffd866")
## Sa seconde forme : quand il tombe, il revient sous cette apparence. Vide : il tombe pour de bon.
@export var renait: Monstre
@export var attaques: Array[Attaque] = []
