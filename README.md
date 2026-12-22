# Project Trio

Un RPG au tour par tour en 2D. Tu choisis tes héros, tu bats des monstres de plus en plus forts, tu ramasses des objets, et chaque objet équipé change l'apparence du héros.

Seul, tu diriges trois héros. À plusieurs, chacun dirige le sien, jusqu'à trois joueurs.

## Jouer

1. Télécharge ce dépôt : bouton vert **Code**, puis **Download ZIP**, et décompresse-le.
2. Télécharge **Godot 4.8** sur https://godotengine.org/download (version normale, pas « .NET »).
3. Ouvre Godot, clique sur **Importer**, choisis le fichier `project.godot` de ce dossier.
4. Appuie sur **F5** pour lancer le jeu. F11 passe en plein écran.

La partie s'enregistre toute seule sur ton PC après chaque combat.

## Les règles

- 5 points d'action (PA) par tour. Chaque sort en coûte.
- Quand un monstre attaque, un cercle se referme sur le héros visé. **E** pour parer quand il est doré, **Espace** pour esquiver dès qu'il est vert. Tout parer déclenche une contre-attaque.
- Le jeu s'ouvre sur le village : le portail mène à l'aventure, l'armurerie à l'inventaire, la taverne au choix de l'équipe, le panneau au jeu à plusieurs. Clique sur un héros pour voir ses sorts.
- **Tester les sorts** lance un combat sans danger avec ton équipe au niveau 100. Rien n'y est gagné ni perdu.
- Pendant cet entraînement, **Affronter Ignis** lance un vrai combat contre le dragon de feu, toujours sans effet sur ta partie. Quand Ignis tombe, il renaît en noir, plus rapide et plus violent.
- Au niveau 100, une aura entoure le héros.
- 100 étapes dans 7 zones. Chaque zone finit par un boss.
- 100 niveaux par classe : 3 sorts au départ, puis un nouveau tous les 10 niveaux.
- Le Roi des Cartes tire une carte bonus au début de chacun de ses tours (As, Roi, Dame ou Valet), et la plupart de ses sorts dépendent de la chance.
- La fin de chaque combat résume ce qui est gagné et perdu. Une défaite ne retire ni niveau ni objet.
- Chaque victoire donne des objets. Un héros porte une arme, une tenue, une écharpe, une capuche, une amulette, deux anneaux, une ceinture, des bottes, un chapeau, un étendard et une lanterne. Quatre raretés ; l'arme, la tenue et l'écharpe changent son apparence.
- Battre le boss d'une zone ouvre son dragon (toutes les zones sauf la mer). Les six dragons grandissent avec toi et gardent chacun une rune : lumière (vol de vie), nature (vie), ombre (critique), glace (vitesse), foudre (PA) et feu (dégâts). Une rune à la première victoire, puis de temps en temps. Six cases runiques par héros, une seule rune de chaque sorte.
- Certains sorts posent un état (Brisé, Ensablé, Ralenti…) qu'un autre héros transforme en combo.

## Jouer à plusieurs

1. Tout le monde doit avoir la même version du jeu.
2. L'un de vous clique sur **Jouer à plusieurs**, puis **Créer une partie**, et donne le code affiché.
3. Les autres entrent ce code. Chacun choisit sa classe et clique sur **Je suis prêt**.
4. L'hôte choisit l'étape et lance le combat.

Windows peut demander si Godot a le droit d'utiliser le réseau : il faut accepter. Si le jeu signale que ta box n'a pas ouvert le passage, ouvre le port **UDP 24680** vers ton PC dans les réglages de la box, ou laisse un ami héberger.

## Modifier le jeu

Presque tout se règle dans Godot sans écrire de code : double-clique sur un fichier de `donnees/` et change ses valeurs à droite.

| Dossier | Contenu |
| --- | --- |
| `donnees/classes/` | les classes : points de vie, vitesse, liste des sorts |
| `donnees/sorts/` | les sorts : dégâts, coût, animation, couleur |
| `donnees/monstres/` | les monstres : points de vie, attaques et leur rythme |
| `donnees/zones/` | les zones : étapes, monstres, boss, objets qui tombent |
| `donnees/modeles/` | les familles d'objets et leurs couleurs |
| `images/` | les illustrations, les monstres et les décors |
| `scripts/` | le code. `scripts/partie.gd` règle la difficulté et l'expérience |
| `outils/` | les dessins des monstres et des décors, avant leur transformation en images |
| `tests/` | des robots qui jouent tout seuls pour vérifier le jeu |

**Ajouter l'image d'une classe** : deux fichiers dans `images/personnages/`, par exemple pour la Rôdeuse `rodeuse.png` (fond transparent, tournée vers la droite, 1000 pixels de haut) et `rodeuse_masque.png` (même taille, fond noir : arme en rouge, écharpe en vert, tenue en bleu). La classe s'ouvre toute seule. Pour que ses bras bougent, ajoute aussi une ligne dans `BRAS`, en haut de `scripts/heros_2d.gd`.

## Les anciennes versions

- `version-3d/` : le jeu en 3D avec le village, la carte et la prairie. S'ouvre à part dans Godot.
- `version-web/` : la toute première version, dans le navigateur.
