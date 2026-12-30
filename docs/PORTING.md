# Porting notes

What was replaced to make the original source run on Linux, Windows and macOS, and why.
See also [RENAMED_FILES.md](RENAMED_FILES.md), [DELETED_FILES.md](DELETED_FILES.md),
[BUGFIXES.md](BUGFIXES.md) and [KNOWN_ISSUES.md](KNOWN_ISSUES.md).
Paths of source files are relative to `src/`.

## Rules

- The original code, its comments and its behaviour stay unless there is a reason listed here.
- New platform code lives in the Standard Gaming Platform. The game itself only sees the old functions.
- New files: `Compat`, `RealFile`, `SoundMixer`, `ETRLE_Blit.h` (`SGP/`) and `StoredStructs`.
- The source was moved from `ja2/Build/` and `Standard_Gaming_Platform/` to `src/` and `src/SGP/`. `readme.txt` and
  `tools/import_*.py` still describe the original folders: one is part of the original release, the others are scripts
  that were used once for the import.

## Compiler (`cmake/CompilerFlags.cmake`)

The code expects the behaviour of Visual C++ 6 on x86: signed `char`, wrapping integers, memory accessed
through different pointer types and a `wchar_t` with 2 bytes. GCC and Clang get this through options.

Optimizing Clang replaces the loop in `SGPwcslen` by a call of `wcslen` of the system, which expects characters with
4 bytes. `-fno-builtin-wcslen` prevents it.

Release builds use `-O3 -g0 -s` and debug builds `-Og -g`. macOS has no `-s`, the linker of Apple does not know it.

## Windows (MinGW-w64)

- The libraries of the compiler are linked into `ja2.exe`. `SDL2.dll` is the only DLL, the build copies it next to the
  program (`CMakeLists.txt`).
- `SetRect` and `GetCursorPos` of the game have the names of Windows functions, `SGP/Compat.h` renames
  them, otherwise SDL would call the ones of the game when it is linked into the program.
- `windows.h` is only included in `SGP/RealFile.c`, where the names that `Compat.h` and `FileMan.h` also define are hidden.
- The oldest Windows is XP for the 32 bit program, XP x64 and Server 2003 for the 64 bit one. `CMakeLists.txt` sets `_WIN32_WINNT`,
  so that the headers hide newer functions, and the version of the subsystem in the program file (5.1 or 5.2), which
  Windows checks before it starts a program. `JA2_WIN32_WINNT` and `JA2_SUBSYSTEM_VERSION` change both.
- Both programs calculate with SSE2 (`-msse2`, for 32 bit also `-mfpmath=sse`), so they give the same floating point
  results. The 32 bit one needs a Pentium 4, Athlon 64 or newer. `-mstackrealign` is there because Windows and SDL
  call it with a stack aligned to 4 bytes.
- `_wstat64` does not find a folder with a slash at the end, but SDL returns folders like that. `HostStat` removes it.

## macOS

- No code of its own, it uses the same as Linux. One file contains the program for Intel and Apple processors.
- When `wchar_t` has 2 bytes, `wchar.h` of Apple forbids the names of all wide character functions, also for the replacements
  in `SGP/Compat.h`. The option `-D_WCHAR_H_` skips the content of that header (`cmake/CompilerFlags.cmake`).
- It is a plain program and not an `.app`, because it lies next to the data of the game like on the other systems. It is only
  signed "ad hoc", so macOS asks before the first start.

## Microsoft C library (`SGP/Compat.c`)

| Topic | Solution |
|---|---|
| Wide characters | `wchar_t` has 2 bytes everywhere, like the game data. The wide functions of the system would expect 4, so `Compat` has its own ones |
| `swprintf` and similar | `%s` means wide and `%S` narrow text in wide functions, the opposite in `printf`. The original texts depend on it. All calls pass the size of the buffer, which the original function did not have |
| `sprintf`, `vsprintf`, `fprintf` | Same rules, so that `%S` works with 2 byte characters |
| `rand`, `srand` | The generator of Microsoft with `RAND_MAX` 32767. The game calculates with this range |

Tested by `tests/test_format.c`.

## Files

