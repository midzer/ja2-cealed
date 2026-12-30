#!/bin/sh
# Packs one program with its licenses into an archive for the download page.
# Usage: tools/package.sh <build folder> <linux-x86_64|windows-x86_64|windows-x86|macos-universal> [output folder]
# The program is stripped, the one in the build folder stays as it is.
set -eu

if [ $# -lt 2 ]; then
	sed -n '2,4s/^# //p' "$0"
	exit 1
fi
SOURCE=$(cd "$(dirname "$0")/.." && pwd)
BUILD=$1
SYSTEM=$2
OUT=${3:-$BUILD}

cache() { sed -n "s/^$1:[A-Z]*=//p" "$BUILD/CMakeCache.txt"; }

VERSION=$(sed -n 's/^set(JA2_VERSION "\(.*\)").*/\1/p' "$SOURCE/CMakeLists.txt")
STRIP=$(cache CMAKE_STRIP)
case $(cache JA2_DEMO) in
	ON|TRUE|1) GAME=ja2-cealed-demo PROGRAM=ja2-demo SAVES=demo TITLE="the demo of Jagged Alliance 2" ;;
	*)         GAME=ja2-cealed      PROGRAM=ja2      SAVES=full TITLE="Jagged Alliance 2" ;;
esac
EXE=
COPY=$PROGRAM
case $SYSTEM in
	linux-*)   USERDIR="~/.local/share/ja2-cealed/$SAVES/" START="./$PROGRAM" ;;
	windows-*) USERDIR="%APPDATA%\\ja2-cealed\\$SAVES\\" EXE=.exe START="$PROGRAM.exe" COPY="$PROGRAM.exe and SDL2.dll" ;;
	macos-*)   USERDIR="~/Library/Application Support/ja2-cealed/$SAVES/" START="./$PROGRAM" ;;
	*)         echo "Unknown system $SYSTEM" >&2; exit 1 ;;
esac

NAME=$GAME-$VERSION-$SYSTEM
mkdir -p "$OUT"
OUT=$(cd "$OUT" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
DIR=$WORK/$NAME
mkdir -p "$DIR/licenses"

cp "$BUILD/bin/ja2$EXE" "$DIR/$PROGRAM$EXE"
"$STRIP" "$DIR/$PROGRAM$EXE"
case $SYSTEM in
	macos-*) codesign --force --sign - "$DIR/$PROGRAM" ;;   # stripping breaks the signature
esac
chmod 755 "$DIR/$PROGRAM$EXE"
if [ -f "$BUILD/bin/SDL2.dll" ]; then
	cp "$BUILD/bin/SDL2.dll" "$DIR/"
fi

cp "$SOURCE/SFI_Source_Code_license_agreement.txt" "$DIR/licenses/"
cp "$SOURCE/third_party/libsmacker/LICENSE.txt" "$DIR/licenses/libsmacker-LGPL-2.1.txt"
cp "$SOURCE/third_party/SDL2-LICENSE.txt" "$DIR/licenses/SDL2.txt"

{
	cat <<END
ja2-cealed $VERSION

A port of $TITLE (1999) to current systems.

THIS IS A MODIFIED VERSION OF THE ORIGINAL SOFTWARE, changed in 2026.
The source, all changes and their dates: https://github.com/midzer/ja2-cealed


START

You need the data of the original game in English. It is not included.

END
	if [ "$SAVES" = demo ]; then
		echo "This program only works with the data of the demo, not with the full game."
		echo
	fi
	cat <<END
Copy $COPY into the folder that contains "Data" and start
$PROGRAM$EXE. Or leave it all where it is and name that folder:

    $START --datadir "folder of the game"

--fullscreen starts with full screen, --help shows all options.

Saved games and settings are in
$USERDIR
The folder of the game is never changed.

END
	case $SYSTEM in
		linux-*) cat <<END

Needs a 64 bit system with glibc 2.35 or newer, for example Ubuntu 22.04 or
Debian 12.

END
		;;
		windows-*)
			case $SYSTEM in
				windows-x86) NEEDS="Needs Windows XP or newer, 32 or 64 bit, and a processor with SSE2
(Pentium 4, Athlon 64 or newer)." ;;
				*)           NEEDS="Needs a 64 bit Windows: XP x64, Server 2003 or newer. For 32 bit systems
there is the download that ends with windows-x86." ;;
			esac
			cat <<END

$NEEDS

Windows may warn about an unknown publisher, because the program is not signed:
"More info", then "Run anyway".

END
		;;
		macos-*) cat <<END

Needs macOS 11 or newer, Intel or Apple processor. macOS blocks the program at
first, because it is not signed by Apple. To allow it, type in the terminal:

    xattr -d com.apple.quarantine $PROGRAM

END
		;;
	esac
	cat <<END

LICENSE

Only for non-commercial use. The software comes "as is", without any warranty,
and nobody is liable for damages related to it. The complete terms are in
licenses/SFI_Source_Code_license_agreement.txt.

Included libraries: SDL2 (zlib license) and libsmacker by Greg Kennedy
(LGPL 2.1 or later). With the source above you can build the program with
another version of them.
END
} > "$DIR/README.txt"

cd "$WORK"
case $SYSTEM in
	windows-*)
		sed -i 's/$/\r/' "$NAME/README.txt"
		FILE=$NAME.zip
		rm -f "$OUT/$FILE"
		zip -qrX "$OUT/$FILE" "$NAME" ;;
	macos-*)
		FILE=$NAME.tar.gz
		COPYFILE_DISABLE=1 tar --uid 0 --gid 0 --uname root --gname wheel -czf "$OUT/$FILE" "$NAME" ;;
	*)
		FILE=$NAME.tar.gz
		tar --owner=root:0 --group=root:0 -czf "$OUT/$FILE" "$NAME" ;;
esac
echo "$OUT/$FILE"
