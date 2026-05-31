# Assets visuels

Assets generes pour integration Godot.

## Fonds

- `assets/images/backgrounds/main_menu_background.png` : fond menu principal sans texte ni boutons.
- `assets/images/backgrounds/saloon_a_background.png` : fond Saloon A sans UI.
- `assets/images/backgrounds/saloon_a_no_chairs_background.png` : variante Saloon A sans chaises autour de la table, prevue pour tester les personnages assis avec chaise integree.
- `assets/images/backgrounds/saloon_a_no_chairs_decorated_background.png` : variante Saloon A sans chaises avec petits accessoires de table, memes dimensions et meme cadrage que le fond sans chaises.
- `assets/images/backgrounds/saloon_b_background.png` : fond Saloon B sans UI.
- `assets/images/backgrounds/saloon_b_no_chairs_background.png` : variante Saloon B sans chaises autour de la table, prevue pour tester les personnages assis avec chaise integree.
- `assets/images/backgrounds/outside_duel_background.png` : fond Dehors pour le duel 1v1 sans UI.

## Couches de profondeur Saloon A

- `assets/images/backgrounds/layers/saloon_a_depth_background.png` : fond arriere pour test de rendu en couches.
- `assets/images/backgrounds/layers/saloon_a_table_foreground_overlay.png` : couche PNG transparente contenant la partie de table qui doit passer devant les jambes.
- `assets/images/backgrounds/layers/saloon_a_table_foreground_preview.png` : preview jaune de la zone d'occlusion.
- `assets/images/backgrounds/layers/saloon_a_table_foreground_on_dark.png` : couche foreground affichee sur fond sombre pour inspection.
- `assets/images/backgrounds/layers/saloon_a_table_full_foreground_overlay.png` : couche PNG transparente contenant toute la table visible, prevue pour masquer completement les jambes des personnages places derriere la table.
- `assets/images/backgrounds/layers/saloon_a_table_full_foreground_preview.png` : preview jaune de toute la table visible.
- `assets/images/backgrounds/layers/saloon_a_table_full_foreground_on_dark.png` : couche table complete affichee sur fond sombre pour inspection.

## Couches de profondeur Saloon B

- `assets/images/backgrounds/layers/saloon_b_depth_background.png` : fond arriere pour test de rendu en couches.
- `assets/images/backgrounds/layers/saloon_b_table_foreground_overlay.png` : couche PNG transparente contenant la partie de table qui doit passer devant les jambes.
- `assets/images/backgrounds/layers/saloon_b_table_foreground_preview.png` : preview jaune de la zone d'occlusion.
- `assets/images/backgrounds/layers/saloon_b_table_foreground_on_dark.png` : couche foreground affichee sur fond sombre pour inspection.

## Personnages

- `assets/images/characters/ada_graves.png`
- `assets/images/characters/elias_reed.png`
- `assets/images/characters/silas_crow.png`
- `assets/images/characters/victor_knox.png`
- `assets/images/characters/noah_bell.png`
- `assets/images/characters/milo_vance.png`
- `assets/images/characters/iris_vale.png`
- `assets/images/characters/tom_hale.png`
- `assets/images/characters/livia_hart.png`
- `assets/images/characters/sam_flint.png`

## Poses / spritesheets test

- `assets/images/characters/poses/thomas_hale_pose_sheet_chromakey.png` : planche 7 poses Thomas Hale sur fond vert.
- `assets/images/characters/poses/thomas_hale_pose_sheet_transparent.png` : version avec fond retire automatiquement.
- `assets/images/characters/poses/duel/thomas_hale_duel_idle_pair_chromakey.png` : planche test duel gauche/droite sur fond vert.
- `assets/images/characters/poses/duel/thomas_hale_duel_idle_pair_transparent.png` : planche test duel gauche/droite transparente.
- `assets/images/characters/poses/duel/thomas_hale_duel_idle_left_facing_right.png` : pose duel cote gauche, regarde vers la droite.
- `assets/images/characters/poses/duel/thomas_hale_duel_idle_right_facing_left.png` : pose duel cote droit, regarde vers la gauche.

