# Project Trio

RPG 3D coopératif au tour par tour, dans un style cartoon, pour trois joueurs.

**Où on en est :** un prototype des combats. Depuis la taverne, on équipe les héros, on choisit leurs sorts, puis on part dans l'un des cinq combats. Une seule personne dirige les trois héros pour l'instant : le jeu en ligne et l'exploration n'existent pas encore.

## Lancer le jeu sur Windows

Il n'y a rien à installer pour jouer, à part Chrome ou Edge à jour.

1. Récupère le dossier du jeu avec [GitHub Desktop](https://desktop.github.com) : connecte-toi, puis **File > Clone repository**, choisis `project-trio` et clique sur **Clone**.
2. Ouvre le dossier : **Repository > Show in Explorer**.
3. Double-clique sur `index.html`. Le jeu s'ouvre dans ton navigateur.

Avec un terminal, la première étape devient `git clone https://github.com/kinesit/project-trio.git`.

Juste pour essayer, tu peux aussi cliquer sur **Code > Download ZIP** en haut de la page GitHub. Fais ensuite un clic droit sur le fichier et **Extraire tout** avant d'ouvrir `index.html`, sinon le jeu ne se charge pas.

## Jouer

- À la taverne, équipe tes héros et choisis leurs sorts, puis clique sur **Lancer un combat**.
- Quand un ennemi attaque, défends-toi au bon moment : **E** pour parer, **Espace** pour esquiver.
- La partie se sauvegarde dans ton navigateur, sur ton PC. Elle n'est pas partagée avec l'autre.

## Modifier le jeu

Ouvre un fichier avec un éditeur comme [VS Code](https://code.visualstudio.com), change-le, enregistre, puis recharge la page du jeu avec **F5**.

| Pour changer | Fichier | À chercher |
| --- | --- | --- |
| Les points de vie, la vitesse et les sorts d'une classe | `js/game.js` | `HEROES` |
| Le coût, les dégâts et le texte d'un sort | `js/game.js` | `SKILLS` |
| Les monstres et leurs attaques | `js/game.js` | `FOES` |
| Les combats et leur difficulté | `js/game.js` | `FIGHTS` |
| Les pièces d'équipement | `js/models.js` | `ITEMS` |
| L'apparence des héros et des monstres | `js/models.js` | `LOOK`, `MODEL` |
| Le décor de la forêt et celui de la taverne | `js/models.js` | `scenery`, `tavern` |
| Les effets visuels des sorts | `js/fx.js` | |
| Les couleurs et la disposition des menus | `css/style.css` | |

`lib/` contient three.js, le moteur 3D : on n'y touche pas. `references/` contient les dessins qui servent de modèle aux personnages.

Si la page reste bloquée après une modification, appuie sur **F12** et ouvre l'onglet **Console** : l'erreur y indique le fichier et la ligne.

## Travailler à deux

Chacun travaille sur sa propre copie, appelée une branche, pour ne pas écraser le travail de l'autre. Dans GitHub Desktop :

1. Reviens sur la branche principale et clique sur **Fetch origin**, puis **Pull origin** s'il apparaît, pour avoir la dernière version.
2. **Branch > New branch**, avec un nom qui dit ce que tu fais, par exemple `nouveau-monstre`.
3. Fais tes changements et teste le jeu.
4. Écris une phrase en bas à gauche, clique sur **Commit**, puis sur **Publish branch**.
5. Clique sur **Create Pull Request**. L'autre essaie ta version, puis l'ajoute au jeu avec **Merge pull request**.
