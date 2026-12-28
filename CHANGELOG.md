# Changelog

## 0.9.3 — nothing happens unseen

- New movements: dodge, dash, flinch when wounded, a guard on a lucky parry, drinking and reaching,
  a guard pose and idle and casting motions for the beasts that lacked them.
- Bosses now gesture before their attack is released, swing as their marked blows land, roar on a new
  phase, and are seen to dive, surface and step from place to place.
- Wards, poison, frost, stun and weakness are marked on whoever bears them.
- People in the Sanctuary breathe and answer; summons rise into view; arrows look like arrows; traps,
  chests, drops and level-ups show themselves.
- Windows and macOS builds alongside Linux (not yet run on either).
- An animation audit (`tests/animation_audit.tscn`, `tools/check_sheets.py`) checks all of this.

## 0.9.2 — fighting animations

- Fixed: blows did damage while the weapon was still raised, and bows loosed their arrow mid-draw.
  Damage and arrows now leave on the frame where they are seen to.
- Longer, fuller animations: swings wind up, step in and follow through; clawed creatures rake with
  both arms; casting gathers and releases; deaths buckle before falling; a real guard pose.
- Weapon trails, hit sparks, a brief freeze on contact, recoil when struck, and after-images on a dodge.

## 0.9.1 — faults found by reading the code

- Fixed: quest rewards of emerald shards were destroyed if the pack was full.
- Fixed: setting a shard in a Superior weapon or armour removed its 15% quality bonus.
- Fixed: starting a new pilgrimage replaced the autosave, which could be the only save of the last one.
  It is now copied to a free slot first, and saving over another pilgrim asks for a second press.
- Fixed: loading another save just after a boss fell could offer that boss's choice while it still lived.
- Fixed: a save cut short (a full disk) could replace a good one.
- Fixed: a blow could still land after death by poison; praying did not end poison.
- Fixed: a rebound key also kept its old action. A full pack now says so when you take a key.
- The comparison now sits under the item's name and includes attributes, resistances and recovery.

## 0.9.0 — hardening and comfort

- Fixed: a boss choice made away from its hall (after a death, a portal or a reload) put a stair on
  whatever floor you stood on; on the last floor it led nowhere and broke the game.
- Fixed: opening the Library after reading the Archive raised an error.
- How to Play page; comparison with worn gear; a storage chest in the Sanctuary; sell all plain gear.
- Fixed: in small text every 9 was drawn as an 8 (potion counts, gold, durability and more).
- A random-input test (`tests/monkey.gd`) alongside the scripted ones.

## 0.8.0 — voices from the war

- Seven resonance recordings (floors 2, 7, 11, 14, 22, 26, 29): exchanges quoted from the books,
  replayable from the Archive. Hearing all seven gives a Resonance Blade.
- A drawn-bow animation: the string pulls back and the arrow flies.
- A warning on screen when worn equipment has broken.

## 0.7.0 — the source volumes

- The author's books arrived. The Pleiadian Archive (N) quotes them verbatim with page numbers.
- The Black Cube is Khar'Zul's relay; the Regent speaks and strikes as a remnant of Samael.
- The thrones are the Seven Computational Thrones; the five Terran Wardens are on floors 16–29.
- A new encounter in the Breeding Vaults. Seth-Khar can now be told how the war ended.
- "Soul vats" are continuity vats: the books reject an eternal soul.

## 0.6.0 — the brief's remaining features

- Skill tree screen; three branch passives per class (48 arts in all).
- Monastery of the Quiet Arm, three knightly brotherhoods, the pilgrimage of shrines and two gifts.
- Pilgrimage mode. Controller button remapping. AppImage packaging. A proper icon.
- The "Points!" reminder now appears only when something can actually be learned.
- New Game Plus is properly harder: in 0.5.0 its early floors were no challenge to a finished character.

## 0.5.0 — Act V, the Black Aeon, and the epilogue

- Five new floors: Prison of Perception (phantoms among the real), Labyrinth of False Worlds (rifts
  into three alternate Aethyras), the Seven Archonic Thrones (each answered with one of the seven
  principles), Cathedral of the Black Cube, and the Regent. New monsters, tiles and music.
- Three endings, one of which depends on how many were spared along the road.
- An epilogue assembled from every boss choice. New Game Plus, offered by Moshe Reed afterwards.

## 0.4.0 — Act IV, the Dominion Beneath

- Ten new floors: five generated regions and five boss halls, with new tiles, music and ambience.
- The Sevenfold Abomination, Seth-Khar, the Martian Hierophant, the Saturnian Machine God and the
  Architect's Guardian; five new monsters; a fourth tier of equipment.
- Second puzzle: four power pylons, each switch flipping its neighbours. Soul vats to open.
- World map laid out by Act.
- Fixed: overlapping blast circles could hit several times in one instant.
- Fixed: a pilgrim with no gold could be stuck at a boss. The chandler now gives free vials to the
  poor, and difficulty can be changed from Options (not in Hardcore).
- The chandler always stocks a tiered blade, bow and staff, so upgrades do not depend on luck.
- Fixed: new gear and boss relics could drop before the Act that introduces them.

## 0.3.0 — Act III, the Hyperborean Frontier

- Six new floors, four generated regions and two boss halls, with their own tiles, music and ambience.
- The Serpent of the Frozen Temple and Archon Malachar; six new monsters; King Master Sean and the
  Silent Architect.
- The first environmental puzzle: three star lenses woken in a seed-dependent order.
- Frost damage (slows) and frost resistance; a third tier of equipment.
- Past Act II, monster health and damage grow slightly more slowly per floor.
- Fixed: illusions caught at a boss's death paid out experience and loot.

## 0.2.0 — Act II, the Blackened Kingdom

- Six new floors: two handcrafted boss halls and four generated regions with their own tiles.
- Wolf, Hollow Knight, Crimson Penitent and Plague Physician; the Headless Paladin and Crimson
  Inquisitor; King Sir Jacob. New quests, dialogue, manuscripts, music and forest ambience.
- Boss outcomes are data (`resources/quests/bosses.json`). Portal travel between reached places.
- Fixed: the third Act I manuscript was never placed, so Moshe's errand could not be completed.
- Fixed: line of sight could pass where arrows hit a corner, leaving archers shooting a wall.
- Balance: the three bosses hit less hard and have less health, monsters give 60% more experience,
  bows are stronger and last longer.

## 0.1.0 — first vertical slice (Act I)

- Isometric real-time combat, click and WASD movement, dodge, block, pathfinding, monster AI.
- Pre-rendered 8-direction sprites with layered equipment; original tiles, props, sacred art and UI.
- Synthesised soundtrack (sanctuary, dungeon, boss), ambience and effects.
- Sanctuary, two seeded floors, handcrafted boss chamber, Endless Catacombs mode.
- Six classes, 30 skills, loot and inventory, shop, seven devotion paths, corruption, quests,
  dialogue, manuscripts, bestiary, automap, saves, options and key remapping.
- Linux x86-64 export preset and build script.
