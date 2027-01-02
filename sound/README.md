# Les sons

Fabriqués par `make.py`, à partir de sinusoïdes et de bruit, sauf le ronron, qui est celui d'un vrai chat (voir [plus bas](#le-ronron)). WAV mono, 16 bits, 44,1 kHz (22,05 pour le ronron), moins de 1,6 Mo en tout.

```bash
python3 sound/make.py          # refait les sons, ce tableau et les copies d'Android et de l'iPhone
python3 sound/make.py --check  # mesure seulement les fichiers présents
```

Il faut `numpy`. Le script refuse un son trop fort, trop faible, décalé ou qui claque à un bout. Les fichiers fabriqués ont tous la même force à l'oreille (pondération A) : c'est le volume ci-dessous, de 0 à 1, qui les place les uns par rapport aux autres.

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
| `level_12_pop` | 12 : le bouchon saute | 0.6 | 240 ms | -6.2 dB |
| `level_13_whistle` | 13 : la bouilloire siffle | 0.4 | 850 ms | -16.1 dB |
| `level_15_drum` | 15 : le tambour ; 17 : les haut-parleurs de la radio | 0.6 | 200 ms | -3.3 dB |
| `level_15_cymbal` | 15 : la cymbale | 0.4 | 400 ms | -8.1 dB |
| `level_22_accordion` | 22 : l'accordéon, une note à chaque fois qu'il en sort une | 0.35 | 340 ms | -11.6 dB |
| `level_32_bell` | 32 : la cloche, quand on la frappe | 0.7 | 1300 ms | -8.5 dB |
| `level_37_horn` | 37 : la camionnette klaxonne | 0.4 | 420 ms | -8.8 dB |
| `level_52_parrot` | 52 : le perroquet dit le nombre | 0.45 | 600 ms | -9.2 dB |
| `level_58_cuckoo` | 58 : le coucou chante la bonne heure | 0.55 | 560 ms | -16.3 dB |
| `level_66_spark` | 66 : l'enseigne grésille | 0.3 | 150 ms | -4.2 dB |
| `level_78_bray` | 78 : la mule brait, quand on la touche ou qu'elle recule | 0.4 | 250 ms | -7.3 dB |
| `level_84_tune` | 84 : le naufragé sifflote | 0.3 | 420 ms | -17.5 dB |
| `level_8_trombone` | 8 : le trombone, tant qu'on tient sa coulisse ; plus elle est longue, plus il est grave, en boucle | 0.4 | 517 ms | -9.8 dB |
| `level_97_purr_sleepy` | 97 : le chat endormi ronronne sous la caresse, en boucle | 1 | 5654 ms | -2.5 dB |
| `level_97_purr_active` | 97 : il ronronne de plus belle avant de rouler sur le dos, en boucle | 0.7 | 8313 ms | -2.1 dB |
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
- Un objet qu'on voit faire du bruit s'entend, au moment où on le voit.

## Les niveaux à part

- 17 (volume) : `step` seulement après la bonne touche, rien avant ; le vrai volume ne bouge pas.
- 20 (ne rien faire) : silence, ni `step` ni `press` ; seulement `fail` et `win`.
- 35 (vibrations) : pas de `press`, et aucun son pendant le message, qui ne doit se sentir que dans la main.
- 38 (toquer) : pas de `step` ; le jeu n'écoute pas les coups pendant qu'un son sort du haut-parleur.
- 61 (répondre) : pas de `step` ; deux coups de sonnette, à 540 ms d'écart, toutes les 2,6 s ; la sonnerie se tait dès que le capteur est couvert, et `win` est joué au quart de son volume, le téléphone étant encore près de l'oreille.
- 97 (le chat) : `level_97_purr_sleepy` tourne en boucle dès la première caresse, puis `level_97_purr_active` prend sa place en fondu, juste avant que le chat roule sur le dos. Le volume va de 70 à 100 % à mesure des caresses. Il se tait en douceur quand le doigt s'en va, et tout de suite quand le niveau n'est plus à l'écran.

## Le ronron

Les deux fichiers `level_97_purr_*` sont les seuls qui ne sont pas du jeu : `cat_purrsleepy_loop.wav` et `cat_purractive_loop.wav`, de [Cat purr & meow](https://opengameart.org/content/cat-purr-meow) sur OpenGameArt, dans le domaine public ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)). Seul changement : 22,05 kHz au lieu de 44,1, pour en réduire le poids de moitié ; il n'y a rien à entendre au-dessus. `make.py` les vérifie et les copie, sans y toucher.
