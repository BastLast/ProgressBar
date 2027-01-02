# Confidentialité / Privacy

[Français](#français) · [English](#english)

## Français

*ProgressBar pour Android, iPhone et iPad. Mise à jour : 2 janvier 2027.*

**Par défaut, ProgressBar ne collecte rien et n'envoie rien.** Pas de compte, pas de publicité, pas de mesure d'audience.

**Ce qui reste sur votre appareil.** Votre progression, vos jetons, votre style, le compte de vos succès, vos records et les niveaux que vous fabriquez ou recevez. Le jeu lit les capteurs (mouvement, boussole, lumière, proximité, batterie…) pour savoir si un niveau est gagné, et n'en garde aucun relevé. Supprimer le jeu efface tout. Si vous avez activé la sauvegarde de votre appareil (Google ou iCloud), elle peut contenir ces données, comme pour vos autres applications.

**Les succès et les classements, si vous les activez.** Sur Google Play et l'App Store, ils sont facultatifs et éteints au départ. Une fois allumés :

- **Google Play Games** (Android) : Google reçoit vos succès, leur avancement et vos résultats classés (speedrun, mode HARDCORE), liés à votre profil de joueur (pseudo, avatar), ainsi que des statistiques d'usage et des diagnostics de son service. Voir [ce que Google collecte](https://developer.android.com/games/pgs/data-collection) et [ses règles de confidentialité](https://policies.google.com/privacy?hl=fr).
- **Game Center** (iPhone et iPad) : Apple reçoit vos succès, leur avancement et vos résultats classés (speedrun, mode HARDCORE), liés à votre compte Apple, ainsi que votre activité dans Game Center. Voir [Game Center et confidentialité](https://www.apple.com/legal/privacy/data/fr/game-center/).

Selon les réglages de votre profil, d'autres joueurs peuvent voir vos succès et vos résultats. Éteignez l'interrupteur dans les Réglages du jeu et plus rien n'est envoyé ; ce qui l'a déjà été se gère dans votre profil Google Play Games ou Game Center.

**Les niveaux que vous partagez.** Rien ne part tant que vous ne partagez pas un niveau ou ne tapez pas le code d'un niveau. Le jeu parle alors à `levels.bastlast.com`, un petit serveur de l'auteur, hébergé par Cloudflare.

- **Ce qui part :** le niveau ou la chaîne (les objets, les règles et des mots pris dans une liste, aucun texte libre), ou le code que vous tapez, signalez ou retirez. Ni nom, ni compte, ni identifiant de votre appareil.
- **Ce que le serveur garde :** le niveau, son code, le jour de l'envoi, le nombre de signalements et l'empreinte de la clé qui permet de le retirer. Toute personne qui a le code peut recevoir le niveau.
- **Votre adresse IP :** elle n'est jamais enregistrée par ce serveur. Pour limiter les abus, il en garde une empreinte, avec le nombre d'envois et les niveaux signalés du jour ; le tout est effacé la nuit suivante, peu après minuit (UTC). Cloudflare, comme tout hébergeur, voit passer cette adresse : voir [ses règles de confidentialité](https://www.cloudflare.com/fr-fr/privacypolicy/).
- **Retirer un niveau :** touchez « Ne plus partager », et il est effacé du serveur. Il peut encore être reçu pendant 5 minutes, et les sauvegardes le gardent 7 jours. Ceux qui l'ont déjà reçu le gardent. Il reste au serveur le code, le jour, le nombre de signalements et l'empreinte de la clé, pour ne jamais redonner ce code ; si le niveau avait été masqué, une empreinte du niveau aussi. La clé n'existe que sur votre appareil : ne plus partager un niveau se fait avant de le supprimer, ou de supprimer le jeu.
- **Signaler un niveau :** au bout de trois signalements, il est masqué, et l'auteur du jeu peut le regarder.

**La version de F-Droid** ne contient rien de Google : ses succès restent sur l'appareil, dans un écran du jeu, et rien n'est jamais envoyé.

**Les magasins et les liens.** Google Play et l'App Store fournissent au développeur des statistiques globales et des rapports de plantage, selon les réglages de votre appareil. Les liens du jeu (Crownicles, noter le jeu) ouvrent un site ou un magasin, qui a ses propres règles.

**Une question ?** Ouvrez une [issue](https://github.com/BastLast/ProgressBar/issues). Elle est publique : n'y mettez rien de personnel.

## English

*ProgressBar for Android, iPhone and iPad. Last updated: 2 January 2027.*

**By default, ProgressBar collects nothing and sends nothing.** No account, no ads, no analytics.

**What stays on your device.** Your progress, your tokens, your style, the count of your achievements, your records and the levels you make or receive. The game reads the sensors (motion, compass, light, proximity, battery…) to know whether a level is won, and keeps no record of them. Deleting the game erases everything. If you turned on the backup of your device (Google or iCloud), it may contain this data, as it does for your other apps.

**Achievements and rankings, if you turn them on.** On Google Play and the App Store, they are optional and off to begin with. Once on:

- **Google Play Games** (Android): Google receives your achievements, how far along they are and your ranked results (speedrun, HARDCORE mode), linked to your player profile (nickname, avatar), along with usage statistics and diagnostics of its service. See [what Google collects](https://developer.android.com/games/pgs/data-collection) and [its privacy policy](https://policies.google.com/privacy?hl=en).
- **Game Center** (iPhone and iPad): Apple receives your achievements, how far along they are and your ranked results (speedrun, HARDCORE mode), linked to your Apple Account, along with your activity in Game Center. See [Game Center & Privacy](https://www.apple.com/legal/privacy/data/en/game-center/).

Depending on the settings of your profile, other players may see your achievements and results. Turn the switch off in the Settings of the game and nothing more is sent; what already was is managed in your Google Play Games or Game Center profile.

**The levels you share.** Nothing is sent until you share a level or type the code of one. The game then speaks to `levels.bastlast.com`, a small server of the author's, hosted by Cloudflare.

- **What is sent:** the level or the chain (its things, its rules and words taken from a list, no free text), or the code you type, report or take back. No name, no account, no identifier of your device.
- **What the server keeps:** the level, its code, the day it was sent, how many times it was reported, and a fingerprint of the key that takes it back. Anyone who has the code can receive the level.
- **Your IP address:** this server never writes it down. To limit abuse, it keeps a fingerprint of it, with how many levels were sent and which were reported that day; all of it is erased the following night, shortly after midnight (UTC). Cloudflare, like any host, sees this address go by: see [its privacy policy](https://www.cloudflare.com/privacypolicy/).
- **Taking a level back:** press “Stop sharing” and it is erased from the server. It may still be received for 5 minutes, and backups hold it for 7 days. Those who already received it keep it. The server is left with the code, the day, the number of reports and the fingerprint of the key, so that this code is never given again; and, if the level had been hidden, a fingerprint of the level. The key is only on your device: stop sharing a level before you delete it, or the game.
- **Reporting a level:** after three reports it is hidden, and the author of the game may look at it.

**The version of F-Droid** holds nothing of Google: its achievements stay on the device, in a screen of the game, and nothing is ever sent.

**Stores and links.** Google Play and the App Store give the developer overall statistics and crash reports, depending on the settings of your device. The links in the game (Crownicles, rate the game) open a website or a store, which has its own rules.

**A question?** Open an [issue](https://github.com/BastLast/ProgressBar/issues). It is public: do not put anything personal in it.
