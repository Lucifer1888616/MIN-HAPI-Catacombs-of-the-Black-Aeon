# MIN-HAPI: Catacombs of the Black Aeon

[![Watch the commercial](media/trailer/poster.jpg)](media/trailer/MinHapi_trailer.mp4)

**[1995-style TV commercial](media/trailer/MinHapi_trailer.mp4)** · **[Screenshots](media/screenshots)** · **[Box art](media/box)**

## Download (version 0.9.3)

| System | File | How to start |
|---|---|---|
| **Windows** 10/11, 64-bit | [MinHapi-windows-x86_64.zip](downloads/MinHapi-windows-x86_64.zip?raw=true) | Unzip, run `MinHapi.exe`. If SmartScreen appears: **More info**, then **Run anyway**. |
| **macOS** 11+ Intel, 13+ Apple silicon | [MinHapi-macos-universal.zip](downloads/MinHapi-macos-universal.zip?raw=true) | Unzip, open the app. It is not notarised, so macOS will block it at first: allow it under **System Settings > Privacy & Security > Open Anyway**. |
| **Linux** x86-64 | [MinHapi-linux-x86_64.AppImage](downloads/MinHapi-linux-x86_64.AppImage?raw=true) | `chmod +x MinHapi-linux-x86_64.AppImage`, then run it. |

Only the Linux version has been run. The Windows and macOS programs are built and their game data
checked, but **nobody has yet started them on Windows or a Mac**. Checksums: [SHA256SUMS.txt](downloads/SHA256SUMS.txt).

| Front | Back |
|---|---|
| ![Front of the box](media/box/front.png) | ![Back of the box](media/box/back.png) |

An offline 2D isometric gothic action RPG set in Aethyra, in the Pleiadian Wars and Monad–Logos
multiverse. **This is version 0.9.3: the story campaign is complete, Acts I–V and the epilogue.**

## Play

Portable build (Linux x86-64, OpenGL 3.3):

    tar -xzf MinHapi-linux-x86_64.tar.gz
    ./MinHapi/MinHapi.sh

Or as a single file: `chmod +x MinHapi-x86_64.AppImage && ./MinHapi-x86_64.AppImage`

From source with Godot 4.8: `tools/run.sh`

## What is in this version

- Title, character creation (6 classes, complexion, difficulty, hardcore, world seed).
- Sanctuary with Moshe Reed, the chandler, shrine, statue, library and portal.
- **Act I:** Forgotten Cemetery and Cathedral Undercroft, then the Abbot of Ashes.
- **Act II, the Blackened Kingdom:** Forest of Mourning, Castle of the Fallen King, the Headless
  Paladin, Plague Monastery, the Crimson Inquisitor and the Underground Necropolis. King Sir Jacob
  arrives at the Sanctuary once Act I is reported to Moshe.
- **Act III, the Hyperborean Frontier:** Frozen Mountain Pass, Hyperborean Citadel, the Serpent in
  the Temple of the Emerald Sun, the Pleiadian Observatory (a lens puzzle and the Silent Architect),
  the Caverns of Agartha and Archon Malachar. King Master Sean arrives once Act II is reported.
- **Act IV, the Dominion Beneath:** Reptilian Breeding Vaults and the Sevenfold Abomination,
  Amphibinoid Fortress and Commander Seth-Khar, Martian Reliquary and its Hierophant, Saturnian
  Machine Cathedral (a pylon puzzle) and the Machine God, Mantid Research Chambers and the
  Architect's Guardian. Moshe Reed opens it once Act III is reported to King Master Sean.
- **Act V, the Black Aeon:** the Prison of Perception, the Labyrinth of False Worlds (with three
  playable alternate Aethyras), the Seven Computational Thrones (answered, not fought), the Cathedral of
  the Black Cube and the Regent. Three endings.
- An epilogue built from the choices made at every boss, then New Game Plus.
- Twenty-six monster types plus elites, eleven bosses, each ending in a choice. Spike traps, poison
  pools, fire grates, frost, locked vaults, hidden rooms, captives to free, fifteen manuscripts.
- Levels 1–99, six attributes, 30 skills, hybrid learning, gear with rarity, affixes, sets,
  durability and identification, a chandler with repair, alchemy and enhancement.
- Seven devotion paths, corruption with illusions, ten quests.
- A skill tree of 48 arts, eight to a class, with branches that grow from one another.
- The Monastery of the Quiet Arm (take the signpost in the Sanctuary): three knightly brotherhoods
  ranked by deeds, and a pilgrimage of shrines.
- Three modes: Story, Endless Catacombs and Pilgrimage (creatures leave you be until struck, fights
  are gentle, shrines and manuscripts are marked). Save slots and autosave.

**Not built:** multiplayer. Some encounters are lighter than the original brief imagines.

The story follows the Pleiadian Wars volumes where they speak (see `lore/CANON.md`). Press **N** for
the Pleiadian Archive, which opens pages of the books as you go. Seven blue crystals on certain
floors hold recordings of the war in the books' own words; hearing all seven leaves something behind.

## Controls

| Action | Keyboard / mouse | Controller |
|---|---|---|
| Move | left click, or WASD / arrows | left stick |
| Attack / interact | left click a target, F | A |
| Skills 1–4 (skill 1 also right click) | 1–4 | X, Y, RB, right stick press |
| Dodge / block | Space / hold Shift | B / LB |
| Health, spirit, natron | Q, E, R | D-pad up, right, down |
| Sanctuary portal | T | D-pad left |
| Pack, self, arts, journal, paths, library, bestiary, map | I C K J P L B M | Back opens the pack; tabs from there |
| Automap / menu | Tab / Esc | left stick press / Start |

Keys and controller buttons can be remapped in Options. The left stick always moves.

## First steps

**How to Play** on the title screen explains the basics. The chest in the Sanctuary stores what your
pack cannot hold.

Speak with Moshe Reed, then take the portal. Spend points with C and K when you level. Shrines
restore you. **Repair your gear** at the chandler: a broken weapon leaves you fighting bare-handed.
The chandler stocks stronger weapons as you go deeper, and gives free vials if your purse is empty.
If a fight is too hard or too easy, change the difficulty under Options (not in Hardcore).
The portal now lets you choose any place you have reached. Unidentified gear needs a Scroll of Discernment or the chandler.

Saves are in `~/.local/share/godot/app_userdata/MIN-HAPI- Catacombs of the Black Aeon/`.

## Coming from an earlier version

Your saves carry over. If you had finished Act I, King Sir Jacob is waiting in the Sanctuary; if you
had finished Act II, King Master Sean is too; after Act III or Act IV, speak to Moshe Reed.
The third Act I manuscript could not be found in 0.1.0; it is now in the Abbot's chapter house.

## Develop

    tools/test.sh               # automated checks
    tools/build.sh              # export and package (needs Linux export templates)
    python3 tools/gen_art.py    # regenerate art (needs numpy, Pillow)
    python3 tools/gen_audio.py  # regenerate audio
    python3 tools/gen_data.py   # rewrite resources/*.tres from the tables
