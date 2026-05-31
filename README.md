# Saloon Shadows Prototype

Prototype Godot 4 d'un jeu PC 2D social deduction western, pense pour evoluer vers Steam sans integrer Steamworks tant qu'un App ID n'existe pas.

## Ouvrir le projet

1. Installer Godot 4.
2. Ouvrir ce dossier dans Godot : `C:\Users\Thoma\Documents\Codex\2026-05-25\alors-j-ai-une-id-e`.
3. Lancer la scene principale `res://scenes/Main.tscn`.

Dans l'editeur, `Main.tscn` affiche seulement un apercu statique. Le prototype complet apparait quand tu appuies sur Play, car l'interface est generee par `scripts/Main.gd` au runtime.

Le terminal de cette session ne contient pas la commande `godot`, donc le projet n'a pas pu etre lance automatiquement ici.

## Ce qui est inclus

- Menu principal sur fond illustre avec boutons western themes.
- Les boutons visibles sont dessines par theme Godot (`StyleBoxFlat`) pour eviter les fonds noirs des textures prototype.
- Polices locales : `Rye` pour le titre, `Cinzel` pour les boutons, `Bitter` pour l'interface.
- Selection de personnage avec les 10 portraits individuels.
- Revelation du role local avant l'entree en partie, avec roles melanges a chaque lancement.
- Lobby local simule de 6 joueurs.
- Saloon A et Saloon B avec fonds illustres et roles caches.
- Vote d'exil vers le duel dehors.
- Duel dehors avec fond illustre, joueur du Saloon A a gauche et joueur du Saloon B a droite.
- Boutons d'action `Tirer`, `Ne pas tirer`, `Demander role`.
- Resolution des morts, echanges de saloon, revelations et perte de l'etoile du Sherif.
- Ecran de resume de manche.
- Ecran de victoire.
- `PlatformService` mocke pour preparer les futurs lobbies, invitations et succes Steam.

## Architecture

- `scripts/game/GameData.gd` : personnages, roles, succes prevus.
- `scripts/game/AssetPaths.gd` : chemins des fonds et textures UI.
- `scripts/ui/SaloonThemeFactory.gd` : theme runtime, polices, boutons, panneaux.
- `scripts/game/GameRules.gd` : fonctions de regles et etat de partie serialisable.
- `scripts/platform/PlatformService.gd` : abstraction Steam-ready mockee.
- `scripts/Main.gd` : interface Godot et orchestration du prototype local.

## Prochaine etape Steam

Quand un App ID Steam existe, remplacer progressivement `PlatformService.gd` par une implementation Steamworks, sans changer la logique de jeu.
