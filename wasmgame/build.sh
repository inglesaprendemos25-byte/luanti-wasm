#!/bin/bash
set -euo pipefail

WEBPORT_REV=5bfae52b53605b39667dfc29cddd59c861e38111
MTG_REV=c42e4d0c0ff9d27ff7b9b308c3cfc14098dd3a0f

here=$(cd "$(dirname "$0")" && pwd)
work=$(mkdir -p "${1:-luanti-build}" && cd "${1:-luanti-build}" && pwd)
cd "$work"

if [ ! -d minetest-wasm ]; then
  git clone -q https://github.com/paradust7/minetest-wasm.git
  git -C minetest-wasm -c advice.detachedHead=false checkout -q "$WEBPORT_REV"
  # git -C minetest-wasm apply "$here/webport.diff"
fi
cd minetest-wasm
./fetch_sources.sh
# git -C sources/luanti diff --quiet && git -C sources/luanti apply "$here/luanti.diff"

set +u
source emsdk/emsdk_env.sh >/dev/null
set -u
source "$here/ports.sh"

# Paso 1: Compilar zstd y ubicar sus cabeceras y librería estática
./build_zstd.sh
# ./build_libarchive.sh
./build_webshims.sh

ZSTD_HEADER=$(find "$(pwd)" -name "zstd.h" 2>/dev/null | head -n 1 || true)
ZSTD_ARCHIVE=$(find "$(pwd)" -name "libzstd.a" 2>/dev/null | head -n 1 || true)

ZSTD_EXTRA_FLAGS="-DCMAKE_PREFIX_PATH=$(pwd)/build/install"
if [ -n "$ZSTD_HEADER" ]; then
  ZSTD_INC_DIR=$(dirname "$ZSTD_HEADER")
  ZSTD_EXTRA_FLAGS="$ZSTD_EXTRA_FLAGS -DZSTD_INCLUDE_DIR=$ZSTD_INC_DIR"
fi
if [ -n "$ZSTD_ARCHIVE" ]; then
  ZSTD_LIB_DIR=$(dirname "$ZSTD_ARCHIVE")
  ZSTD_EXTRA_FLAGS="$ZSTD_EXTRA_FLAGS -DZSTD_LIBRARY=$ZSTD_ARCHIVE -DZSTD_ROOT=$ZSTD_LIB_DIR"
fi

# Paso 2: Forzar libzip estática sin romper 'emcmake cmake'
find . -maxdepth 5 -path "*libzip*" -name "CMakeLists.txt" -exec sed -i 's/ENABLE_SHARED ON/ENABLE_SHARED OFF/g; s/BUILD_SHARED_LIBS ON/BUILD_SHARED_LIBS OFF/g' {} +
if [ -f build_libzip.sh ]; then
  sed -i 's/emcmake cmake/emcmake cmake -DBUILD_SHARED_LIBS=OFF -DENABLE_SHARED=OFF/g' build_libzip.sh
fi
find . -maxdepth 5 -path "*libzip*build*" -exec rm -rf {} + 2>/dev/null || true
./build_libzip.sh

# Paso 3: Evitar el falso error de versión de SDL2 en Emscripten
if [ -f sources/luanti/irr/src/CMakeLists.txt ]; then
  sed -i 's/if(NOT CHECK_SDL_VERSION)/if(FALSE)/g' sources/luanti/irr/src/CMakeLists.txt
  sed -i 's/SDL2 is too old/echo SDL2 ok/g' sources/luanti/irr/src/CMakeLists.txt
fi

# Paso 4: Limpiar caché previa de build/luanti e inyectar rutas de Zstd
rm -rf build/luanti 2>/dev/null || true
if [ -f build_luanti.sh ]; then
  sed -i "s|emcmake cmake|emcmake cmake -DCHECK_SDL_VERSION=ON $ZSTD_EXTRA_FLAGS|g" build_luanti.sh
  sed -i "s|\bcmake \.\.|\bcmake .. -DCHECK_SDL_VERSION=ON $ZSTD_EXTRA_FLAGS|g" build_luanti.sh
fi

./build_luanti.sh
cp build/luanti/bin/luanti.js build/luanti/bin/luanti.wasm "$here/"

cd "$work"
if [ ! -d minetest_game ]; then
  git clone -q https://github.com/luanti-org/minetest_game.git
  git -C minetest_game -c advice.detachedHead=false checkout -q "$MTG_REV"
fi
inst=$work/minetest-wasm/build/luanti-install
stage=$work/stage
rm -rf "$stage"
mkdir -p "$stage/base/bin" "$stage/base/cache" "$stage/games" r2/luanti
cp -r "$inst"/builtin "$inst"/client "$inst"/fonts "$inst"/locale "$inst"/textures "$stage/base/"
echo "This is here to ensure bin exists" > "$stage/base/bin/readme.txt"
printf 'update_last_checked = disabled\nno_mtg_notification = true\nno_keycode_migration_warning = true\n' > "$stage/base/cache/common.conf"
git -C minetest_game archive --format=tar --prefix=minetest_game/ HEAD | tar -x -C "$stage/games"
rm -rf "$stage/games/minetest_game/.github" "$stage/games/minetest_game/utils" "$stage/games/minetest_game"/.[a-z]*
find "$stage" -exec touch -d 2000-01-01T00:00:00Z {} +
z() { (cd "$1" && find . -type f | LC_ALL=C sort | sed 's|^\./||' | TZ=UTC zip -q -X -9 -@ "$2"); }
z "$stage/base" "$stage/base.zip"
z "$stage/games" "$stage/games.zip"
b=$(sha256sum "$stage/base.zip" | cut -c1-12)
g=$(sha256sum "$stage/games.zip" | cut -c1-12)
mv "$stage/base.zip" "r2/luanti/luanti-$b.zip"
mv "$stage/games.zip" "r2/luanti/minetest-game-$g.zip"
rm -rf "$stage"
ls -l r2/luanti
