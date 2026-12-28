# Working notes

Godot 4.8, typed GDScript, Compatibility renderer, 640x360 viewport stretch.

## Commands
`tools/test.sh`, `tools/build.sh` (Linux), `tools/build_all.sh` (all three systems, into `downloads/`), `tools/run.sh`. `tests/audit.tscn` is the quick regression check. After UI or flow changes also run the random-input test:
`godot --headless --fixed-fps 60 --path . res://tests/monkey.tscn -- <seed> <steps>` for many seeds, and look for `SCRIPT ERROR`. After adding a `class_name`, run
`godot --headless --path . --import` before running anything.
Screenshots: `xvfb-run godot --path . --rendering-driver opengl3 res://tests/screenshots.tscn -- <dir>`,
then look at them; layout and font defects do not show up headless.

## Architecture
- Text goes through `UI.label` or `UI.fit`: below size 11 the body font draws 9 like 8.
- Simulation is on a square grid (`wpos`); `Iso` projects to the screen. Never do game logic in
  screen space.
- Autoloads: Settings (options, input map), Db (resources), Audio, Game (run state and quests).
- `scripts/core/main.gd` owns level changes, menus and saving. Menus are `Screen` objects that
  rebuild themselves through a builder Callable.
- `Level` builds a `MapData` (from `DungeonGenerator` or `Handcrafted`). Per-floor persistence is by
  entity id in `Game.floors[n].gone`.
- `Stages` maps floor numbers to places; themes live in `DungeonGenerator.THEMES`. Themes of released Acts
  must keep producing identical maps: existing saves refer to entities by cell. Add new generator
  steps after the existing random draws.
- Every action and condition must be visible: a gesture (`SpriteRig`, "use" for reaching), an effect
  (`Level`) or a mark (`Actor.status`). `tests/animation_audit.tscn` and `tools/check_sheets.py` check it.
- Floor blasts go through `Effect` and respect `Player.blast_grace`, so overlapping circles hit once.
- Loot rolls are unseeded: bot campaign results vary run to run. Judge balance over many runs.
- Bosses extend `Boss`; their death choices are rows in `resources/quests/bosses.json`.
- Data is in `resources/` (`.tres`, written by `tools/gen_data.py`: edit the script or stop using it).
- Sprite sheets: 8 rows of directions (row 0 = screen east, clockwise), 42 columns: idle 4, walk 8,
  attack 8, cast 6, hit 3, death 8, block 1, dodge 4. `tools/models.py` and `SpriteRig.ANIMS` must agree.
  Blows land at `SpriteRig.IMPACT` (attack frame 4, cast frame 3); keep drawings and code together.

## Canon rules
Min-Hapi has exactly seven arms (three pairs, one central); she is from the brief and is not in the books.
Read `lore/CANON.md` before writing story. Anything quoted as the books' words must pass
`tools/verify_quotes.py`. Mark inventions in `lore/LORE.md`. No eternal soul: say "continuity".

## Known limitations
- Floors above `Stages.POCKET` (100) are side worlds: they must never advance `portal_floor`.
- Balance is measured by bot (`tests/input_and_balance.gd -- campaign <class> <seed>`), which steps out
  of telegraphs but never dodges or blocks. It is not a substitute for a person playing.
- The inventory is one slot per object; no multi-cell shapes, no drag and drop.
- Skills aim at the nearest foe on a pad. The left stick cannot be remapped.
- Bows share the cast body pose; only the bow layer knows it is drawing. Appearance choice is a tint only.
- Summoned spirits pass through walls. Projectiles pass over solid props.
- Enhancing gear can raise its resale value above the fee (limited by shard drops).
- Untested on real hardware: GTX 970M frame rate, physical controllers, audible mix.

## Next
Playtesting on the target laptop; the author's ruling on the bridge in CANON.md.
Multiplayer was optional in the brief and is not started. `tools/test.sh` takes about ten minutes.

## Promotional material
`media/` holds the box art, screenshots and the TV-style commercial. Regenerate with `tools/art/` and
`tools/trailer.py` (capture first with `tests/trailer_capture.tscn`; it needs `piper-tts` and a voice,
see the top of the script).