- `SGP/RealFile.c` finds files without regard to upper and lower case and accepts `\`.
- Search order: user folder, files in the game data folder, `.slf` libraries. The game data folder is never written.
- Saved games, settings and temporary files go to the user folder (`--userdir`, default `SDL_GetPrefPath`).
- `FILE_CREATE_ALWAYS` does not shorten an existing file. The original works like this and the game relies on
  deleting files itself.
- File times are UTC and only the time of the last change exists.
- Removed: check for the CD, registry, file attributes.

## Screen, input and time

- The game draws into 640x480 with 16 bit (RGB 565) in memory, SDL only shows the finished frame. The window can
  have any size, the aspect ratio stays.
- The game starts in a window, full screen needs `--fullscreen`. The original used full screen, or a window when it was
  built with `WINDOWED_MODE`. Today's screens are much larger, full screen stretches and blurs the picture. The mouse is
  not held inside the window, so scrolling at its edge is less reliable than in full screen.
- DirectDraw surfaces became plain memory. Code for lost surfaces and Alt+Tab is gone.
- The 8 bit display mode (`sgp.ini`) is removed.
- The original clock ran in its own thread. Now the main thread updates it, also inside of loops that wait for it.

## Sound (`SGP/SoundMixer.c`)

- Replaces the Miles Sound System behind the unchanged functions of `SoundMan.c`: 16 bit stereo,
  PCM and IMA ADPCM, volume, pan and loops.
- Music and speech are loaded completely instead of streamed.
- Removed: 3D sound, which the game never used.

## Videos

`Utils/Cinematics.c` uses [libsmacker](../third_party/libsmacker) (LGPL 2.1 or later). The sound of a
video is loaded completely before it starts.

## Assembler

All 107 blocks are plain C now. Each function was written from its assembler code. For the check, the original
assembler was built as 32 bit program and both versions had to give the same bytes for the same random images,
positions and clipping rectangles. This includes strange results of the original (see KNOWN_ISSUES).

- The blitters share one decoder for compressed images, `SGP/ETRLE_Blit.h`. Each blitter only has a small function
  for one pixel, the compiler makes one loop out of both.
- 24 blitters without any caller were not translated, as well as those for the 8 bit mode.
- `Blt16BPPTo16BPP` copies lines with `memmove`.
- The colour reduction of screenshots (`Quantize`) was C++ and is C now.

## 64 bit

- `UINT32` and `INT32` are `int` instead of `long`.
- Values that hold a number or a pointer became `uintptr_t` or `intptr_t`, for example the user data of buttons
  and message boxes.
- Calls with missing or surplus parameters were adapted to the called function. They work by luck on PCs, but not on
  the Web.
- Variables defined in headers were defined in every module, which only the Microsoft linker accepts. Now they are
  `extern` in the header and defined once.

## Maps and saved games (`StoredStructs.c`)

Many files contain complete structures from memory. Their layout must be the one of 1999 on all systems.

- Structures that have the same layout everywhere are still read and written directly. `tests/test_stored_structs.c`
  compares each field with the layout which Clang calculates for 32 bit Windows.
- The others contain pointers, which have 8 bytes in 64 bit programs. They are converted. Pointers take 4 bytes
  in the file and are ignored when loading.
- Not tested with a saved game of the original program, none was available.

## Demo

The demo is older than this source. With `JA2_DEMO` the game accepts:

- maps of version 3 and maps without entry points
- merc profiles with 696 bytes, not encrypted and in another order
- missing or differently named pictures: loading screens, main menu, cursors, map border, some buttons
- fewer item names
- only adult creatures in the cave

Without the following replacements mercs would freeze or assertions fail, because the data is missing:

| Missing in the demo | Replacement |
|---|---|
| `gold_key_button.sti` | Not loaded or drawn. The key ring itself works |
| Code 442 in the animation script for fence jumps, code 772 in the three rifle scripts. They release the merc at the end | `InsertAnimationCode` (`Tactical/Animation_Control.c`) adds them after loading |
| Scripts for doors, containers and lock picking while crouched, sneaking backwards, jumping over a person, refuelling, attaching a can, a cowering civilian being hit | `gDemoMissingScripts`, copied from the full game |
| Graphics for the drunk idle animation and the crowbar attack | The "hurt" idle animation, the punch |
| Graphic for firing a mortar with a normal or stocky male body | The one for the big male body |
| Pictures of 37 items that only cheats can create | The first picture of `P1ITEMS`, see `ReplaceMissingItemPictures` and `LoadTileGraphicForItem` (`Tactical/Interface_Items.c`) |
| Two highlighted pictures of the "Done" button in the money window | The normal ones, like on the map screen |
| Graphics for shock waves, tear gas and mustard gas | Similar ones, `gzDemoTileReplacements` (`TileEngine/Tile_Cache.c`) |
| `explosion 10.wav`, `explosion 12.wav`, `air escaping.wav` | `EXPLOSION_1` for blasts, `SMALL_EXPLODE_1` for gas |
| Maps of the "Meanwhile" scenes | The scenes are never scheduled |

The original source does not contain the two sectors below Demoville any more. They have the same number of enemies
as the prison Tixa, which matches the size of the maps.
The hidden test for `mainmenu.edt`, which crashes the game on purpose, is not part of the demo version.

## Test version and editor

- Global variables of the editor with the same name as others in the game: the Microsoft linker made one variable out of
  them. They are `extern` where the value is shared, and `static` where it is not (`EditorTerrain.c`, `Sector_Summary.c`).
- The debug key `z` in the options screen (`SetErrorMode` of Windows) is removed.
- Errors before the fonts are loaded show a message box of the system. This code was disabled in the original, without
  it a missing file at the start ended in endless calls.

## Checks

All images, sounds and maps of the demo and the full game were loaded with the address and undefined behaviour
sanitizers. The programs in `tests/` and `tools/` are new.

## Removed functions without callers

`GetFilesInDirectory`, `GetHandleToRealFile`, `GetRealFileHandleFromFileManFileHandle`, `AddSubdirectoryToPath`,
`ReopenCDLibraries`, `IfWinNT`, `IfWin95`, `HandleLimitedNumExecutions`, `MemAllocLocked`, `MemFreeLocked`,
`SoundStreamCallback`, `SoundGetDriverHandle`.
