# ProgressBar pour iPhone et iPad

La même idée que le jeu Android, écrite pour iOS : Swift, UIKit, aucune dépendance. iOS 15 au moins, paysage seulement. Aucune autorisation demandée, aucun pistage (`PrivacyInfo.xcprivacy`). Rien n'est envoyé sans que le joueur le demande : voir `PRIVACY.md`.

## Compiler et tester

Ouvrir `ProgressBar.xcodeproj`, ou :

```bash
ios/scripts/check.sh
```

compile la version de l'App Store sans la signer. Les tests :

```bash
xcodebuild test -project ios/ProgressBar.xcodeproj -scheme ProgressBar -destination 'platform=iOS Simulator,name=iPhone 17'
```

- `ProgressBarTests` : la sauvegarde, les jetons, l'ordre, puis **les 100 niveaux joués** sur trois tailles d'écran, en quelques secondes, avec leur propre horloge et un téléphone simulé.
- `ProgressBarUITests` : de vrais gestes sur une partie des niveaux. Ceux à capteurs passent par `FakeSensors`, qui n'existe qu'en Debug (`-gesture shake`…).

`Debug.swift` donne les autres arguments de lancement : ouvrir un niveau, un style, ou dessiner toutes les captures dans un dossier (`-shots`).

## Comment c'est fait

- `Screen` : chaque écran est dessiné sur une toile d'au moins 760 × 400, agrandie à la taille de l'appareil et centrée dans la fenêtre. Utiliser `W`, `H`, `barY`, `below`, jamais la taille de l'écran.
- `Level` : la barre, les indices, « Passer », la question avant chaque indice (au bout de 60 secondes, comptées d’une visite à l’autre), « Hé, ça coince ? ». Un niveau remplit `build()` et `tick()`.
- `Paint` : ne jamais écrire une couleur en dur, prendre celles du style.
- `Sensors` : tout ce que le jeu sent de l'appareil.
- `Progress` : la sauvegarde, par identifiant de niveau (`id`), qui n’est pas le numéro affiché. Le compte des jetons se déduit : 1, plus 1 avec le code, moins ceux qui sont prêtés.

## Fenêtres et orientation

L'iPhone reste en paysage. Un iPad, depuis iPadOS 26, ne tient plus compte de `UIRequiresFullScreen` ([TN3192](https://developer.apple.com/documentation/technotes/tn3192-migrating-your-app-from-the-deprecated-uirequiresfullscreen-key)) et peut refuser le verrou d'orientation. Le jeu accepte donc toute fenêtre : debout, partagée ou réduite, il se dessine entier au milieu. Un test joue les 100 niveaux dans cinq fenêtres difficiles.

`Motion.up` suit l'écran tel qu'il est tourné. `Motion.held` garde les axes de l'ouverture du niveau : à prendre pour un niveau où l'on retourne ou redresse l'appareil, car la fenêtre peut tourner avec lui.

## Le mode HARDCORE

Les mêmes niveaux, en pire, pour le moins de barres cassées. Tout ce qui se règle à la main est dans `Hard/Hardcore.swift` (règles, couleurs, classement) ; sur Android, dans `Hardcore.kt` et `embers.xml`. `Hard` garde l’ascension, à part de la partie.

Un niveau a sa version dure dans son propre fichier : `hard(base, dur)` pour un nombre, `if isHard` pour une règle, `fall()` pour une faute, `fuse` pour la longueur de la mèche. Au-delà d’une quarantaine de lignes, une extension dans `Levels/Hard`. Les jouer : `ProgressBarTests/Hard`. Voir que le jeu de base n’a pas bougé : `python3 scripts/hard-check.py`.

Les versions de test ouvrent le mode tout de suite, et tous les niveaux à l’entraînement.

## Game Center

Les succès sont ceux d'Android (`store/succes`), avec les mêmes règles, dans `Achievements.swift`. Le jeu les compte seul, sur l'appareil. Game Center est éteint au départ, et proposé une seule fois : aux places 2 à 5 une fois un niveau gagné, ou dans le menu pour qui est plus loin. Rien d'Apple ne démarre avant que le joueur dise oui, touche la carte du menu ou l'interrupteur des Réglages. Tout ce qui est dû part alors, même ancien.

À créer dans App Store Connect, une fois Game Center activé pour l'identifiant du jeu :

