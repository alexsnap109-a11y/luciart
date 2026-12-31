# Luciart by ekiy

Paint tags on the walls of Leonida in GTA 6. Any picture you want: put it in a folder, double-click, and Lucia paints it.

Version 1.0.1. Needs VISE (tested with 1.2.0) and LarpMoreBetter.

The ready-to-use zip is in the [Releases](https://github.com/alexsnap109-a11y/luciart/releases). The source is what you see here: `scripts/luciart.luau` (the mod) and `scripts/luciart/add_pictures.ps1` (turns pictures into paint strokes on your PC, sends nothing).

```text
INSTALL
1. You need VISE (with its Luau scripts).
2. Copy the "scripts" folder of this zip over your VISE "scripts" folder and accept to merge.
   You should get scripts\luciart.luau and scripts\luciart\

YOUR OWN PICTURES (Windows)
1. Put them in scripts\luciart\images
2. Double-click scripts\luciart\ADD MY PICTURES.bat
3. In the game, face a wall and press H to pick one, T to paint it.
You can also copy a picture from the web and double-click the .bat, or drop pictures on it.
To remove one, delete it from the folder and run the .bat again. 20 pictures at most.
The .bat only turns pictures into paint strokes on your PC. It sends nothing.
You can open add_pictures.ps1 in Notepad to check.

KEYS (on foot, facing a wall)
T             paint
hold T        erase the nearest tag
H             change the tag or picture
Controller    RB + D-pad right paints (hold: erases), RB + D-pad left changes
8 tags are included: EKIY, LUCIA, JASON, LUCIART, BIKE LIFE, crown, heart, smiley.
Tags are saved and come back when you return.

GOOD TO KNOW
- The game only keeps about 2000 paint marks at once, so two detailed pictures
  side by side may not both show.
- Small details (faces, small text) get lost. Big simple shapes look best.
- Paint does not stick to glass.
- Not tested yet: co-op, the controller, and Jason. Tell me if something is wrong.

------------------------------------------------------------
FRANCAIS

INSTALLATION
1. Il faut VISE (avec ses scripts Luau).
2. Copie le dossier "scripts" du zip par-dessus le dossier "scripts" de VISE et accepte de fusionner.

TES IMAGES (Windows)
1. Mets-les dans scripts\luciart\images
2. Double-clique sur scripts\luciart\ADD MY PICTURES.bat
3. En jeu, face a un mur : H pour choisir, T pour peindre.

TOUCHES
T peindre, T maintenu effacer, H changer.
Manette : RB + droite peindre (maintenu : effacer), RB + gauche changer.
Le jeu garde environ 2000 marques de peinture : deux images detaillees cote a cote
peuvent ne pas s'afficher ensemble.
```

## Credits

- Mod by ekiy, made with the help of AI (Claude).
- The spray and shake sounds were generated for this mod.
- The game's own spray can and marks are used; no game files are included.
