# Arck Training

*[English version](README.md)*

*Version 1.1.1, pour X4: Foundations 9.00 ou plus récent*

**Arck Training** ajoute un nouveau module de station, où l'un de vos employés
expérimentés peut en former jusqu'à dix autres. Choisissez un professeur, envoyez
des étudiants, fixez la durée de la session, et récupérez de meilleurs
pilotes, ingénieurs, soldats et gestionnaires.

- **Un nouveau module de station**, débloqué par une recherche à votre QG, c'est 
  un module de type "welfare", un seul maximum par station.
- **Un professeur et jusqu'à dix étudiants** (par défaut) par station, affectés
  avec les menus habituels du jeu.
- **Des sessions de formation payantes**, de 30 minutes à 24 heures (par
  défaut), lancées depuis l'onglet Équipage de la station.
- **Quatre compétences enseignées** : pilotage, ingénierie, abordage et
  gestion. Le moral progresse lui aussi.
- **Une limite pour préserver l'équilibre** : un étudiant ne dépasse jamais
  son professeur, vos meilleurs éléments sont donc précieux.
- **Disponible dans les 16 langues du jeu.** Aucun DLC ni autre mod requis.
- **Deux réglages facultatifs**, si vous utilisez aussi *Mod Support APIs* de
  SirNukes.

## Pourquoi ce mod ?

Ce mod permet de former rapidement son personnel, sans retirer son intérêt à
la formation par la terraformation : celle-ci permet de former en masse, et
sans avoir déjà un membre du personnel qualifié.

Il existe d'autres approches pour former rapidement du personnel, comme les
mods qui permettent d'acheter des séminaires de formation auprès des
marchands en station. Arck Training n'est qu'une autre approche, que je
trouve fidèle à la façon dont fonctionne l'univers de X4.

---

# Guide de l'utilisateur

## Démarrage rapide

1. Recherchez **Module de formation** à votre QG.
2. Construisez le **Module de formation** sur l'une de vos stations
   (catégorie *Modules de bien-être*).
3. Affectez un **professeur** et des **étudiants** à cette station.
4. Sélectionnez la station sur la carte, ouvrez l'onglet **Équipage**,
   choisissez une durée et cliquez sur **Lancer la session**.

## 1. Installation

1. Extrayez l'archive dans le dossier `extensions` du jeu. Vous devez obtenir
   `X4 Foundations\extensions\arck_training\content.xml`.
2. Lancez le jeu et vérifiez que **Arck Training** est activé dans le menu
   *Extensions*.

Pour une mise à jour, supprimez d'abord l'ancien dossier `arck_training`,
puis extrayez la nouvelle version.

Le mod peut être ajouté à une partie en cours. Vous devez avoir accès à la
recherche de votre QG pour débloquer le module.

## 2. Recherche

La recherche **Module de formation** dure 10 minutes et demande :

| Marchandise | Quantité |
|-------------|---------:|
| Composants électroniques avancés | 80 |
| Circuits intégrés | 60 |
| Ensemble de scanners | 40 |
| Trousses de médicaments | 500 |
| Ration de nourriture | 1 000 |
| Pièces de coque | 75 |

Cela représente environ 250 000 Cr au prix moyen. Une fois la recherche
terminée, vous recevez le plan du module.

## 3. Construire le module

Le module se trouve dans la catégorie **Modules de bien-être** du
planificateur de station. Il demande 75 Pièces de coque, 41 Photopiles et
21 Nanobots, et peut être construit sur toutes vos stations, QG compris.

Chaque station ne peut avoir qu'**un seul** module de formation : une fois
qu'il est placé, il est grisé dans la liste, et un plan qui en contient
plusieurs ne peut pas être validé. Pour former plus de monde, équipez
d'autres stations.

## 4. Affecter le professeur

1. Trouvez l'employé que vous voulez comme professeur et faites un clic droit
   sur son nom.
2. Choisissez **Travaillez ailleurs pour moi**, puis sélectionnez la station
   équipée.
3. Choisissez le poste **Professeur**.

