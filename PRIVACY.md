# Confidentialité / Privacy

[Français](#français) · [English](#english)

## Français

*ProgressBar pour Android, iPhone et iPad. Mise à jour : 30 décembre 2026.*

**Par défaut, ProgressBar ne collecte rien et n'envoie rien.** Pas de compte, pas de publicité, pas de mesure d'audience.

**Ce qui reste sur votre appareil.** Votre progression, vos jetons, votre style et le compte de vos succès. Le jeu lit les capteurs (mouvement, boussole, lumière, proximité, batterie…) pour savoir si un niveau est gagné, et n'en garde aucun relevé. Supprimer le jeu efface tout. Si vous avez activé la sauvegarde de votre appareil (Google ou iCloud), elle peut contenir ces données, comme pour vos autres applications.

**Les succès, si vous les activez.** Sur Google Play et l'App Store, ils sont facultatifs et éteints au départ. Une fois allumés :

- **Google Play Games** (Android) : Google reçoit vos succès et leur avancement, liés à votre profil de joueur (pseudo, avatar), ainsi que des statistiques d'usage et des diagnostics de son service. Voir [ce que Google collecte](https://developer.android.com/games/pgs/data-collection) et [ses règles de confidentialité](https://policies.google.com/privacy?hl=fr).
- **Game Center** (iPhone et iPad) : Apple reçoit vos succès et leur avancement, liés à votre compte Apple, ainsi que votre activité dans Game Center. Voir [Game Center et confidentialité](https://www.apple.com/legal/privacy/data/fr/game-center/).

Selon les réglages de votre profil, d'autres joueurs peuvent voir vos succès. Éteignez l'interrupteur dans les Réglages du jeu et plus rien n'est envoyé ; ce qui l'a déjà été se gère dans votre profil Google Play Games ou Game Center.

**Les niveaux que vous partagez.** Rien ne part tant que vous ne partagez pas un niveau ou ne tapez pas un code. Le jeu parle alors à `levels.bastlast.com`, hébergé par Cloudflare. Il y envoie le niveau (ses objets et ses règles, aucun texte libre), ou le code demandé ou signalé, sans nom ni identifiant. Pour limiter les abus, le serveur garde jusqu'à la fin de la journée (UTC) une empreinte de votre adresse IP, jamais l'adresse elle-même. Un niveau partagé reste en ligne jusqu'à ce que vous touchiez « Ne plus partager » ; ceux qui l'ont déjà reçu le gardent, et les sauvegardes de Cloudflare peuvent le contenir encore 7 jours.

**La version de F-Droid** ne contient rien de Google : ses succès restent sur l'appareil, dans un écran du jeu, et rien n'est jamais envoyé.

**Les magasins et les liens.** Google Play et l'App Store fournissent au développeur des statistiques globales et des rapports de plantage, selon les réglages de votre appareil. Les liens du jeu (Crownicles, noter le jeu) ouvrent un site ou un magasin, qui a ses propres règles.

**Une question ?** Ouvrez une [issue](https://github.com/BastLast/ProgressBar/issues). Elle est publique : n'y mettez rien de personnel.

## English

*ProgressBar for Android, iPhone and iPad. Last updated: 30 December 2026.*

**By default, ProgressBar collects nothing and sends nothing.** No account, no ads, no analytics.

**What stays on your device.** Your progress, your tokens, your style and the count of your achievements. The game reads the sensors (motion, compass, light, proximity, battery…) to know whether a level is won, and keeps no record of them. Deleting the game erases everything. If you turned on the backup of your device (Google or iCloud), it may contain this data, as it does for your other apps.

**Achievements, if you turn them on.** On Google Play and the App Store, they are optional and off to begin with. Once on:

- **Google Play Games** (Android): Google receives your achievements and how far along they are, linked to your player profile (nickname, avatar), along with usage statistics and diagnostics of its service. See [what Google collects](https://developer.android.com/games/pgs/data-collection) and [its privacy policy](https://policies.google.com/privacy?hl=en).
- **Game Center** (iPhone and iPad): Apple receives your achievements and how far along they are, linked to your Apple Account, along with your activity in Game Center. See [Game Center & Privacy](https://www.apple.com/legal/privacy/data/en/game-center/).

Depending on the settings of your profile, other players may see your achievements. Turn the switch off in the Settings of the game and nothing more is sent; what already was is managed in your Google Play Games or Game Center profile.

**The levels you share.** Nothing is sent until you share a level or type a code. The game then speaks to `levels.bastlast.com`, hosted by Cloudflare. It sends the level (its things and its rules, no free text), or the code asked for or reported, with no name and no identifier. To limit abuse, the server keeps a fingerprint of your IP address until the end of the day (UTC), never the address itself. A shared level stays online until you press “Stop sharing”; those who already received it keep it, and Cloudflare's backups may hold it for 7 more days.

**The version of F-Droid** holds nothing of Google: its achievements stay on the device, in a screen of the game, and nothing is ever sent.

**Stores and links.** Google Play and the App Store give the developer overall statistics and crash reports, depending on the settings of your device. The links in the game (Crownicles, rate the game) open a website or a store, which has its own rules.

**A question?** Open an [issue](https://github.com/BastLast/ProgressBar/issues). It is public: do not put anything personal in it.
