# Changes

GitHub shows the part of a version as text of its release. It keeps line breaks, so each paragraph is one line.

## 1.0.0-rc.2

Second test release before 1.0.0. **This is a modified version of the original software**, only for non-commercial use. You need the data of the original game, it is not included.

Changes since 1.0.0-rc.1:

- macOS: the game crashed at the start, when it saved its settings for the first time. This is fixed, see [BUGFIXES](https://github.com/midzer/ja2-cealed/blob/main/docs/BUGFIXES.md).
- Windows: new download for 32 bit systems (`windows-x86`), for Windows XP or newer. It needs a processor with SSE2 (Pentium 4, Athlon 64 or newer).
- Windows: the 64 bit program now also runs on old versions, from XP x64 and Server 2003.

Saved games and settings of 1.0.0-rc.1 still work.

What was tested:

- Windows: the 32 bit program on XP, the 64 bit one on Vista, 7 and 10.
- macOS: the fix was not tried on a Mac yet, and the game was not played there.

Reports about macOS are especially welcome. Thanks to Alex313031 for the work on Windows.

## 1.0.0-rc.1

Test release before 1.0.0. The original source of Jagged Alliance 2 (1999) on current systems, as close to the original as possible. **This is a modified version of the original software**, only for non-commercial use.

- Full game and demo for Linux, Windows and macOS (64 bit), in English. The other languages of the source can be built.
- You need the data of the original game, it is not included. `README.txt` in the archive explains how to start.
- No new features and no changes of the rules. Only critical bugs of the original are fixed, see [BUGFIXES](https://github.com/midzer/ja2-cealed/blob/main/docs/BUGFIXES.md). The others are listed in [KNOWN_ISSUES](https://github.com/midzer/ja2-cealed/blob/main/docs/KNOWN_ISSUES.md).
- The game starts in a window, `--fullscreen` uses the whole screen.

What was tested:

- Linux: 170 automatic tests play the full game and the demo.
- Windows: played in Wine, but not on a real Windows PC yet.
- macOS: not played yet.

Reports about Windows and macOS are welcome. Saved games of the original program from 1999 were not tested, because none was available.