Un professeur n'enseigne que ce qu'il sait : voir
[Bien choisir son professeur](#bien-choisir-son-professeur).

## 5. Affecter les étudiants

**En groupe, depuis un vaisseau :** utilisez le transfert d'équipage du jeu
entre le vaisseau et la station équipée. La colonne de la station s'intitule
**Étudiants**. L'équipage de service, les soldats et les membres sans
affectation peuvent tous devenir étudiants.

**Un par un :** faites un clic droit sur une personne, choisissez
**Travaillez ailleurs pour moi**, sélectionnez la station, puis
**Étudiants**.

Les trajets prennent du temps. Les personnes attendues sont grisées et
marquées *en route* jusqu'à leur arrivée, et seuls les étudiants **à bord**
participent à une session : attendez tout le monde avant de la lancer.

## 6. Lancer une session

Sélectionnez la station sur la carte et ouvrez l'onglet **Équipage** de son
panneau d'information. Le mod y ajoute ces sections :

- **Formation** : triez les étudiants et choisissez la compétence à afficher.
- **Professeur** et **Étudiants** : cliquez sur **+** pour voir toutes les
  compétences d'une personne. *max* signifie qu'un étudiant ne peut plus
  progresser dans la compétence affichée.
- **Session** : choisissez la durée, vérifiez le coût et cliquez sur **Lancer
  la session**. Pendant une session, cette section affiche le temps restant
  et les cycles effectués.

Pendant une session :

- le professeur et les étudiants sont **verrouillés** : impossible de les
  déplacer ou de les licencier, et personne ne peut les rejoindre ;
- vous êtes libre de faire autre chose, partout dans l'univers ;
- vous pouvez cliquer sur **Annuler la session** à tout moment. Les progrès
  déjà acquis sont conservés, mais **le coût n'est pas remboursé**.

Une notification vous signale la fin de la session.

### Coût

Toute la session est payée au lancement. Chaque cycle (30 minutes par
défaut) coûte **200 Cr pour le professeur** et **100 Cr par étudiant**.

Avec les réglages par défaut :

| Durée | 1 étudiant | 5 étudiants | 10 étudiants |
|-------|-----------:|------------:|-------------:|
| 30 minutes | 300 Cr | 700 Cr | 1 200 Cr |
| 2 heures | 1 200 Cr | 2 800 Cr | 4 800 Cr |
| 8 heures | 4 800 Cr | 11 200 Cr | 19 200 Cr |
| 24 heures | 14 400 Cr | 33 600 Cr | 57 600 Cr |

## 7. Comment les étudiants progressent

Les compétences se mesurent en points : 3 points font une étoile, avec un
maximum de 15 points (5 étoiles). À la fin de chaque cycle (30 minutes par
défaut) :

- **Compétences** : chaque étudiant a 50 % de chances de gagner 1 point dans
  une compétence, tirée au hasard parmi celles où il est **inférieur au
  professeur**.
- **Moral** : chaque étudiant, ainsi que le professeur, a 50 % de chances de
  gagner 1 point. Le moral n'est pas limité par le niveau du professeur.

En moyenne, avec les réglages par défaut, un étudiant gagne un point de compétence par heure, soit une
étoile toutes les trois heures. Les durées sont en temps de jeu : le SETA les
accélère.

### Bien choisir son professeur

- **Un spécialiste donne une formation ciblée.** Si le professeur n'est
  meilleur que l'étudiant qu'en pilotage, chaque point gagné va au pilotage.
- **Un profil polyvalent donne une formation large**, mais les points se
  répartissent entre quatre compétences : chacune monte plus lentement.
- **Les étudiants d'aujourd'hui sont les professeurs de demain**, une fois
  qu'ils ont rattrapé le leur.

## 8. Après la formation

Les étudiants restent sur la station jusqu'à ce que vous les déplaciez :

- **vers un vaisseau, en groupe** : utilisez de nouveau le transfert
  d'équipage. Chaque étudiant est proposé en équipage de service, en soldat
  et sans affectation : choisissez-le dans la ligne du rôle que vous voulez
  lui donner sur le vaisseau ;
- **vers tout autre poste**, comme capitaine ou gestionnaire de station : faites un
  clic droit sur son nom et choisissez **Travaillez ailleurs pour moi**.

## 9. Réglages (facultatif)

Si [Mod Support APIs](https://www.nexusmods.com/x4foundations/mods/503) de
SirNukes est installé, le menu des options du jeu contient une page **Extension
Options**, dont la section **Module de formation** propose deux réglages :

| Réglage | Défaut | Plage |
|---------|-------:|------:|
| Durée d'un cycle de formation | 30 min | 10 à 60 min |
| Nombre maximal d'étudiants par station | 10 | 1 à 30 |

- Une session compte de 1 à 48 cycles, sa durée suit donc le premier réglage :
  jusqu'à 8 heures avec des cycles de 10 minutes, jusqu'à 48 heures avec des
  cycles de 60 minutes.
- Le coût et les chances de progrès sont comptés **par cycle** : des cycles plus
  courts forment plus vite, pour le même prix par cycle.
- Une session en cours garde la durée de cycle fixée à son lancement.
- Si une station a déjà plus d'étudiants que le nouveau maximum, ils restent,
  mais personne ne peut les rejoindre.
- Les réglages sont communs à toutes vos sauvegardes.

Sans ce mod, Arck Training utilise les valeurs par défaut.

## Dépannage

**Le bouton « Lancer la session » est grisé.**
Passez la souris dessus pour en voir la raison : pas de professeur,
professeur encore en route, aucun étudiant à bord ou crédits insuffisants.

**L'option Professeur ou Étudiants n'apparaît pas.**
La station choisie n'a pas de module de formation, ou sa construction n'est
pas terminée.

**Je ne peux pas déplacer ou licencier quelqu'un.**
Cette personne participe à une session. Attendez-en la fin ou annulez-la.

**Un étudiant ne progresse plus.**
Il a atteint le niveau du professeur (*max*). Trouvez un meilleur professeur,
ou donnez un nouveau poste à l'étudiant.

**La session s'est arrêtée toute seule.**
Une session demande un professeur, au moins un étudiant à bord et un module
de formation en état de marche. Elle s'arrête si l'un d'eux manque à la fin
d'un cycle.

## Bon à savoir

- **Si la station est détruite**, son professeur, ses étudiants et la session
  sont perdus.
- **Compatibilité** : le mod ne remplace aucun fichier du jeu, mais il étend
  les menus d'équipage de la carte et le planificateur de station. Un autre mod qui modifie ces mêmes menus
  peut entrer en conflit avec lui.

## Désinstallation

Avant de retirer le mod d'une partie en cours :

1. Annulez toute session en cours, ou attendez sa fin.
2. Redonnez à chaque professeur et étudiant un poste classique du jeu (équipage
   d'un vaisseau, capitaine, gestionnaire...), et attendez qu'il n'y ait plus
   personne dans les sections **Professeur** et **Étudiants** de vos stations.
3. Retirez le module de formation de toutes vos stations, avec le
   planificateur de station, et attendez qu'il ait disparu.
4. Sauvegardez la partie et quittez le jeu.
5. Supprimez le dossier `extensions\arck_training`.

## Retours et traductions

Vos rapports de bogue et suggestions sont les bienvenus sur la page où vous
avez téléchargé le mod. Pour un bogue, décrivez ce que vous faisiez et
indiquez la version de votre jeu.

Les traductions autres que l'anglais et le français n'ont pas été relues par
des locuteurs natifs : les corrections sont les bienvenues.

## Crédits et licence

Créé par **Arckame**. Le travail propre au mod est publié sous licence BSD
2-Clause (voir `LICENSE`). Le modèle 3D et l'icône du module sont dérivés de
fichiers d'X4: Foundations, qui restent la propriété d'Egosoft.

Ce mod a été réalisé avec l'aide de **Claude Opus**, l'IA d'Anthropic.

*X4: Foundations* est une marque d'Egosoft. Ce mod n'est ni affilié à
Egosoft, ni approuvé par Egosoft.
