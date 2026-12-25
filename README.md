# ProgressBar

Un petit jeu Android : une barre de progression à remplir par niveau, et chaque fois une autre façon de la remplir. Commencé en 2019 pour apprendre Kotlin.

30 niveaux, en français et en anglais, sans compte, sans connexion et sans autorisation à accorder. Un niveau dont le capteur manque sur le téléphone est sauté.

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

## Ajouter un niveau

1. Une classe `LevelN` qui étend `Level` (ou `SensorLevel`) : `filled` remplit la barre, et 100 ouvre le niveau suivant.
2. Son écran `activity_levelN.xml` et sa ligne dans `AndroidManifest.xml`.
3. Son nom à la fin de `LEVELS`, et ses capteurs dans `NEEDED_SENSORS`.
