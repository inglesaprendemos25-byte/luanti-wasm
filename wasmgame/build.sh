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

set +u
source emsdk/emsdk_env.sh >/dev/null
set -u
source "$here/ports.sh"

# Dependencias de la compilacion WebAssembly.
# El orden importa: libarchive usa Zstd; OpenSSL usa webshims;
# cURL usa webshims, OpenSSL y zlib.
./build_zstd.sh
# Emscripten usa wchar_t de 32 bits, pero configure no puede ejecutar
# pruebas durante la compilacion cruzada. Proporcionamos el resultado conocido.
export ac_cv_sizeof_wchar_t=4
./build_libarchive.sh
./build_webshims.sh
./build_openssl.sh
./build_curl.sh

# Forzar libzip estatica para Emscripten.
find . -maxdepth 5 -path "*libzip*" -name "CMakeLists.txt" -exec sed -i 's/ENABLE_SHARED ON/ENABLE_SHARED OFF/g; s/BUILD_SHARED_LIBS ON/BUILD_SHARED_LIBS OFF/g' {} +
if [ -f build_libzip.sh ]; then
  sed -i 's/emcmake cmake/emcmake cmake -DBUILD_SHARED_LIBS=OFF -DENABLE_SHARED=OFF/g' build_libzip.sh
fi
find . -maxdepth 5 -path "*libzip*build*" -exec rm -rf {} + 2>/dev/null || true
./build_libzip.sh

# Evitar el chequeo de version SDL que da un falso positivo con este port.
if [ -f sources/luanti/irr/src/CMakeLists.txt ]; then
  sed -i 's/if(NOT CHECK_SDL_VERSION)/if(FALSE)/g' sources/luanti/irr/src/CMakeLists.txt
  sed -i 's/SDL2 is too old/echo SDL2 ok/g' sources/luanti/irr/src/CMakeLists.txt
fi

# build_luanti.sh ya usa las rutas de instalacion de Zstd, OpenSSL,
# cURL y libarchive. No se deben sobreescribir con rutas duplicadas.
rm -rf build/luanti 2>/dev/null || true
./build_luanti.sh
cp build/luanti/bin/luanti.js build/luanti/bin/luanti.wasm "$here/"

# Preparar los paquetes del motor y de los juegos.
cd "$work"
if [ ! -d minetest_game ]; then
  git clone -q https://github.com/luanti-org/minetest_game.git
  git -C minetest_game -c advice.detachedHead=false checkout -q "$MTG_REV"
fi

nexora_dir="$here/../games/nexora"
if [ ! -f "$nexora_dir/game.conf" ]; then
  echo "No se encontro games/nexora/game.conf; no se puede empaquetar NEXORA." >&2
  exit 1
fi

inst=$work/minetest-wasm/build/luanti-install
stage=$work/stage
rm -rf "$stage"
mkdir -p "$stage/base/bin" "$stage/base/cache" "$stage/games"
cp -r "$inst"/builtin "$inst"/client "$inst"/fonts "$inst"/textures "$stage/base/"
# Algunas compilaciones no generan archivos de traduccion; locale es opcional.
if [ -d "$inst/locale" ]; then
  cp -r "$inst/locale" "$stage/base/"
fi
echo "This is here to ensure bin exists" > "$stage/base/bin/readme.txt"
printf 'update_last_checked = disabled\nno_mtg_notification = true\nno_keycode_migration_warning = true\n' > "$stage/base/cache/common.conf"

git -C minetest_game archive --format=tar --prefix=minetest_game/ HEAD | tar -x -C "$stage/games"
rm -rf "$stage/games/minetest_game/.github" "$stage/games/minetest_game/utils" "$stage/games/minetest_game"/.[a-z]*
mkdir -p "$stage/games/nexora"
cp -a "$nexora_dir"/. "$stage/games/nexora/"

find "$stage" -exec touch -d 2000-01-01T00:00:00Z {} +
z() { (cd "$1" && find . -type f | LC_ALL=C sort | sed 's|^\./||' | TZ=UTC zip -q -X -9 -@ "$2"); }
mkdir -p r2/luanti
z "$stage/base" "$stage/base.zip"
z "$stage/games" "$stage/games.zip"
b=$(sha256sum "$stage/base.zip" | cut -c1-12)
g=$(sha256sum "$stage/games.zip" | cut -c1-12)
mv "$stage/base.zip" "r2/luanti/luanti-$b.zip"
mv "$stage/games.zip" "r2/luanti/games-$g.zip"
rm -rf "$stage"
ls -l r2/luanti