- 38 succès (19 du jeu, 11 de l’atelier, 8 du mode HARDCORE), d'identifiant `com.bastlast.progressbar.` suivi du nom de l'icône Android, tirets remplacés par `_` : `com.bastlast.progressbar.first_drop`, `…a_handful`, etc. La liste exacte est l'énumération `Achievement`.
- Les noms, descriptions et points d'Android, sauf `full_to_the_brim` : 100 points au lieu de 150, le maximum d'Apple. Total : 945 sur 1 000.
- Cachés : `own_trap`, `close_call`, `cool_head`, `steady_hand`, `purr`, `in_good_company`.
- Une image de 1024 × 1024 par succès ; celles d'Android en font 512, à redessiner avec le même script.

## Textes

```bash
python3 ios/scripts/strings.py -v
```

convertit les textes d'Android (`strings.xml`, `hints.xml`, `tokens.xml`, `scenes.xml`), à relancer quand ils changent, et liste ce qui n'est pas traduit. `scripts/texts.json` contient les textes propres à l'iPhone, dans les 14 langues : il l'emporte sur Android.

## Son

Les fichiers de `Resources/Sounds` sont une copie de ceux de `sound/`, dont le README dit quand chacun s'entend et à quel volume. `Sounds.swift` les joue : au volume du téléphone, même avec le bouton silencieux, sans couper la musique du joueur, rien hors de l'écran. Un niveau qui doit se taire redéfinit `loudness(of:)`.

## Les niveaux, comparés à Android

Même ordre et mêmes identifiants que `Levels.kt`, sauf deux niveaux remplacés et deux qui échangent leurs places. Qui avait fini les 60 premiers n’a rien perdu : « Jouer » mène au premier niveau pas encore gagné, donc aux nouveaux, dans l’ordre.

| Place affichée | Identifiant | Sur iPhone |
|---|---|---|
| 46 | 30 Décollage | **remplacé par le 102, La palissade** : rien ne permet de lire le mode avion |
| 76 | 69 La lampe | **remplacé par le 101, Les billes en miroir** : lire la lampe passe par l'appareil photo, donc par une autorisation |
| 7 | 91 Le lacet | échange de place avec le 6 : un joueur a trouvé le mode sombre bien trop obscur à cet endroit |
| 41 | 6 Le noir | le capteur de lumière est interdit aux jeux : il faut passer le téléphone en **mode sombre** (ou en sortir) |
| 14 | 17 Volume | arriver au volume maximum gagne : au-delà, iOS ne signale plus les appuis |
| 31 | 42 La barre cachée | la barre d'état n'existe pas en paysage : c'est **celle du jeu** qui descend du bord supérieur |
| 32 | 21 La main au-dessus | **la main posée contre celle du passager**, à travers la vitre : iOS laisse le capteur de proximité endormi quand le jeu est couché (essayé sur un iPhone) |
| 39 | 33 Demi-tour | pas de bouton retour : le geste de retour, **depuis le bord gauche** ; aucune flèche pour sortir, et le menu si l'on quitte le jeu puis revient |
| 56 | 54 La bille et le trou | Dynamic Island ou encoche ; ailleurs, un objectif dessiné |
| 62 | 36 Apesanteur | se gagne **sans lâcher** le téléphone, en le baissant d'un coup : l'App Store refuse les jeux qui le font lancer |
| 64 | 35 Morse | sans vibreur (iPad), le bouton clignote ; ailleurs aussi, comme sur Android, une fois l'indice demandé |
| 77 | 61 Allô ? | proximité, **ou** le téléphone tenu redressé et tourné, comme à l'oreille |
| 84 | 83 Sur l'icône | une action rapide de l'icône, posée à l'ouverture du niveau et retirée à la victoire ; sauté sur un Mac |
| 99 | 99 99 % | revenir au menu **ou** quitter le jeu ; un appel ou un coup d'œil aux notifications ne compte pas |
| 100 | 100 Cent | sans capteur de mouvement, le volume et le redressement deviennent des boutons |

Les numéros 101 et 102 n'existent que sur iPhone : ne pas les donner à un niveau d'Android.

La proximité ne sert jamais seule : un iPad n'en a pas, et des développeurs signalent qu'iOS l'éteint en paysage.

Tout se joue sur un iPad sans vibreur ni proximité. Un niveau n'est sauté, sans jeton, que sur un appareil sans capteur de mouvement ou sans boussole : un Mac, par exemple.
