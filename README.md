# ProgressBar

Un petit jeu Android : une barre de progression à remplir par niveau, et chaque fois une autre façon de la remplir. Commencé en 2019 pour apprendre Kotlin.

100 niveaux, en 14 langues, sans compte, sans connexion et sans autorisation à accorder. Un niveau dont le capteur manque sur le téléphone est sauté.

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

## Styles

Le joueur choisit entre trois styles (`Look.kt`) dans les réglages. Ne jamais écrire une couleur en dur : prendre `?attr/fill`, `?attr/ink`, `?attr/ground`…, que chaque style et chaque niveau peignent à leur façon (`values/styles.xml`).

La police est [Inter](https://github.com/rsms/inter), sous licence SIL Open Font License 1.1. Elle n'a pas toutes les lettres : les langues concernées prennent celle du téléphone (`values-*/styles.xml`).

## Fiches des magasins

- `store/<langue>/` pour le Play Store, `store/appstore/<langue>/` pour l'App Store, avec les notes pour l'examinateur d'Apple.
- `python3 store/source/make.py` redessine les images des deux magasins à partir de vrais écrans des jeux (il faut Google Chrome).
- `python3 store/source/check.py` vérifie les limites de longueur et la taille des images.
- `PRIVACY.md` et `SUPPORT.md` servent d'adresses de confidentialité et d'assistance.

## Succès Google Play Games

Le jeu compte les succès sur le téléphone (`Achievements.kt`). La bibliothèque de Google ne démarre que si le joueur touche la carte du menu ou de l'écran de fin, ou l'interrupteur des réglages (`GooglePlayGames.kt`) : son démarrage automatique est retiré du manifeste. Une erreur, c'est `shake()`, que `fail()` appelle si la barre n'est pas vide. Import dans la Play Console et données collectées : [store/succes](store/succes/README.md).

## Ajouter un niveau

1. Une classe `LevelN` dans `levels/`, qui étend `Level`, `SensorLevel` ou `SwipeLevel`. `filled` remplit la barre, 100 fait gagner, `fail()` la vide en la secouant.
2. Ce qui va sous la barre : un layout (`controls`) ou un symbole (`sign`). Le reste de l'écran est commun à tous les niveaux.
3. Sa ligne dans `AndroidManifest.xml`, son nom à la fin de `LEVELS` et, s'il en faut, ses capteurs dans `NEEDED_SENSORS`.
4. Son indice à la fin de `hints`, dans chaque langue (`values*/strings.xml` ; l'anglais est la langue par défaut).

Un bon niveau se comprend en essayant, se gagne en moins de dix secondes une fois compris, et ne ressemble à aucun autre.
