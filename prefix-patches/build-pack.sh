#!/bin/bash
# Builds Wine Fox's patch pack for prefixes: the Windows modules (PE) that the patches of
# prefix-patches/<version>/patches change, built in a Wine-Fx build tree with them on top.
#
#   bash prefix-patches/build-pack.sh [version] [--wine-fx DIR]
#
#   --wine-fx DIR   the Wine-Fx repository whose build.sh has built <version> with all its
#                   patches (default: ../wine-fx next to wine-fox); its work/<version>/src and
#                   work/<version>/build are used
#
# The pack goes to prefix-patches/work/<version>/prefix-pack (pack.toml from prefix-pack.toml, files/);
# packaging/build-appimage.sh puts the newest one into the AppImage (opt/patches), and Wine Fox
# installs its parts into a prefix (Tools, Patches). The build tree goes back to Wine-Fx's
# sources and the modules are built again afterwards: objects built from these patches would
# stay in Wine-Fx's next build of the same tree.
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
VERSION="" FX=$(cd "$HERE/../.." && pwd)/wine-fx
while [ $# -gt 0 ]; do
    case $1 in
        --wine-fx) FX=$2; shift ;;
        -h|--help) sed -n '2,/^set -e/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
        *) VERSION=$1 ;;
    esac
    shift
done
[ -n "$VERSION" ] || VERSION=$(ls -d "$HERE"/[0-9]* | xargs -n1 basename | sort -V | tail -1)
die() { echo "error: $*" >&2; exit 1; }
SRC=$FX/work/$VERSION/src BUILD=$FX/work/$VERSION/build
[ -f "$BUILD/Makefile" ] || die "no Wine-Fx $VERSION build tree in $FX/work/$VERSION: run its build.sh $VERSION --all first"
. "$FX/versions/$VERSION/wine.conf"
PACK=$HERE/work/$VERSION/prefix-pack LOG=$HERE/work/$VERSION/build-pack.log
JOBS=$(( $(nproc) > 3 ? $(nproc) - 2 : 1 ))
mkdir -p "$HERE/work/$VERSION"

list=$(ls "$HERE/$VERSION/patches/"*.patch)
echo ">>> the patch pack for prefixes ($PACK)"
for p in $list; do
    echo "    ${p##*/}"
    patch -d "$SRC" -p1 --quiet --forward --no-backup-if-mismatch < "$p" || die "$p does not apply"
done
files=($(sed -n 's/^files = \[\(.*\)\]/\1/p' "$HERE/prefix-pack.toml" | tr -d '",' | tr ' ' '\n' | grep -- '-windows/'))
targets=()
for f in "${files[@]}"; do
    name=${f##*/}; arch=${f#lib/wine/}; arch=${arch%%/*}
    case $name in *.exe) src=programs/${name%.exe} ;; *) src=dlls/${name%.dll} ;; esac
    targets+=("$src/$arch/$name")
done
make -C "$BUILD" -j"$JOBS" "${targets[@]}" > "$LOG" 2>&1 || { tail -20 "$LOG"; die "building the modules failed"; }
rm -rf "$PACK"
for i in "${!files[@]}"; do
    install -D -m 644 "$BUILD/${targets[$i]}" "$PACK/files/${files[$i]}"
done
install -D -m 755 "$HERE/helper/wine-native-filedialog" "$PACK/files/bin/wine-native-filedialog"
{ sed -n '/^id = /,$p' "$HERE/prefix-pack.toml" | sed "1a made_for = [\"wine-$WINE_VERSION\"]"
  echo; echo "# patches:"; for p in $list; do echo "#   ${p##*/}"; done; } > "$PACK/pack.toml"
for p in $(echo "$list" | sort -r); do
    patch -d "$SRC" -p1 -R --quiet --no-backup-if-mismatch < "$p" || die "$p does not come off"
done
make -C "$BUILD" -j"$JOBS" "${targets[@]}" >> "$LOG" 2>&1 || { tail -20 "$LOG"; die "building Wine's own modules again failed"; }
echo ">>> done: $(find "$PACK/files" -type f | wc -l) files"