## Poses completes personnages

Assets generes pour les 10 personnages, avec 8 poses chacun :

- `seat_1` : assis cote bas gauche, oriente vers la table.
- `seat_2` : assis cote bas droit, oriente vers la table.
- `seat_3` : assis cote droit / fond, regarde vers la gauche.
- `seat_4` : assis au fond, regarde vers la table centrale.
- `seat_5` : assis cote gauche / fond, regarde vers la droite.
- `seat_6` : assis premier plan, dos ou trois-quarts vers la table.
- `duel_left` : duel cote gauche, regarde vers la droite.
- `duel_right` : duel cote droit, regarde vers la gauche.

Dossiers :

- `assets/images/characters/poses/full_set/sheets/` : planches sources avec fond vert.
- `assets/images/characters/poses/full_set/transparent_sheets/` : planches detourees en PNG transparent.
- `assets/images/characters/poses/full_set/sprites/` : sprites individuels detoures, classes par personnage.
- `assets/images/characters/poses/full_set/full_set_preview.png` : planche de controle visuel de toutes les poses.

## Poses speciales Thomas Hale

- `assets/images/characters/poses/extra/thomas_hale/thomas_hale_stairs_sitting_chromakey.png` : source fond vert, Thomas Hale assis sans chaise pour placement sur escalier.
- `assets/images/characters/poses/extra/thomas_hale/thomas_hale_stairs_sitting.png` : version detouree transparente.
- `assets/images/characters/poses/extra/thomas_hale/thomas_hale_stool_sitting_chromakey.png` : source fond vert, Thomas Hale assis sans tabouret visible pour placement sur tabouret de bar.
- `assets/images/characters/poses/extra/thomas_hale/thomas_hale_stool_sitting.png` : version detouree transparente.

Integration actuelle :

- Les saloons utilisent les poses `seat_1` a `seat_6`.
- Le duel utilise `duel_left` pour le joueur venant du cote gauche / Saloon A et `duel_right` pour le joueur venant du cote droit / Saloon B.
- Les places sont attribuees aleatoirement par saloon et sont recalculees quand la liste des joueurs presents change.

## Mock-ups de placement

- `assets/images/mockups/saloon_a_six_seats_thomas_mockup.png` : Saloon A avec 6 emplacements et apercus Thomas Hale.
- `assets/images/mockups/saloon_a_six_seats_thomas_mockup_v2.png` : variante Saloon A avec emplacement 4 corrige.
- `assets/images/mockups/saloon_a_six_seats_thomas_mockup_v3.png` : variante Saloon A avec emplacement 4 oriente vers la table.
- `assets/images/mockups/saloon_a_six_seats_thomas_mockup_v4.png` : variante Saloon A avec emplacement 4 oriente vers la table centrale / siege 6.
- `assets/images/mockups/saloon_b_six_seats_thomas_mockup.png` : Saloon B avec 6 emplacements et apercus Thomas Hale.

## Boutons

- `assets/images/ui/buttons/button_western_normal.png` : etat normal.
- `assets/images/ui/buttons/button_western_hover.png` : etat survol.
- `assets/images/ui/buttons/button_western_pressed.png` : etat clique.
- `assets/images/ui/buttons/button_western_disabled.png` : etat desactive.

Note : ces textures de boutons sont conservees comme references visuelles, mais l'interface actuelle utilise des boutons Godot themes pour eviter le fond noir et garder le texte propre.

## Polices

- `assets/fonts/Rye-Regular.ttf` : titre.
- `assets/fonts/Cinzel-Variable.ttf` : boutons.
- `assets/fonts/Bitter-Variable.ttf` : textes UI.

Les fonds sont prevus pour recevoir le texte et les boutons directement dans Godot, afin de garder le menu modifiable et traduisible.
