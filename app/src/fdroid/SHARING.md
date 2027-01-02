# Partager des niveaux depuis le jeu de F-Droid

Le jeu de F-Droid n'a pas la permission d'internet, et ne doit pas l'avoir (`scripts/check-fdroid.sh` le vérifie). Il passe donc par le navigateur : une page du serveur des niveaux fait la demande à sa place, puis rouvre le jeu avec la réponse.

**La page n'existe pas encore.** Le côté du jeu est écrit : `TheMail.kt`, `workshop/Answer.kt`. Une fois la page en ligne, mettre `levels_page` à `true` dans `res/values/levels_page.xml` : c'est le seul endroit à changer. D'ici là, le jeu ne parle de codes nulle part, et le manifeste n'ouvre rien.

## L'adresse

`https://levels.bastlast.com/jeu`, sur le même domaine que l'API : la page l'appelle sans CORS. Tout ce que le jeu passe est après le `#`, que le navigateur n'envoie à personne. La page ne doit rien mettre de ce fragment dans une adresse, un journal ou un stockage, et l'effacer de la barre d'adresse une fois lu (`history.replaceState`).

## Ce que le jeu passe

`#v=1&do=QUOI&ask=UUID&…`, sans encodage d'URL : aucune valeur n'en a besoin.

| `do` | Le reste | Ce que la page demande à l'API |
| --- | --- | --- |
| `share` | `level=` le corps à poster, compressé | `POST /levels` |
| `get` | `code=K7QM2X` | `GET /levels/K7QM2X` |
| `report` | `code=K7QM2X` | `POST /levels/K7QM2X/report` |
| `takeback` | `codes=AAAAAA:CLÉ,BBBBBB:CLÉ` | `DELETE /levels/CODE` avec `Authorization: Bearer CLÉ`, pour chacun |

- `v` : la version de ce protocole. Une autre que `1` : dire de mettre le jeu à jour.
- `ask` : à rendre tel quel. Le jeu n'écoute que la réponse à sa dernière demande, une seule fois.
- « Compressé » : le texte en UTF-8, passé par DEFLATE brut (`deflate-raw` de `CompressionStream`), puis en base64 pour URL (`-` et `_`) sans `=`.

## Ce que la page fait

1. Dire en une phrase, dans la langue du navigateur, ce qui va se passer, avec **un seul bouton**. Rien ne part avant : n'importe quel site peut ouvrir cette adresse. Le bouton sert aussi au navigateur, qui refuse souvent d'ouvrir une application sans un geste.
2. Faire la demande. Rien d'autre que les quatre lignes du tableau : ni une autre route, ni un autre domaine.
3. Rouvrir le jeu, et laisser un bouton « Revenir au jeu » avec la même adresse si le navigateur a refusé.

Ni cookie, ni mesure d'audience, ni ressource d'un autre domaine : `Content-Security-Policy: default-src 'none'; script-src 'self'; style-src 'self'; connect-src 'self'`, et `Referrer-Policy: no-referrer`.

## Comment elle revient

`progressbar-levels://answer#ask=UUID&status=201&body=…`

- `ask` : celui de la demande.
- `status` : celui de la réponse de l'API, telle quelle. Si le serveur est injoignable, `status=0` : le jeu dira de réessayer.
- `body` : le corps de la réponse, compressé comme plus haut. Peut manquer s'il est vide ou en cas d'erreur.
- Pour `takeback`, une réponse pour toutes : 404 et 410 comptent comme réussis ; `status=200` si tous le sont, sinon celui du premier échec.

Le filtre est dans `AndroidManifest.xml` : `VIEW`, `BROWSABLE`, schéma `progressbar-levels`. Le jeu vérifie le niveau reçu comme s'il venait d'un inconnu (`Recipe.isSound`), et se limite à 1 Mo une fois décompressé. Il range la réponse où elle a été demandée, ou dans l'atelier si Android l'avait fermé entre-temps.

Le schéma n'est pas réservé au jeu : une autre application installée pourrait le prendre et lire la réponse, donc au pire la clé qui permet de retirer ce niveau. Un lien vérifié (`assetlinks.json`) l'éviterait, mais il dépend de la signature, et F-Droid signe avec la sienne.

## Essayer

Mettre `levels_page` à `true`, puis jouer le rôle de la page :

```sh
adb logcat -d | grep 'levels.bastlast.com/jeu'      # l'adresse ouverte, avec son `ask`
adb shell am start -a android.intent.action.VIEW -d "'progressbar-levels://answer#ask=UUID&status=404'"
```

Les tests du jeu (`MailTest`, dans `src/androidTestFdroid`) font l'aller et le retour sans la page.
