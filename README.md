# ProgressBar

Un petit jeu Android : une barre de progression à remplir par niveau, et chaque fois une autre façon de la remplir. Commencé en 2019 pour apprendre Kotlin.

36 niveaux, en français et en anglais, sans compte, sans connexion et sans autorisation à accorder. Un niveau dont le capteur manque sur le téléphone est sauté.

## Compiler

JDK 17 et le SDK Android 36 :

```bash
./gradlew assembleDebug
```

La version à publier (`./gradlew bundleRelease`) est signée avec la clé d'import si `~/.gradle/gradle.properties` contient `PROGRESSBAR_UPLOAD_STORE_FILE`, `PROGRESSBAR_UPLOAD_STORE_PASSWORD`, `PROGRESSBAR_UPLOAD_KEY_ALIAS` et `PROGRESSBAR_UPLOAD_KEY_PASSWORD`. La clé ne va jamais dans le dépôt.

## Tester

Les niveaux tactiles sont joués par `PlayTest`, sur un émulateur :

```bash
./gradlew connectedDebugAndroidTest
```

Ceux à capteurs par un script qui bouge l'émulateur (image « Google APIs ») :

```bash
./gradlew installDebug && scripts/play-sensors.sh emulator-5554
```

Au tout premier lancement, Android affiche une bulle « Plein écran » par-dessus le jeu : la valider avant de lancer les tests.

## Images de la fiche

`python3 store/source/make.py` redessine les images du Play Store à partir de vrais écrans du jeu (il faut Google Chrome).

## Ajouter un niveau

1. Une classe `LevelN` dans `levels/`, qui étend `Level`, `SensorLevel` ou `SwipeLevel`. `filled` remplit la barre, 100 fait gagner, `fail()` la vide en la secouant.
2. Ce qui va sous la barre : un layout (`controls`) ou un symbole (`sign`). Le reste de l'écran est commun à tous les niveaux.
3. Sa ligne dans `AndroidManifest.xml`, son nom à la fin de `LEVELS` et, s'il en faut, ses capteurs dans `NEEDED_SENSORS`.
4. Son indice, en français et en anglais, à la fin de `hints`.

Un bon niveau se comprend en essayant, se gagne en moins de dix secondes une fois compris, et ne ressemble à aucun autre.
