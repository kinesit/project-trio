# Project Trio

RPG 3D coopératif au tour par tour, dans un style cartoon, pour trois joueurs. Fait avec [Godot 4.8](https://godotengine.org).

**Où on en est :** l'aventure commence à La cité blanche, le village. On y trouve la taverne, une marchande et la sortie vers la carte du monde. La première des six zones, la prairie de JolieValée, se joue jusqu'à son chef et sa relique ; une forêt sert de détour. Les cinq autres zones sont sur la carte, marquées « à venir ». Quatre classes montent chacune jusqu'au niveau 100 et apprennent 13 sorts. Il manque encore l'équipement et le jeu en ligne : une seule personne dirige les trois héros. L'ancienne version pour navigateur est gardée dans `version-web/`.

## Installer et lancer sur Windows

1. **Godot.** Va sur [godotengine.org/download/windows](https://godotengine.org/download/windows/) et télécharge **Godot Engine 4.8**, la version normale, pas celle marquée « .NET ». C'est un fichier zip : fais un clic droit, **Extraire tout**, et range le dossier où tu veux. Il n'y a pas d'installation. Prenez tous les deux la même version.
2. **Le jeu.** Avec [GitHub Desktop](https://desktop.github.com), connecte-toi, puis **File > Clone repository**, choisis `project-trio` et clique sur **Clone**.
3. **Ouvrir le projet.** Lance `Godot_v4.8-stable_win64.exe`. Clique sur **Importer**, choisis le fichier `project.godot` dans le dossier du jeu, puis **Ouvrir**.
4. **Jouer.** Appuie sur **F5**. Pour essayer seulement la scène ouverte, **F6**.

La première ouverture prend un peu plus de temps, car Godot prépare les modèles 3D. Des lignes rouges à propos de `theme.tres` et des polices peuvent apparaître cette fois-là : c'est normal, elles ne reviennent pas ensuite.

## Jouer

| Touche | Action |
| --- | --- |
| **ZQSD** ou flèches | Marcher (**Maj** pour aller lentement) |
| Clic droit maintenu | Tourner la vue |
| **E** | Parler, ouvrir, entrer |
| **1** à **9**, **0**, ou souris | Choisir une action en combat |
| **F** | Finir le tour |
| **E** au moment de l'impact | Parade : donne 1 PA, et tout parer déclenche une contre-attaque |
| **Espace** au moment de l'impact | Esquive : plus facile, mais ne rapporte rien |

Le tableau de la taverne lance les combats directement, et permet de recommencer à zéro. « Monstres à notre niveau » rend ces combats aussi forts que ton équipe, avec l'expérience qui va avec.

L'estrade de la taverne sert à choisir les trois classes de l'équipe. Chaque classe a son propre niveau, de 1 à 100. Elle commence avec 3 sorts, en apprend un tous les 10 niveaux, et une aura l'entoure au niveau 100. Le **mode essai** met tout le monde au niveau 100 pour voir les sorts et l'aura, sans rien changer à ta sauvegarde de niveaux.

## Construire une zone à la souris

L'éditeur s'affiche en général dans la langue de Windows ; les noms anglais sont entre guillemets.

1. Dans le panneau **Système de fichiers** (« FileSystem », en bas à gauche), ouvre `scenes/zones/`. Clic droit sur `zone_vide.tscn`, **Dupliquer** (« Duplicate »), et donne un nom, par exemple `grotte.tscn`. Double-clique dessus.
2. Glisse des objets depuis le dossier `objets/` jusque dans la vue 3D : arbres, rochers, maison, coffre, lanterne...
3. Déplace-les avec **W**, tourne-les avec **E**, agrandis-les avec **R**. **Ctrl + D** copie l'objet choisi. Garde **Ctrl** appuyé pour aligner les objets, pratique pour les sols et les murs.
4. Pour bouger la vue : bouton du milieu pour tourner, **Maj** + bouton du milieu pour glisser, molette pour zoomer.
5. Appuie sur **F6** pour te promener dans ta zone.

Certains objets se règlent dans l'**Inspecteur**, à droite, une fois sélectionnés :

| Objet | Réglage |
| --- | --- |
| `groupe_monstres` | **Rencontre** : glisse un fichier de `donnees/rencontres/` |
| `passage` et `porte` | **Destination** : la zone où ils mènent |
| `habitant` et `panneau` | **Nom** et **Texte** : une ligne par bulle de dialogue |
| `coffre` | Le nombre de **Potions** et de **Plumes** |
| `mur_invisible` | À poser au bord de la zone, pour qu'on n'en sorte pas |
| `Depart` | L'endroit où l'équipe apparaît |
| `marchande` | Ce qu'elle dit et le prix de ses potions et de ses plumes |
| La zone elle-même (tout en haut de la liste) | **Histoire** : le texte raconté à la première visite |

Pour relier ta zone au reste, ouvre la fiche d'un lieu dans `donnees/lieux/` et choisis ta zone dans **Scene** : elle devient visitable depuis la carte du monde. **Condition** est le combat à gagner avant de pouvoir y aller ; laisse vide pour l'ouvrir tout de suite. Tu peux aussi poser un `passage` dans une zone voisine et choisir la tienne comme destination.

## Changer les personnages, les sorts et les monstres

Double-clique sur une fiche du dossier `donnees/` : elle s'ouvre dans l'Inspecteur, sans toucher au code.

| Pour changer | Dossier |
| --- | --- |
| Les points de vie, la vitesse et les sorts d'une classe, dans l'ordre où elle les apprend | `donnees/classes/` |
| Le coût, les dégâts, l'effet et l'animation d'un sort | `donnees/sorts/` (52 sorts et 2 objets) |
| Les monstres, leurs attaques et leur rythme | `donnees/monstres/` |
| Les combats, leur difficulté, l'expérience et l'or gagnés, la relique et le dialogue d'après | `donnees/rencontres/` |
| Les reliques et leur pouvoir | `donnees/reliques/` |
| Les lieux de la carte du monde | `donnees/lieux/` |
| Les bruitages | `sons/` : remplace un fichier `.wav` par un autre du même nom |

Pour en créer un nouveau, duplique une fiche existante. Les règles du combat sont dans `scripts/combat/combat.gd`, les poses des héros dans `scripts/poses.gd` et les couleurs des menus dans `interface/theme.tres`.

Pour ajouter un modèle 3D trouvé ailleurs, dépose le fichier `.glb` dans `modeles/`, puis glisse-le dans une scène. Vérifie que sa licence autorise de l'utiliser.

## Travailler à deux

Chacun travaille sur sa propre copie, appelée une branche, pour ne pas écraser le travail de l'autre. Dans GitHub Desktop :

1. Reviens sur la branche `main` et clique sur **Fetch origin**, puis **Pull origin** s'il apparaît, pour avoir la dernière version.
2. **Branch > New branch**, avec un nom qui dit ce que tu fais, par exemple `nouvelle-grotte`.
3. Fais tes changements dans Godot, enregistre avec **Ctrl + S** et teste avec **F5**.
4. Écris une phrase en bas à gauche, clique sur **Commit**, puis sur **Publish branch**.
5. Clique sur **Create Pull Request**. L'autre essaie ta version, puis l'ajoute au jeu avec **Merge pull request**.

**Ne modifiez pas la même scène (`.tscn`) en même temps** : GitHub ne sait pas bien mélanger deux versions d'une scène. Une zone chacun, et tout va bien. Avant de changer de branche, enregistre dans Godot ; s'il propose de recharger les fichiers, accepte.

## Pour aller plus loin

- `tests/robot.tscn` joue tout seul pour vérifier le jeu. Les commandes sont au début de `tests/robot.gd`.
- `outils/export_modeles/` a converti les modèles de la version web en fichiers `.glb`. Inutile pour jouer.
- Les polices de `polices/` sont sous licence OFL, jointe dans le même dossier.
