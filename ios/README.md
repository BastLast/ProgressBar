# ProgressBar pour iPhone et iPad

La même idée que le jeu Android, écrite pour iOS : Swift, UIKit, aucune dépendance. iOS 15 au moins, paysage seulement. Aucune autorisation demandée, aucune donnée collectée (`PrivacyInfo.xcprivacy`).

## Compiler et tester

Ouvrir `ProgressBar.xcodeproj`, ou :

```bash
ios/scripts/check.sh
```

compile la version de l'App Store sans la signer. Les tests :

```bash
xcodebuild test -project ios/ProgressBar.xcodeproj -scheme ProgressBar -destination 'platform=iOS Simulator,name=iPhone 17'
```

- `ProgressBarTests` : la sauvegarde, les jetons, l'ordre, puis **les 60 niveaux joués** sur trois tailles d'écran, en quelques secondes, avec leur propre horloge et un téléphone simulé.
- `ProgressBarUITests` : de vrais gestes sur une partie des niveaux. Ceux à capteurs passent par `FakeSensors`, qui n'existe qu'en Debug (`-gesture shake`…).

`Debug.swift` donne les autres arguments de lancement : ouvrir un niveau, un style, ou dessiner toutes les captures dans un dossier (`-shots`).

## Comment c'est fait

- `Screen` : chaque écran est dessiné sur une toile d'au moins 760 × 400, agrandie à la taille de l'appareil. Utiliser `W`, `H`, `barY`, `below`, jamais la taille de l'écran.
- `Level` : la barre, les indices, « Passer », la question « Hé, ça coince ? ». Un niveau remplit `build()` et `tick()`.
- `Paint` : ne jamais écrire une couleur en dur, prendre celles du style.
- `Sensors` : tout ce que le jeu sent de l'appareil.
- `Progress` : la sauvegarde, par numéro de naissance. Le compte des jetons se déduit : 1, plus 1 avec le code, moins ceux qui sont prêtés.

## Textes

```bash
python3 ios/scripts/strings.py -v
```

convertit les `strings.xml` et `hints.xml` d'Android, à relancer quand ils changent. `scripts/texts.json` contient les textes propres à l'iPhone, en anglais et en français : ajouter les autres langues à côté. Un texte sans traduction reste en anglais.

## Avant de publier

`AppStoreID` dans `Info.plist` est vide : tant qu'il l'est, le bouton « Noter le jeu » de l'écran de fin est caché.

## Les niveaux, comparés à Android

Même ordre et mêmes numéros de naissance que `LEVELS`, sauf deux niveaux remplacés.

| Place | Naissance | Sur iPhone |
|---|---|---|
| 39 | 30 Décollage | **remplacé par le 73, Exprès** : rien ne permet de lire le mode avion |
| 57 | 69 La lampe | **remplacé par le 90, Le tour du monde** : lire la lampe passe par l'appareil photo, donc par une autorisation |
| 6 | 6 Le noir | le capteur de lumière est interdit aux jeux : il faut passer le téléphone en **mode sombre** (ou en sortir) |
| 14 | 17 Volume | arriver au volume maximum gagne : au-delà, iOS ne signale plus les appuis |
| 28 | 42 La barre cachée | la barre d'état n'existe pas en paysage : c'est **celle du jeu** qui descend du bord supérieur |
| 29 | 21 La main au-dessus | capteur de proximité, **ou** la main qui balaie l'écran |
| 34 | 33 Demi-tour | pas de bouton retour : le geste de retour, **depuis le bord gauche** |
| 46 | 54 La bille et le trou | Dynamic Island ou encoche ; ailleurs, un objectif dessiné |
| 51 | 35 Morse | sans vibreur (iPad), le bouton clignote ; ailleurs aussi, une fois l'indice demandé |
| 52 | 36 Apesanteur | se gagne **sans lâcher** le téléphone, en le baissant d'un coup : l'App Store refuse les jeux qui le font lancer |
| 58 | 61 Allô ? | proximité, **ou** le téléphone tenu redressé et tourné, comme à l'oreille |

La proximité ne sert jamais seule : un iPad n'en a pas, et des développeurs signalent qu'iOS l'éteint en paysage.

Tout se joue sur un iPad sans vibreur ni proximité. Un niveau n'est sauté, sans jeton, que sur un appareil sans capteur de mouvement ou sans boussole : un Mac, par exemple.
