# Fixed bugs of the original source

Only critical bugs are fixed: crashes, hangs, memory errors, corrupt saves and blocked progress.
Everything else that was found is listed in [KNOWN_ISSUES.md](KNOWN_ISSUES.md) and still behaves like in 1999.
Paths are relative to `src/`.

## Crashes and wrong memory access

| Where | Symptom and cause | Fix |
|---|---|---|
| `GameSettings.h`, `GAME_SETTINGS` | `zVersionNumber` had 14 bytes, but the version text needs 15. The last one landed in unused padding, but macOS checks the size in `strcpy` and ended the game at the start | 16 bytes, which takes up the padding. `Ja2.set` stays the same |
| `SaveLoadScreen.c`, loading and saving the slot list | `memset( &pSaveGameHeader, … )` cleared 432 bytes of the stack instead of the header | Clear the header |
| `TileEngine/Explosion_Control.c`, `SaveExplosionTableToSaveGameFile`, `LoadExplosionTableFromSavedGameFile` | The explosion queue counter has 1 byte, but 4 were read and written. Loading overwrote the 3 bytes behind it | Go through a 4 byte variable, the file stays the same |
| `TileEngine/WorldDef.c`, `RecompileLocalMovementCosts` and variants | Signed grid number, so negative numbers at the map edge passed the check and wrote before `gubWorldMovementCosts` | Unsigned like its name says, the existing check now works |
| `Tactical/Soldier_Add.c`, `InternalAddSoldierToSector` | When there was no free place near the insertion point, the direction of the person was never set. The random value was used as index of tables with 8 entries | The person keeps the direction it has |
| `Tactical/OppList.c`, `DecayIndividualOpplist` | Loop ran past the end of `bOppList` | Loop ends with the array |
| `Tactical/OppList.c`, `UpdatePublic`, `UpdatePersonal` | When a sighting had just become too old, its value was used as index -1 or 10 of `gubKnowledgeValue` | "Not heard or seen" is tested first |
| `TacticalAI/DecideAction.c`, red alert, panic trigger | Without a trigger that is due, `sPanicTriggerGridNo[ -1 ]` was read | -1 is tested first |
| `Tactical/Soldier_Ani.c`, animation code 762 | If the trigger was gone when the enemy pressed it, `SetOffPanicBombs` wrote to `sPanicTriggerGridNo[ -1 ]` | Not called without a trigger |
| `TacticalAI/AIUtils.c`, `GuySawEnemyThisTurnOrBefore` | The loop included the planning team, whose soldiers are outside of `bOppList` | Loop ends with the last real team |
| `Tactical/Weapons.c`, `CalcChanceToHitGun` | Missing parentheses: when shooting at a tile without a target, `gbPublicOpplist` was read with the index `NOBODY` | Parentheses |
| `Tactical/Soldier_Control.c`, `ReLoadSoldierAnimationDueToHandItemChange` | When a weapon in the hand was replaced by something else, for example TNT, the number of the new item was used as index of `Weapon`, which only has 70 entries | Only weapons are looked up, everything else ends burst mode |
| `Tactical/DisplayCover.c`, `DisplayRangeToTarget` | The same with a grenade in the hand | Same check |
| `Tactical/Weapons.c`, `ReloadWeapon` (cheat key) | The same with any item in the hand. The magazine size came from random memory | Same check |
| `Tactical/Points.c`, `GetAPsToAutoReload` | With two pistols and no magazine for the first one, `inv[ -1 ]` was read | Tested first |
| `Tactical/Handle_Items.c`, `HandleItem`, search for a detonator | The number of the item was used as index of the 19 inventory slots | The hand slot is used |
| `TileEngine/Explosion_Control.c`, `ExplosiveDamageGridNo` | A list of pointers was copied with the size of the structures they point to, which read far past its end | Size of a pointer |
| `TileEngine/Explosion_Control.c`, `InternalIgniteExplosion` | A grenade that explodes high above a roof got level 2, but there are only 0 (ground) and 1 (roof). Gas then wrote outside of `ubExtFlags` | Limited to 1, so such an explosion now also reaches people on the roof |
| `TileEngine/TileDef.c`, `GetTileType`, `GetWallOrientation`, `TileEngine/Lighting.c`, `LightHideWall` | Smoke and explosions lie in the same list as the walls, but have tile numbers from 36000. `gTileDatabase` was read far past its end, for example when an explosion damaged a wall next to another one | They count as "no wall" |
| `TileEngine/WorldDef.c`, `InitializeWorld` | A merc who dies gets the grid number `NOWHERE` (25601), but the map only has 25600 tiles. The mouse handling and other code still looked up the tile, so the game could crash after a death | The map has an empty tile for `NOWHERE` |
| `Laptop/Personnel.c`, three loops over the player's mercs | The end of the loop came from the team of the current soldier. After the last merc it went on with the enemies and then past the end of `Menptr` | The end is the last player merc |
| `Laptop/Laptop.c`, `gfWWWaitSubSitesVisitedFlags` | No entries for the page "site not found" and for the shipments of Bobby Ray, and index -1 for the empty browser. The variables next to the table were overwritten | Table covers all pages, no access for the empty browser |
| `Strategic/Strategic_Merc_Handler.c`, `StrategicHandlePlayerTeamMercDeath` | When an insured merc bled to death, the team of attacker `NOBODY` was looked up, behind the end of `Menptr` | Only if there is an attacker |
| `Utils/Text_Input.c`, `AddChar` | Typing in the middle of a field with only one free place moved one character too many and wrote 2 bytes past the memory of the text | Only the text and its end are moved |
| `Laptop/BobbyRMailOrder.c`, `DisplayPurchasedItems` | The `*` in front of used items was a string with 1 byte per character, but was read with 2, past its end | String with 2 bytes per character |
| `Laptop/AIMHistory.c`, `AimHistorySubPagesVisitedFlag`, `Laptop/Insurance_Info.c`, `InsuranceInfoSubPagesVisitedFlag` | No entry for the last page of the A.I.M. history and of the information about insurance. The variable next to the table was overwritten | One more entry |
| `Laptop/Laptop.c`, `HandleSlidingTitleBar` | A page can still be clicked while the browser is being minimized. A link then opened the browser again, left the old page twice and drew it after its pictures and buttons were gone, which crashed | Such a click is ignored |
| `SGP/SGP.c`, `SGP/Debug.c`, end of the program | `SGPExit` ran through `atexit`. By then the graphics driver may have shut down already, which crashed when quitting and hid the text of failed assertions | Called before `main` returns or `exit` is called |
| `TacticalAI/DecideAction.c`, red alert | `inv[ -1 ]` was read for enemies without a long range weapon | Use item 0 (nothing), the same result as in 1999 |
| `Tactical/Interface_Dialogue.c`, giving an item to an NPC | The dialogue queue kept a pointer to a local variable | The item is copied to `gPendingApproachObject` |
| `SGP/VObject_Blitters.c`, `Blt8BPPDataTo16BPPBufferOutlineShadowClip` | With clipping at the top a pixel value was used as run length | All blitters share one decoder now, it skips correctly |
| `SGP/VObject_Blitters.c`, `Blt8BPPDataTo16BPPBufferTransShadowZNBObscuredClip` | Line flag used without a start value | Set from the first line |
| `TileEngine/RenderWorld.c`, blitters for wide objects | The table with the Z values per strip was read past its end | Stop at the last strip |
| `SGP/Container.c`, `RemfromList` | Copied one element too many, which was read behind the list when it was full | Right size |
| `SGP/LibraryDataBase.c`, `OpenFileFromLibrary` | The list of open files grew by a number of bytes instead of elements, the new part was not cleared | Correct size, new part cleared |
| `SGP/LibraryDataBase.c`, `InitializeLibrary`, `GetLibraryFileTime` | Memory and file handles were lost after errors | Release them |
| `SGP/FileMan.c` `FilePrintf`, `SGP/Debug.c` `String`, assert texts | Long texts were written past the end of the buffers | Limited to the buffer size |
| `Utils/Text_Input.c` | Text typed by the player was used as format string, `%` could crash the game | Printed with `%s` |
| All callers of `swprintf` and similar functions | No limit for the length of the text | The buffer size is passed (see [PORTING.md](PORTING.md)) |
| `Utils/Cinematics.c`, `SmkCloseFlic` | A missing video, or one that had already ended, was closed again (`Intro.c`) | The state is checked first |
| `Strategic/Creature_Spreading.c`, `InitCreatureQuest` | Wrong constants (`DRASSEN_MINE` = 23 instead of `MINE_DRASSEN` = 1) read far past the table of the six mines. Random memory decided which mines the creatures can infest | Right constants |
| `Credits.c`, `GetAndHandleCreditCodeFromCodeString` | Text colours were read as 4 bytes into variables of 1 byte, which overwrote the variables behind them | Read into a proper variable first |
| `Tactical/Overhead.c`, `WeSawSomeoneThisTurn` | At the end of a turn the list of seen soldiers was read 8 entries (planning mode) past its end | `MAX_NUM_SOLDIERS` as limit, the size of the list |
| `Tactical/Vehicles.c`, `AddVehicleToList` | If the first vehicle was gone (helicopter shot down) and the player got another one, a new list with one entry was made. All other vehicles were lost, their numbers pointed outside of the list and the game crashed | The free entry is used |
| `Tactical/Rotting_Corpses.c`, `TurnSoldierIntoCorpse` | With 100 corpses in a sector the next one could not be added, and the memory in front of the list was changed | Check for success |
| `Strategic/StrategicMap.c`, `CheckAndHandleUnloadingOfCurrentWorld` | A group that travelled on after an automatic battle cleared the number of the sector that was open, although it belonged to another sector. The next "Meanwhile" scene or saved game used sector 0 and ended the game | The open sector stays as it is |
| `Strategic/Strategic_Movement.c`, `RemovePGroup` | When the last enemy of an attacking group died in an automatic battle, `gpBattleGroup` still pointed to the deleted group | Pointer is cleared |
| `Strategic/Auto_Resolve.c`, `DoTransitionFromPreBattleInterfaceToAutoResolve` | The right and lower edge of the window were used as width and height, large battles read past the end of the screen | Real size |
| `Tactical/Interface_Items.c`, `HandleAnyMercInSquadHasCompatibleStuff`, `Tactical/Dialogue_Control.c`, `TacticalCharacterDialogue` | Vehicles have no face (index -1). The memory in front of the faces was changed when a vehicle was in the squad, and when a vehicle without fuel said that it was tired | Vehicles are left out |
| `Tactical/QArray.c`, tables `QuoteExp_*` | The tables with special quotes had 73 or 75 entries, but are read with the number of any person of the team. When an escorted person (Skyrider, Maria, John, Mary) saw an old corpse the game read past the table | A place for each possible number. New entries are 0, which means no such quote |
| `Tactical/Boxing.c`, `CheckOnBoxers` | If a boxer of Kingpin was not at his place any more, e.g. because he was dead, a soldier outside of the table was used | Check for "nobody" |
| `TacticalAI/NPC.c`, `Converse` | Armand and Sergeant Krott take something out of a cabinet and give it to the player. If the player had emptied the cabinet before, the game ended | The gift is left out and the conversation goes on |
| `Tactical/Interface_Panels.c`, `HandleMouseOverSoldierFaceForContMove` | Quick load with the inventory of a merc open: this merc was already deleted, the memory in front of the faces was changed | Check for the face |
| `Tactical/Handle_Items.c`, `SoldierGiveItemFromAnimation` | An item was given to somebody who left during the animation, e.g. to a person who was walking. The game then used a soldier that was never set. An item without a place in the inventory was lost | The scene ends properly, such an item is dropped |
| `Tactical/Soldier_Control.c`, `EVENT_SoldierBeginGiveItem` | The same before the animation, if somebody else stood there: the deleted item was used and deleted again when an enemy appeared, the mouse did not work any more for this merc, and the other person did nothing any more | Pointer and marks are cleared |
| `Tactical/Overhead.c`, `EnterCombatMode` | When a sector is entered, nobody is selected yet. If an enemy was in view at once, e.g. at the end of the stairs, the game read behind the table of soldiers | Check for "nobody" |
| `Strategic/MapScreen.c`, `MapScreenHandle` | When the map was opened while somebody spoke who is not here as a soldier, e.g. Skyrider, the game read behind the table of soldiers | Check for "nobody" |
| Personality test (`Laptop/IMP_*.c`) | One character was measured through the address of a temporary value | Measure a proper string |
| Texts of all languages except English, `gzLateLocalizedString` | The last text ("ceramic plates have been smashed") was missing, the game read past the table when a bullet destroyed them | Added |
| `Utils/_DutchText.c`, `pPersonnelScreenStrings` | One text was missing, the ones behind it were wrong and the last one was outside of the table | Added |
| `Utils/_RussianText.c`, `pTacticalPopupButtonStrings` | A missing comma made one text out of two, with the same result | Comma added |
| `Utils/_FrenchText.c`, `_ItalianText.c`, two texts about money for an NPC | Name and amount in the wrong order, the amount was used as address of a text | Right order |
| `Utils/_GermanText.c`, "has been recruited" | Showed a number of a squad that is not passed | Right text |
| `Utils/_PolishText.c`, militia training message | `%d% lojalności` read a parameter that does not exist | `%%` |
| `Strategic/Strategic_AI.c`, `ValidateGroup` | When the queen sends soldiers from the palace to the palace itself, they join its garrison at once and the group is deleted. The next check then read the deleted group and crashed. It happened when the queen woke up while the palace had lost soldiers | Nothing is checked if there is no group any more |
| `Strategic/Queen_Command.c`, `EnemyCapturesPlayerSoldier` | The robot can be captured together with three mercs, but the lists of places in the prisons only had three entries | A fourth entry, the same place as the third |
| `Strategic/Auto_Resolve.c`, `RemoveAutoResolveInterface` | After an automatic battle against creatures the next sector was entered as if creatures were still attacking, but with none left. The game ended with an error | The attack is over after the battle |
| `Tactical/Interface_Dialogue.c`, `DialogueMessageBoxCallBack`, `PlayerTeamHasTwoSpotsLeft` | John and Mary need two places in the team. The check looked for Mary in the team, where she never is, and was missing when Mary was asked. With 17 people and two vehicles there was no place for the second one, and the game ended | The other one is searched in the sector, and all places of the team are counted. Only a team without two free places is refused, with the message of the full team |

