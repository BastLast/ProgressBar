# Les succès Google Play Games

> Les conditions des six succès cachés sont dans `Achievements.kt`, `Hard.kt` et les niveaux 20, 43 et 97. Les seuils du mode HARDCORE sont dans `Hardcore.kt` et `Hardcore.swift` : les textes des succès les disent aussi.

Le jeu de F-Droid montre les mêmes succès dans un écran à lui, sans Google : après tout changement ici, `python3 store/fdroid/make.py`.

`python3 store/succes/make.py` refait les trois CSV, les 38 icônes et `succes.zip`. Les textes sont dans `textes/`, ceux de l’atelier dans `atelier/` et ceux du mode HARDCORE dans `hardcore/`, une langue par fichier, un succès par ligne, dans l'ordre de `GAME`, de `WORKSHOP` et de `HARDCORE`. Pas de virgule : Google la refuse. Pas de guillemet droit non plus, par prudence.

## Dans la Play Console

1. Services de jeux Play → Configuration : ajouter les 13 traductions (de-DE, es-ES, fr-FR, id, it-IT, ja-JP, ko-KR, nl-NL, pl-PL, pt-BR, ru-RU, tr-TR, zh-CN), langue par défaut en-US. Google demande de les ajouter avant l'import.
2. Succès → Importer des succès → `succes.zip`. La documentation de Google écrit le nom du troisième fichier de deux façons ; si la console le refuse, `python3 store/succes/make.py --csv --help-page` refait le zip avec l'autre.
3. Vérifier 38 succès, 995 points sur 1 000, 6 cachés, 9 progressifs. **Après publication**, un succès ne se supprime plus et ne change plus de type ni de visibilité.
4. « Obtenir les ressources » : recopier les 38 identifiants dans `app/src/play/res/values/games-ids.xml`. Un identifiant vide n'est pas envoyé : c'est le cas des 11 succès de l'atelier et des 8 du mode HARDCORE tant qu'ils ne sont pas créés dans la console.
5. Vérifier que l'identifiant Android porte l'empreinte SHA-1 de la clé de **signature d'application** de Google Play, et ajouter les testeurs.
6. Publier le projet Play Games, puis la version.

## Ce que Google collecte une fois l'interrupteur allumé

D'après [sa page](https://developer.android.com/games/pgs/data-collection), en transit chiffré (HTTPS). Rien tant qu'il est éteint : la bibliothèque ne démarre pas. L'autorisation d'aller sur Internet ne sert, elle, qu'à partager et recevoir des niveaux, à la demande du joueur.

| Google dit | Case proposée dans « Sécurité des données » | Pourquoi |
|---|---|---|
| profil de jeu : pseudo, avatar | Informations personnelles → ID utilisateur (et Nom, si le pseudo compte comme tel) | fonctionnement de l'app, gestion du compte |
| succès obtenus, étapes, activité de jeu | Activité dans l'application → Actions dans l'application | fonctionnement de l'app |
| statistiques d'usage | Activité dans l'application → Interactions avec l'app | analyse |
| diagnostics | Infos et performances de l'app → Diagnostics | analyse |

Collecte **facultative** (le joueur l'allume). Suppression : par le joueur, dans son profil Play Jeux ou son compte Google. Google ne donne pas la correspondance avec les cases du formulaire : cette colonne est une proposition à relire. Les succès peuvent être visibles d'autres joueurs, selon le réglage de son profil.

À corriger aussi : la fiche du Play Store (« sans compte, sans connexion et sans collecte de données »), dans les 14 langues, et la politique de confidentialité.
