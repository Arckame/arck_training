# Arck Training

*[English version](README.md)*

Mod pour **X4: Foundations** (Egosoft) : un module de station qui permet de
**former le personnel** du joueur.

**Version 1.1.1.** Guide du joueur : [`mod/README.fr.md`](mod/README.fr.md).

## Fonctionnalités

- **Recherche au QG** : « Module de formation » (10 minutes, environ 250 000
  crédits de ressources courantes : composants électroniques avancés,
  circuits intégrés, ensembles de scanners, trousses de médicaments, rations
  de nourriture, pièces de coque). Elle débloque le plan de construction du
  module.
- **Module de formation** : module de bien-être à construire sur les
  stations du joueur, **un seul au maximum par station**. Son modèle est
  dérivé de la structure de connexion argon du jeu, avec des baies vitrées
  sur ses panneaux inclinés.
- **Personnel** : chaque station équipée accueille **1 professeur** et
  jusqu'à **10 étudiants**, affectés avec les outils habituels du jeu
  (transfert d'équipage, « Travaillez ailleurs pour moi »).
- **Sessions de cours**, depuis l'onglet **Équipage** de la station (carte,
  panneau d'information) :
  - durée au choix, de **30 minutes à 24 heures** (par pas de 30 minutes) ;
  - coût payé au lancement : par cycle de 30 minutes, **100 crédits par
    étudiant** et **200 crédits pour le professeur** ;
  - professeur et étudiants restent **verrouillés** pendant la session,
    qui peut être interrompue à tout moment (les progrès déjà acquis sont
    conservés) ;
  - une notification signale la fin de la session.
- **Progression**, à chaque cycle de 30 minutes :
  - chaque étudiant a 50 % de chances de gagner 1 point (1/3 d'étoile) dans
    l'une des compétences où il est **inférieur au professeur** (pilotage,
    ingénierie, abordage, gestion) : un étudiant ne dépasse jamais son
    professeur ;
  - le moral des étudiants et du professeur a 50 % de chances de
    progresser d'un point.

## Prérequis

- X4: Foundations **9.00** ou plus récent.
- Un **QG** (pour la recherche).
- Aucun DLC ni autre mod requis.
- Facultatif : *Mod Support APIs* de SirNukes, pour régler la durée d'un cycle
  (10 à 60 minutes) et le nombre d'étudiants par station (1 à 30). Sans lui,
  les valeurs par défaut décrites ci-dessus s'appliquent.

## Installation

1. Télécharger l'archive de version `arck_training_<version>.zip`.
2. L'extraire dans le répertoire `extensions\` du jeu, de sorte que les
   fichiers `extensions\arck_training\content.xml`, `ext_01.cat` et
   `ext_01.dat` existent. Pour une mise à jour, supprimer d'abord l'ancien
   répertoire `arck_training`.
3. Lancer le jeu et vérifier que **Arck Training** est activé dans le menu
   *Extensions*.

Version de développement : copier plutôt le contenu du répertoire
[`mod/`](mod/) (fichiers libres) dans `extensions\arck_training\`.

## Langues

Les 16 langues du jeu : anglais, français, allemand, espagnol, italien,
portugais (Brésil), polonais, tchèque, russe, ukrainien, bulgare, turc,
japonais, coréen, chinois (simplifié et traditionnel). Les traductions
autres que l'anglais et le français n'ont pas été relues par des locuteurs
natifs : les corrections sont les bienvenues (fichiers [`mod/t/`](mod/t/)).

## Structure du dépôt

| Chemin | Contenu |
|--------|---------|
| [`mod/`](mod/) | Le mod lui-même (contenu de l'extension) : `content.xml`, scripts Mission Director (`md/`), données (`libraries/`), interface Lua (`ui/`), textes (`t/`), modèle 3D et icône (`assets/`, `index/`). |
| [`tools/`](tools/) | Scripts Python de génération : maillage du module (`generate_module_mesh.py`, avec `xmf.py` pour lire et écrire les `.xmf` du jeu) et icône (`generate_module_icon.py`). Les fichiers produits sont versionnés dans `mod/` ; ne pas les éditer à la main. |

## Développement

Outils utilisés pendant le développement :

- `luacheck mod/ui` : analyse statique du Lua (configuration dans
  [`.luacheckrc`](.luacheckrc)) ;
- `xmllint` : vérification des fichiers XML ;
- `python3` avec `lxml`, `numpy` et `Pillow` : scripts de [`tools/`](tools/).

Les scripts de `tools/` lisent les fichiers du jeu décompressés (catalogues
`.cat`/`.dat` extraits, par exemple avec l'*X Catalog Tool* d'Egosoft). Leur
emplacement est défini par la constante `GAME` en tête de chaque script, à
adapter à votre installation.

## Licence

[BSD 2-Clause](LICENSE), pour le travail propre au mod (scripts, code Lua,
textes, outils). Le maillage et l'icône du module sont générés à partir de
fichiers d'X4: Foundations, qui restent la propriété d'Egosoft.

## Auteur

Arckame.

*X4: Foundations* est une marque d'Egosoft. Ce mod n'est ni affilié à
Egosoft, ni approuvé par Egosoft.