## Hangs

| Where | Symptom and cause | Fix |
|---|---|---|
| `Tactical/Soldier_Control.c`, `EVENT_InitNewSoldierAnim` | The soldier was locked for the new animation before its graphic was loaded. If that failed he stayed locked and could not be used any more | Lock and old graphic are restored |
| `Tactical/Soldier_Control.c`, `TurnSoldier` | When a soldier was told to shoot while still in the animation for being hit, the weapon was not raised. The shot waited forever and blocked the game | The weapon is raised after the animation |
| `Tactical/Handle_Items.c`, `HandleItem` | The same with rocket launchers, blades, fists and thrown items: the attack was counted, but its animation never started | Such an attack is refused until the soldier can move again |
| `Tactical/Soldier_Control.c`, `EVENT_SoldierBeginPunchAttack` | If the target had left, or the animation did not start, the attack never ended and the game waited forever | The attack is ended |
| `Strategic/MapScreen.c`, Escape, `Strategic/Assignments.c`, `AssignmentScreenMaskBtnCallback` | When a contract ended, the menu could be closed with Escape or a click beside it. The question was still open then: time stood still and could not be started any more | The menu stays until the player has chosen something. "Cancel" lets the merc go, as before |
| `SGP/Video.c`, screen updates | DirectDraw calls were repeated until they succeeded, also for errors that never end | No DirectDraw, rectangles are clipped |
| `MessageBoxScreen.c`, `ExitMsgBox` | The message that captured mercs are held in Alma comes up while the map screen is left. The map screen was never closed then: its buttons covered the sector, and no sector could be opened from the map afterwards | The map screen is closed together with the message |
| `Tactical/Soldier_Ani.c`, `HandleSoldierDeath`, `HandlePlayerTeamMemberDeathAfterSkullAnimation` | When somebody died from gas while still falling from an explosion, the attack never ended and the game waited forever | The attack is ended, as with any other death |

