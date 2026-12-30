# Les sons

Tous fabriqués par `make.py`, à partir de sinusoïdes et de bruit : rien d'enregistré ni de téléchargé, aucun droit à demander. WAV mono, 16 bits, 44,1 kHz, moins de 550 Ko en tout, dont la moitié pour le ronron, seul à tourner en boucle.

```bash
python3 sound/make.py          # refait les sons, ce tableau et la copie d'Android (res/raw)
python3 sound/make.py --check  # mesure seulement les fichiers présents
```

Il faut `numpy`. Le script refuse un son trop fort, trop faible, décalé ou qui claque à un bout (à la jointure, pour une boucle). Les fichiers ont tous la même force à l'oreille (pondération A) : c'est le volume ci-dessous, de 0 à 1, qui les place les uns par rapport aux autres.

<!-- table -->
| Son | Quand | Volume | Durée | Crête |
| --- | --- | --- | --- | --- |
| `press` | Le doigt se pose sur un bouton d'un niveau | 0.35 | 50 ms | -3.2 dB |
| `step` | La barre avance ; plus elle est pleine, plus il est aigu | 0.5 | 160 ms | -10.5 dB |
| `win` | La barre est pleine | 0.7 | 530 ms | -11.6 dB |
| `fail` | La barre se vide ou se secoue : une erreur | 0.5 | 200 ms | -4.9 dB |
| `skip` | Un niveau est passé | 0.5 | 180 ms | -12.1 dB |
| `token` | Un jeton est gagné ou rendu | 0.6 | 240 ms | -13.4 dB |
| `achievement` | Un succès, ou la fin du jeu | 0.7 | 480 ms | -11.5 dB |
| `hint` | Un indice s'affiche | 0.45 | 200 ms | -13.1 dB |
| `menu` | Le doigt se pose sur un bouton, hors des niveaux | 0.35 | 60 ms | -8.6 dB |
| `level_38_knock` | 38 : le jeu toque à la porte, trois fois | 0.7 | 120 ms | -4.1 dB |
| `level_43_slice` | 43 : la barre est tranchée | 0.5 | 110 ms | -10.7 dB |
| `level_53_drop` | 53 : l'eau monte, à la place de `step`, à la même hauteur que lui | 0.4 | 100 ms | -11.1 dB |
| `level_60_net` | 60 : la balle passe dans le panier, à la place de `step` | 0.55 | 170 ms | -10.7 dB |
| `level_61_ring` | 61 : le téléphone sonne ; coupé dès que le capteur est couvert | 0.45 | 280 ms | -11.5 dB |
| `level_63_peel` | 63 : l'autocollant se décolle | 0.45 | 170 ms | -7.3 dB |
| `level_65_click` | 65 : la souris clique | 0.5 | 45 ms | -6.5 dB |
| `level_97_purr` | 97 : le chat ronronne sous la caresse, en boucle, de plus en plus fort | 0.6 | 2600 ms | -4.6 dB |
<!-- /table -->

## La montée

`step` est un do. On le joue plus vite, donc plus aigu, à mesure que la barre se remplit : do, ré, mi, fa, sol, la, si, puis `win` arrive sur le do du dessus. Le degré est `remplissage * 7 / 100` (division entière) et la vitesse de lecture 2^(demi-tons / 12), pour les demi-tons 0, 2, 4, 5, 7, 9, 11. La hauteur doit suivre la vitesse : sur Android `SoundPool` le fait, sur iPhone il faut `AVAudioUnitVarispeed` (et non `AVAudioPlayer.rate`, qui garde la hauteur).

- Un pas franc (5 points ou plus) joue toujours `step`. Un remplissage continu ne le joue qu'en changeant de degré, à 60 % du volume.
- Jamais deux `step` à moins de 90 ms. Une barre qui hésite autour d'un degré ne le répète pas : il faut qu'elle redescende d'un degré entier.
- Le 26 (la mélodie) joue `step` pour ses cases, une note par case : 0, 4, 7 et 12 demi-tons.

## Les règles

- Muet si le joueur a éteint « Son ». Le mode silencieux ne le coupe pas : il est pour les appels, et le jeu suit le volume du téléphone.
- Ne coupe ni ne baisse jamais la musique du joueur.
- Rien quand le jeu n'est plus à l'écran.
- Aucun niveau n'a besoin du son.

## Les niveaux à part

- 17 (volume) : `step` seulement après la bonne touche, rien avant ; le vrai volume ne bouge pas.
- 20 (ne rien faire) : silence, ni `step` ni `press` ; seulement `fail` et `win`.
- 35 (vibrations) : pas de `press`, et aucun son pendant le message, qui ne doit se sentir que dans la main.
- 38 (toquer) : pas de `step` ; le jeu n'écoute pas les coups pendant qu'un son sort du haut-parleur.
- 61 (répondre) : pas de `step` ; deux coups de sonnette, à 540 ms d'écart, toutes les 2,6 s ; la sonnerie se tait dès que le capteur est couvert, et `win` est joué au quart de son volume, le téléphone étant encore près de l'oreille.
- 97 (le chat) : `level_97_purr` tourne en boucle tant qu'il ronronne, 25 battements par seconde, un souffle qui sort puis un plus léger qui rentre. Il monte et retombe en douceur, et va de 45 à 100 % du volume à mesure des caresses. Il se tait quand le doigt s'en va, et quand le niveau n'est plus à l'écran.
