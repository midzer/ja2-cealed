# Known issues of the original source

These were found during the port and are **not** fixed, because they are not critical and
fixing them could change the game. Paths are relative to `src/`.

## Gameplay

| Where | Issue |
|---|---|
| `TacticalAI/DecideAction.c`, red alert | Enemies without a long range weapon can still "call for spotters" and lose their turn, because the item "nothing" also gets a range |
| `TacticalAI/NPC.c`, `CalcDesireToTalk` | When two NPCs talk or give something to each other ("Meanwhile" scenes, Fatima and Miguel), `bMercOpinion` is read past its end. The value comes from the following fields of the profile, as in 1999 |
| `Tactical/Morale.c`, `HourlyMoraleUpdate` | Profiles have opinions about the first 75 people only. For a vehicle, or an escorted person like Skyrider, `bMercOpinion` is read past its end. The morale of the team then depends on the letters of a name or on other values of the profiles. The memory belongs to the game, so it does not crash |
| `Tactical/Handle_Items.c`, `VerifyGiveItem` | If the receiver has left before a merc arrives, the item is dropped, but also stays in the inventory. It exists twice then |
| `Tactical/Soldier_Ani.c`, end of a jump over a fence | If the jump ends exactly at the goal, a waiting action (give, pick up, open) is forgotten. Example: Darren does not hand over the winnings after a fight if the merc stands on the other side of the ring and Darren climbs over the ropes. He can still be talked to |
| `Tactical/Soldier_Profile.c`, choice of ammo | `if (usNewAmmo != NOTHING );` has a stray semicolon, the check does nothing |
| `Tactical/Overhead.c`, `bNumFoughtInBattle` | Loading a game counts the soldiers of a sector again. Only "is it 0" is ever checked |
| `Tactical/LOS.c`, `MoveBullet` | Direction and level are swapped when the movement costs next to a bullet are read (check for people close to it) |
| `TileEngine/Explosion_Control.c`, `ubDamageKeyFrame` | Explosions in water do no damage: it would be done in frame 18, but the graphic only has 13 |
| `TileEngine/Exit_Grids.c`, `AttemptToChangeFloorLevel` | The cheat to change the floor level (Ctrl+Page Down) unloads the sector first and then uses its cleared coordinates |
| `Strategic/Creature_Spreading.c`, `GetWarpOutOfMineCodes` | The numbers of Cambria and Alma are swapped. The question about the quick way out after the death of the creature queen does not come up there, the way back on foot works |
| `Strategic/Auto_Resolve.c`, `TargetHitCallback` | Creatures only take a quarter or a sixth of the damage in automatic battles too. Even a well equipped team nearly always loses against five of them |

## Graphics

| Where | Issue |
|---|---|
| `SGP/VObject_Blitters.c`, outline functions with Z buffer | The low byte of the written Z value is the palette index |
| `SGP/VObject_Blitters.c`, obscured functions | The Z buffer is handled differently on even lines and in the clipped versions |
| `SGP/VObject_Blitters.c`, `Blt8BPPDataTo16BPPBufferOutlineShadowClip` | Shades the outline too, the version without clipping does not |
| `SGP/VObject_Blitters.c`, `Blt16BPPBufferPixelateRect` | The first pixel of each line always uses the first entry of the pattern |
| `TileEngine/RenderWorld.c`, `IsTileRedundent` | Compares the Z values with sign |
| `TileEngine/RenderWorld.c`, shadows of wide objects | Another condition for the Z strip than for the objects |
| `SGP/Font.c`, `CreateEnglishTransTable` | The table has no Polish letters and only an unfinished part for Russian, both show "A" instead. The published source is not the one of the Polish and Russian versions. A correct table needs the fonts of these versions |

## Sound

| Where | Issue |
|---|---|
| `SGP/SoundMan.c`, `SoundCleanCache` | Frees the sample that is used most, not least |
| `SGP/SoundMan.c`, `SoundStopIndex` | Gets the channel, but uses it as number of the sample |

## Saved games

| Where | Issue |
|---|---|
| `Tactical/Squads.c`, `SaveSquadInfoToSavedGameFile` | The unused filler bytes contain random memory. Two saves of the same state are therefore not identical |
| `TileEngine/SaveLoadMap.c` | Each save appends all blood and opened objects of the sector again, until the game is loaded. The file grows, but the result is the same |
| `SaveLoadScreen.c`, `LoadSavedGameHeader` | Reports success for a file that does not exist |
| `TacticalAI/NPC.c`, `RefreshNPCScriptRecord` | The loop over the recruitable characters checks `ubNPC` (always `NO_PROFILE`, 200) instead of `ubLoop`, so `gMercProfiles` and `gpBackupNPCQuoteInfoArray` are read past their end (170 entries). Whether their scripts are refreshed depends on that memory. Only happens when loading saved games older than version 88, the current version is 99 |

## Other

| Where | Issue |
|---|---|
| `Strategic/Town_Militia.c` | One text gets more parameters than it uses |
| `TileEngine/Render_Fun.c`, `SetTileRangeRoomNum` | Editor only: a selection beyond the edge of the map writes outside of the table |
| `SGP/Debug.c`, `DbgTopicRegistration` | Writes outside of the table if there are too many debug topics, which never happens |
| `Tactical/Bullets.c`, flamethrower | The weapon was never finished, its graphic `FLMTHR2.STI` does not exist. The game ends when it is fired, but only cheats can create it |
| Several screens | Global variables with the same name are shared between unrelated screens |
| Glow around the buttons of the demo map | One pixel off |

## Translations

`tools/check_languages.py` compares the tables of all languages. These differences are left, they only show a wrong text:

- German: the help text for the fuel of vehicles only says "Fahrer" (driver)
- Polish: the message about a captured SAM site does not name the sector
- Russian: the name is missing in one message about leaving equipment, some door actions have the text of another one,
  and the town is missing in one history entry
- Dutch: "No Skills" has the text of "Skills"