## Wrong decisions

| Where | Symptom and cause | Fix |
|---|---|---|
| `SGP/FileMan.c`, free disk space | The 32 bit value overflowed on disks with more than 4 GB, the game could refuse to save | Limited to the largest value |

## Demo only

| Where | Symptom and cause | Fix |
|---|---|---|
| `Tactical/Animation_Control.h`, `MAX_ANIMATIONS` | The demo had 300 entries, but the code also uses the animations 300 to 310 | 320 like in the full game |
| `Utils/Multi_Language_Graphic_Utils.h` | The values `MLG_COLLAGE` and `MLG_AVAILABLE` were missing, the demo could not be compiled | Added |
| `Strategic/Map_Screen_Interface.c`, `HandleBlitOfSectorLocatorIcon` | The picture of the demo for the blinking sector only has the 13 red frames. When a merc spoke on the map screen the yellow ones were drawn, from memory behind the picture | The demo uses the red frames |

The replacements for data that the demo does not have are described in [PORTING.md](PORTING.md#demo).

## Languages and special versions

| Where | Symptom and cause | Fix |
|---|---|---|
| `Utils/_JA25EnglishText.c` | The texts added in the Gold version only exist in English and German, the other languages could not be linked | They use the English texts |
| `Editor/Editor_Taskbar_Utils.c` | The editor wrote the width of the selection into a text constant, which crashes on current systems | Own buffer |
