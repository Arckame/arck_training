# Arck Training

*[English version](README.md)*

Mod pour **X4: Foundations** (Egosoft) : un module de station qui permet de
**former le personnel** du joueur.

> **Statut : prototype.** Le mod est en cours de développement ; son
> équilibrage et son fonctionnement peuvent encore changer d'une version à
> l'autre.

## Fonctionnalités

- **Recherche au QG** : « Module de formation » (10 minutes, environ
  250 000 crédits de ressources courantes : électronique avancée,
  micropuces, réseaux de scanners, fournitures médicales, rations
  alimentaires, pièces de coque). Elle débloque le plan de construction du
  module.
- **Module de formation** : module de connexion à construire sur les
  stations du joueur, dérivé de la structure de connexion argon du jeu,
  avec des baies vitrées sur ses panneaux inclinés.
- **Personnel** : chaque module accueille **1 professeur** et jusqu'à
  **10 étudiants**, affectés avec les outils habituels du jeu (transfert
  d'équipage, « Travailler ailleurs »).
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

## Installation

1. Télécharger le dépôt (ou une archive de version).
2. Copier le contenu du répertoire [`mod/`](mod/) dans le répertoire
   `extensions\arck_training\` du jeu, de sorte que le fichier
   `extensions\arck_training\content.xml` existe.
3. Lancer le jeu et vérifier que **Arck Training** est activé dans le menu
   *Extensions*.

## Langues

- Anglais
- Français

## Structure du dépôt

| Chemin | Contenu |
|--------|---------|
| [`mod/`](mod/) | Le mod lui-même (contenu de l'extension) : `content.xml`, scripts Mission Director (`md/`), données (`libraries/`), interface Lua (`ui/`), textes (`t/`), modèle 3D et icône (`assets/`, `index/`). |
| [`tools/`](tools/) | Scripts Python de génération : maillage du module (`generate_module_mesh.py`, avec `xmf.py` pour lire et écrire les `.xmf` du jeu) et icône (`generate_module_icon.py`). Les fichiers produits sont versionnés dans `mod/` ; ne pas les éditer à la main. |
| [`docs/plans/`](docs/plans/) | Plans de conception et d'implémentation. |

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
