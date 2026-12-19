#!/bin/bash
set -euo pipefail

WEBPORT_REV=5bfae52b53605b39667dfc29cddd59c861e38111
MTG_REV=c42e4d0c0ff9d27ff7b9b308c3cfc14098dd3a0f

here=$(cd "$(dirname "$0")" && pwd)
work=$(mkdir -p "${1:-luanti-build}" && cd "${1:-luanti-build}" && pwd)
cd "$work"

# Render no permite instalar paquetes del sistema con permisos de administrador.
# Compilamos el CLI nativo de Zstandard dentro del directorio de trabajo y lo
# agregamos al PATH. El ejecutable se usa solo para crear/verificar los .pack.
ZSTD_NATIVE_DIR="$work/zstd-native"
if [ ! -x "$ZSTD_NATIVE_DIR/zstd" ]; then
  rm -rf "$ZSTD_NATIVE_DIR"
  git clone -q --depth 1 --branch v1.5.7 \
    https://github.com/facebook/zstd.git "$ZSTD_NATIVE_DIR"
  make -s -C "$ZSTD_NATIVE_DIR" -j2
fi
if [ ! -x "$ZSTD_NATIVE_DIR/zstd" ]; then
  echo "No se pudo compilar el ejecutable nativo de Zstandard." >&2
  echo "Comprueba que el entorno tenga make y un compilador C." >&2
  exit 1
fi
export PATH="$ZSTD_NATIVE_DIR:$PATH"
zstd --version

# Render puede conservar una carpeta parcial de una compilacion anterior.
# Reutilizarla sin fetch_sources.sh provoca un fallo al iniciar la nueva compilacion.
# Solo conservamos el checkout si es un repositorio valido, tiene el script
# requerido y corresponde exactamente a la revision fijada.
NEED_CLONE=0
if [ ! -d minetest-wasm/.git ] || [ ! -f minetest-wasm/fetch_sources.sh ]; then
  NEED_CLONE=1
else
  current_webport_rev=$(git -C minetest-wasm rev-parse HEAD 2>/dev/null || true)
  if [ "$current_webport_rev" != "$WEBPORT_REV" ]; then
    NEED_CLONE=1
  fi
fi

if [ "$NEED_CLONE" -eq 1 ]; then
  rm -rf minetest-wasm
  git clone -q https://github.com/paradust7/minetest-wasm.git minetest-wasm
  git -C minetest-wasm -c advice.detachedHead=false checkout -q "$WEBPORT_REV"
  # git -C minetest-wasm apply "$here/webport.diff"
fi

if [ ! -f minetest-wasm/fetch_sources.sh ]; then
  echo "El checkout de Luanti-WASM no contiene fetch_sources.sh." >&2
  echo "Revision solicitada: $WEBPORT_REV" >&2
  exit 1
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

# La revision fijada instala luanti.js en build/luanti-install/bin,
# no en build/luanti/bin. Localizar ambos artefactos reales para no
# depender de una ruta interna que cambia entre configuraciones CMake.
engine_js=$(find build -type f -name luanti.js -print -quit)
engine_wasm=$(find build -type f -name luanti.wasm -print -quit)
if [ -z "$engine_js" ] || [ -z "$engine_wasm" ]; then
  echo "No se encontraron luanti.js y luanti.wasm en el directorio build." >&2
  echo "Archivos Emscripten encontrados:" >&2
  find build -type f \( -name '*.js' -o -name '*.wasm' \) | tail -40 >&2
  exit 1
fi
cp "$engine_js" "$here/luanti.js"
cp "$engine_wasm" "$here/luanti.wasm"

# Preparar el sitio web y los paquetes que espera el lanzador Luanti-WASM.
# El sitio se publica desde wasmgame/site y no necesita herramientas instaladas por el jugador.
cd "$work"
# Obtener solo la revision exacta y sin historial completo. GitHub puede
# sufrir cortes temporales; los reintentos evitan perder toda la compilacion.
current_mtg_rev=""
if [ -d minetest_game/.git ]; then
  current_mtg_rev=$(git -C minetest_game rev-parse HEAD 2>/dev/null || true)
fi

if [ "$current_mtg_rev" != "$MTG_REV" ]; then
  rm -rf minetest_game
  mkdir -p minetest_game
  git -C minetest_game init -q
  git -C minetest_game remote add origin https://github.com/luanti-org/minetest_game.git

  fetched=0
  for attempt in 1 2 3 4 5; do
    echo "Descargando minetest_game (intento $attempt/5)..."
    if git -C minetest_game -c http.version=HTTP/1.1 fetch --depth=1 --no-tags origin "$MTG_REV"; then
      fetched=1
      break
    fi
    if [ "$attempt" -lt 5 ]; then
      sleep $((attempt * 5))
    fi
  done

  if [ "$fetched" -ne 1 ]; then
    echo "No se pudo descargar minetest_game tras cinco intentos." >&2
    exit 1
  fi

  git -C minetest_game -c advice.detachedHead=false checkout -q --detach FETCH_HEAD
fi

if [ "$(git -C minetest_game rev-parse HEAD)" != "$MTG_REV" ]; then
  echo "minetest_game no esta en la revision fijada $MTG_REV." >&2
  exit 1
fi

nexora_dir="$here/../games/nexora"
if [ ! -f "$nexora_dir/game.conf" ]; then
  echo "No se encontro games/nexora/game.conf; no se puede empaquetar NEXORA." >&2
  exit 1
fi

# Convertir el atlas original en las 76 texturas PNG individuales del mod.
# Cada recorte se conserva a su tamaño nativo de 16x16 y mantiene la paleta alfa.
atlas_b64="$nexora_dir/assets/nexora_assets_atlas.png.b64"
atlas_png="$work/nexora_assets_atlas.png"
if [ ! -s "$atlas_b64" ]; then
  echo "No se encontro el atlas original de NEXORA: $atlas_b64" >&2
  exit 1
fi
base64 --decode "$atlas_b64" > "$atlas_png"
python3 - "$atlas_png" "$nexora_dir/mods/nexora_core/flora.lua" "$nexora_dir/mods/nexora_core/textures" <<'PY'
import pathlib
import re
import struct
import sys
import zlib

atlas_path = pathlib.Path(sys.argv[1])
flora_path = pathlib.Path(sys.argv[2])
texture_dir = pathlib.Path(sys.argv[3])
raw = atlas_path.read_bytes()
if not raw.startswith(b"\x89PNG\r\n\x1a\n"):
    raise SystemExit("El atlas no es un PNG valido.")

pos = 8
width = height = bit_depth = color_type = None
palette = transparency = None
idat = bytearray()
while pos < len(raw):
    length = struct.unpack(">I", raw[pos:pos+4])[0]
    kind = raw[pos+4:pos+8]
    payload = raw[pos+8:pos+8+length]
    pos += 12 + length
    if kind == b"IHDR":
        width, height, bit_depth, color_type, compression, filtering, interlace = struct.unpack(">IIBBBBB", payload)
        if bit_depth != 8 or color_type != 3 or compression != 0 or filtering != 0 or interlace != 0:
            raise SystemExit("Formato inesperado del atlas; se esperaba PNG indexado de 8 bits.")
    elif kind == b"PLTE":
        palette = payload
    elif kind == b"tRNS":
        transparency = payload
    elif kind == b"IDAT":
        idat.extend(payload)
    elif kind == b"IEND":
        break

if width != 160 or height != 128 or not palette or len(palette) % 3:
    raise SystemExit(f"Tamano/paleta inesperados: {width}x{height}.")
decoded = zlib.decompress(bytes(idat))
stride = width
expected = height * (stride + 1)
if len(decoded) != expected:
    raise SystemExit("El atlas tiene datos PNG incompletos.")

rows = []
previous = bytearray(stride)
offset = 0
for _ in range(height):
    filt = decoded[offset]
    scan = bytearray(decoded[offset+1:offset+1+stride])
    offset += stride + 1
    for i in range(stride):
        left = scan[i-1] if i else 0
        up = previous[i]
        upper_left = previous[i-1] if i else 0
        if filt == 1:
            scan[i] = (scan[i] + left) & 255
        elif filt == 2:
            scan[i] = (scan[i] + up) & 255
        elif filt == 3:
            scan[i] = (scan[i] + ((left + up) // 2)) & 255
        elif filt == 4:
            p = left + up - upper_left
            pa, pb, pc = abs(p-left), abs(p-up), abs(p-upper_left)
            predictor = left if pa <= pb and pa <= pc else (up if pb <= pc else upper_left)
            scan[i] = (scan[i] + predictor) & 255
        elif filt != 0:
            raise SystemExit(f"Filtro PNG no compatible: {filt}")
    rows.append(scan)
    previous = scan

flora = flora_path.read_text(encoding="utf-8")
catalog_text = flora.split("local catalog = {", 1)[1].split("\n}", 1)[0]
entries = re.findall(r'^\s*\{"([^"]+)",\s*"([^"]+)",\s*"[^"]+",\s*"[^"]+",\s*\d+\},?$', catalog_text, re.M)
if len(entries) != 76:
    raise SystemExit(f"El catalogo debe tener 76 entradas; se encontraron {len(entries)}.")
texture_dir.mkdir(parents=True, exist_ok=True)

def png_chunk(kind, payload):
    return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", zlib.crc32(kind + payload) & 0xffffffff)

ihdr = struct.pack(">IIBBBBB", 16, 16, 8, 3, 0, 0, 0)
for index, (category, item_id) in enumerate(entries):
    tile_x = (index % 10) * 16
    tile_y = (index // 10) * 16
    scanlines = bytearray()
    for y in range(16):
        scanlines.append(0)
        scanlines.extend(rows[tile_y + y][tile_x:tile_x + 16])
    chunks = [png_chunk(b"IHDR", ihdr), png_chunk(b"PLTE", palette)]
    if transparency is not None:
        chunks.append(png_chunk(b"tRNS", transparency))
    chunks.append(png_chunk(b"IDAT", zlib.compress(bytes(scanlines), 9)))
    chunks.append(png_chunk(b"IEND", b""))
    out = texture_dir / f"nexora_{category}_{item_id}.png"
    out.write_bytes(b"\x89PNG\r\n\x1a\n" + b"".join(chunks))

generated = [texture_dir / f"nexora_{category}_{item_id}.png" for category, item_id in entries]
missing = [str(path) for path in generated if not path.is_file()]
if missing:
    raise SystemExit("Faltan texturas generadas: " + ", ".join(missing))
if len(generated) != 76:
    raise SystemExit(f"Se generaron {len(generated)} texturas; se esperaban 76.")
print(f"Texturas NEXORA extraidas: {len(generated)} PNG de 16x16 px.")
PY

stage=$work/stage
site=$here/site
rm -rf "$stage" "$site"
mkdir -p "$stage/base/luanti" "$stage/certs/etc/ssl/certs" \
  "$stage/nexora/luanti/games/nexora" "$site/engine/packs"

# 1) Paquete base: el lanzador lo instala en /luanti.
cp -a "$inst"/. "$stage/base/luanti/"
rm -rf "$stage/base/luanti/bin" "$stage/base/luanti/unix"
mkdir -p "$stage/base/luanti/bin" "$stage/base/luanti/cache" "$stage/base/luanti/games"
echo "This is here to ensure bin exists" > "$stage/base/luanti/bin/readme.txt"
printf 'update_last_checked = disabled\nno_mtg_notification = true\nno_keycode_migration_warning = true\n' \
  > "$stage/base/luanti/cache/common.conf"
tar -C "$stage/base" -cf "$stage/base.tar" .
zstd --ultra -22 -f "$stage/base.tar" -o "$site/engine/packs/base.pack"

# 2) Certificados TLS: este paquete se instala fuera de /luanti.
cp /etc/ssl/certs/ca-certificates.crt "$stage/certs/etc/ssl/certs/ca-certificates.crt"
tar -C "$stage/certs" -cf "$stage/certs.tar" .
zstd --ultra -19 -f "$stage/certs.tar" -o "$site/engine/packs/certs.pack"

# 3) Juego NEXORA: se instala exactamente en /luanti/games/nexora.
cp -a "$nexora_dir"/. "$stage/nexora/luanti/games/nexora/"
tar -C "$stage/nexora" -cf "$stage/nexora.tar" .
zstd --ultra -19 -f "$stage/nexora.tar" -o "$site/engine/packs/nexora.pack"

# 4) Lanzador web original de Luanti-WASM, fijado a la misma revision del motor.
cp "$work/minetest-wasm/static/index.html" "$site/index.html"
cp "$work/minetest-wasm/static/launcher.js" "$site/engine/launcher.js"
cp "$work/minetest-wasm/static/worker.js" "$site/engine/worker.js"
cp "$work/minetest-wasm/static/lockworker.js" "$site/engine/lockworker.js"
cp "$here/luanti.js" "$here/luanti.wasm" "$site/engine/"

# Ajustar referencias de recursos y aplicar la identidad NEXORA sin modificar el motor.
sed -i "s/%__RELEASE_UUID__%/engine/g" "$site/index.html" "$site/engine/launcher.js"
python3 - "$site/index.html" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
html = path.read_text(encoding="utf-8")
html = html.replace('<html lang="en-us">', '<html lang="es">')
html = html.replace('<title>Luanti for the Web</title>', '<title>NEXORA | Mundo abierto</title>')
html = html.replace('<body style="background-color: black">', '<body class="nexora-page">')
html = html.replace('<b>Select Network Proxy:</b>', '<b>REGIÓN DE CONEXIÓN</b>')
html = html.replace('<b>Select language:</b>', '<b>IDIOMA</b>')
html = html.replace('Launch Luanti', 'ENTRAR A NEXORA')
html = html.replace('Run Server In Browser', 'Servidor experimental')
html = html.replace('Launch Server', 'Iniciar servidor')

# Mantener los elementos técnicos que espera el lanzador, pero ocultar el
# modo servidor hasta que NEXORA tenga su propio servicio multijugador.
html = html.replace(
    '<b style="font-size: 20pt;">Servidor experimental</b>',
    '<div class="server-section"><b style="font-size: 20pt;">Servidor experimental</b>'
)
import re
html, closing_count = re.subn(
    r'(<button id="launch_server"[^>]*>Iniciar servidor</button>)',
    r'\1</div>',
    html,
    count=1
)
if closing_count != 1 or '<div class="server-section">' not in html:
    raise SystemExit("No se pudo ocultar el bloque de servidor sin romper el HTML.")

# El jugador entra al menú con NEXORA ya instalado y seleccionado para crear mundo.
needle = "const proxy = PROXIES[proxyIndex][0];\n              wipePage();"
replacement = (
    "const proxy = PROXIES[proxyIndex][0];\n"
    "              args.gameid = 'nexora';\n"
    "              mtl.overrideConf('menu_last_game', 'nexora');\n"
    "              wipePage();"
)
if needle not in html:
    raise SystemExit("No se encontro el punto seguro para seleccionar NEXORA en el lanzador.")
html = html.replace(needle, replacement, 1)

# Elegir por defecto el proxy sudamericano.
needle = "select_proxy.appendChild(opt);"
if needle not in html:
    raise SystemExit("No se encontro el selector de region.")
html = html.replace(needle, needle + "\n          select_proxy.value = '1';", 1)

style = r"""
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#101510">
    <meta name="description" content="NEXORA: explora, recolecta, construye y crea tu propio mundo.">
    <style>
      :root { color-scheme: dark; }
      * { box-sizing: border-box; }
      body.nexora-page {
        min-height: 100vh; margin: 0; padding: 28px 16px 40px;
        color: #edf1e9; background:
          radial-gradient(ellipse at 50% 0%, rgba(88,119,75,.28), transparent 48%),
          radial-gradient(ellipse at 15% 90%, rgba(37,66,49,.20), transparent 42%),
          #101510;
        font-family: Inter, ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif;
      }
      #temporary_console {
        width: min(760px, 100%); margin: 0 auto 16px; padding: 10px 14px;
        max-height: 105px; overflow: auto; border: 1px solid #303c32;
        border-radius: 12px; background: rgba(7,11,8,.72);
        color: #9caf9b !important; font: 11px/1.35 ui-monospace, monospace;
      }
      #launch_form {
        width: min(640px, 100%); margin: 4vh auto 0; padding: 34px 36px;
        border: 1px solid rgba(168,190,151,.24); border-radius: 22px;
        background: linear-gradient(145deg, rgba(32,43,33,.97), rgba(17,24,18,.97));
        box-shadow: 0 28px 90px rgba(0,0,0,.48);
        color: #e9efe4 !important;
      }
      #launch_form::before {
        content: "NEXORA"; display: block; margin: 0 0 5px;
        color: #d8e5c9; font-size: clamp(38px, 8vw, 58px);
        font-weight: 900; letter-spacing: .22em; text-align: center;
      }
      #launch_form::after {
        content: "UN MUNDO POR DESCUBRIR"; display: block;
        margin: 0 0 30px; color: #98ad8b; font-size: 11px;
        font-weight: 700; letter-spacing: .30em; text-align: center;
      }
      #launch_form hr { border: 0; border-top: 1px solid #344334; margin: 20px 0; }
      #launch_form b { display: block; margin: 13px 0 8px; color: #cfddc2; font-size: 11px; letter-spacing: .14em; }
      #launch_form select {
        display: block; width: 100%; height: 45px; padding: 0 13px;
        border: 1px solid #52664e; border-radius: 10px;
        color: #f0f4ec; background: #182219; font-size: 14px;
      }
      #launch_form button#launch {
        display: block; width: 100% !important; height: 54px !important; min-height: 54px; margin: 24px 0 10px;
        border: 1px solid #c1d4a9; border-radius: 11px;
        color: #172015; background: linear-gradient(135deg, #d6e5bd, #a9c28f);
        font-size: 15px !important; font-weight: 900; letter-spacing: .13em;
        cursor: pointer; box-shadow: 0 8px 26px rgba(117,151,91,.2);
      }
      #launch_form button#launch:hover { filter: brightness(1.08); transform: translateY(-1px); }
      #launch_form .nexora-instructions {
        margin: 18px 0 0; color: #a8b5a0; font-size: 12px; line-height: 1.6; text-align: center;
      }
      .server-section { display: none !important; }
      #join_form { width: min(640px, 100%); margin: 8vh auto; padding: 26px; }
      @media (max-width: 560px) {
        body.nexora-page { padding: 14px 10px 28px; }
        #launch_form { margin-top: 2vh; padding: 26px 20px; }
        #launch_form::after { letter-spacing: .18em; }
      }
    </style>
"""
html = html.replace('</head>', style + '\n  </head>', 1)
html = html.replace(
    '<button id="launch" style="width: 300px; height: 50px; font-size: 20pt;">ENTRAR A NEXORA</button>',
    '<button id="launch" style="width: 300px; height: 50px; font-size: 20pt;">ENTRAR A NEXORA</button>'
    '<p class="nexora-instructions">Al entrar, crea un mundo nuevo. NEXORA estará seleccionado para comenzar tu aventura.</p>'
)
path.write_text(html, encoding="utf-8")
PY

# 5) Cabeceras necesarias para WebAssembly con hilos/SharedArrayBuffer.
# Funcionan en Netlify y Cloudflare Pages.
cat > "$site/_headers" <<'EOF'
/*
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin
EOF

cat > "$site/LEEME.txt" <<'EOF'
NEXORA - VERSION WEB

Esta carpeta contiene la pagina web lista para publicar.
Sube TODO el contenido de esta carpeta a un alojamiento estatico compatible
con los encabezados COOP/COEP (por ejemplo, Netlify o Cloudflare Pages).

Archivo principal: index.html
No cambies de carpeta engine ni de carpeta engine/packs.
El archivo _headers es necesario para el aislamiento del navegador.

Al abrir la pagina:
1. Pulsa ENTRAR A NEXORA.
2. En el menu del juego, selecciona Un jugador.
3. Crea un mundo nuevo. NEXORA aparecera como juego seleccionado.
EOF

# 6) Verificar los tres paquetes en el formato que realmente consume Luanti-WASM.
for pack in base certs nexora; do
  test -s "$site/engine/packs/$pack.pack"
  zstd -t "$site/engine/packs/$pack.pack"
done
# Evitar SIGPIPE: grep -q puede cerrar el pipe antes de que tar termine,
# y con pipefail eso marca como fallida una compilacion que ya genero los packs.
tar --zstd -tf "$site/engine/packs/base.pack" > "$stage/base.contents.txt"
tar --zstd -tf "$site/engine/packs/nexora.pack" > "$stage/nexora.contents.txt"
tar --zstd -tf "$site/engine/packs/certs.pack" > "$stage/certs.contents.txt"
grep -q 'luanti/builtin/mainmenu/init.lua' "$stage/base.contents.txt"
grep -q 'luanti/games/nexora/game.conf' "$stage/nexora.contents.txt"
grep -q 'etc/ssl/certs/ca-certificates.crt' "$stage/certs.contents.txt"
test -s "$site/engine/luanti.js"
test -s "$site/engine/luanti.wasm"
test -s "$site/engine/launcher.js"
test -s "$site/engine/worker.js"
test -s "$site/engine/lockworker.js"

echo "NEXORA WEB SITE READY"
find "$site" -type f -printf '%P %s bytes\n' | sort
, catalog_text, re.M)
if len(entries) != 76:
    raise SystemExit(f"El catalogo debe tener 76 entradas; se encontraron {len(entries)}.")
texture_dir.mkdir(parents=True, exist_ok=True)

def png_chunk(kind, payload):
    return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", zlib.crc32(kind + payload) & 0xffffffff)

ihdr = struct.pack(">IIBBBBB", 16, 16, 8, 3, 0, 0, 0)
for index, (category, item_id) in enumerate(entries):
    tile_x = (index % 10) * 16
    tile_y = (index // 10) * 16
    scanlines = bytearray()
    for y in range(16):
        scanlines.append(0)
        scanlines.extend(rows[tile_y + y][tile_x:tile_x + 16])
    chunks = [png_chunk(b"IHDR", ihdr), png_chunk(b"PLTE", palette)]
    if transparency is not None:
        chunks.append(png_chunk(b"tRNS", transparency))
    chunks.append(png_chunk(b"IDAT", zlib.compress(bytes(scanlines), 9)))
    chunks.append(png_chunk(b"IEND", b""))
    out = texture_dir / f"nexora_{category}_{item_id}.png"
    out.write_bytes(b"\x89PNG\r\n\x1a\n" + b"".join(chunks))

generated = list(texture_dir.glob("nexora_*.png"))
if len(generated) != 76:
    raise SystemExit(f"Se generaron {len(generated)} texturas; se esperaban 76.")
print(f"Texturas NEXORA extraidas: {len(generated)} PNG de 16x16 px.")
PY

inst=$work/minetest-wasm/build/luanti-install
stage=$work/stage
site=$here/site
rm -rf "$stage" "$site"
mkdir -p "$stage/base/luanti" "$stage/certs/etc/ssl/certs" \
  "$stage/nexora/luanti/games/nexora" "$site/engine/packs"

# 1) Paquete base: el lanzador lo instala en /luanti.
cp -a "$inst"/. "$stage/base/luanti/"
rm -rf "$stage/base/luanti/bin" "$stage/base/luanti/unix"
mkdir -p "$stage/base/luanti/bin" "$stage/base/luanti/cache" "$stage/base/luanti/games"
echo "This is here to ensure bin exists" > "$stage/base/luanti/bin/readme.txt"
printf 'update_last_checked = disabled\nno_mtg_notification = true\nno_keycode_migration_warning = true\n' \
  > "$stage/base/luanti/cache/common.conf"
tar -C "$stage/base" -cf "$stage/base.tar" .
zstd --ultra -22 -f "$stage/base.tar" -o "$site/engine/packs/base.pack"

# 2) Certificados TLS: este paquete se instala fuera de /luanti.
cp /etc/ssl/certs/ca-certificates.crt "$stage/certs/etc/ssl/certs/ca-certificates.crt"
tar -C "$stage/certs" -cf "$stage/certs.tar" .
zstd --ultra -19 -f "$stage/certs.tar" -o "$site/engine/packs/certs.pack"

# 3) Juego NEXORA: se instala exactamente en /luanti/games/nexora.
cp -a "$nexora_dir"/. "$stage/nexora/luanti/games/nexora/"
tar -C "$stage/nexora" -cf "$stage/nexora.tar" .
zstd --ultra -19 -f "$stage/nexora.tar" -o "$site/engine/packs/nexora.pack"

# 4) Lanzador web original de Luanti-WASM, fijado a la misma revision del motor.
cp "$work/minetest-wasm/static/index.html" "$site/index.html"
cp "$work/minetest-wasm/static/launcher.js" "$site/engine/launcher.js"
cp "$work/minetest-wasm/static/worker.js" "$site/engine/worker.js"
cp "$work/minetest-wasm/static/lockworker.js" "$site/engine/lockworker.js"
cp "$here/luanti.js" "$here/luanti.wasm" "$site/engine/"

# Ajustar referencias de recursos y aplicar la identidad NEXORA sin modificar el motor.
sed -i "s/%__RELEASE_UUID__%/engine/g" "$site/index.html" "$site/engine/launcher.js"
python3 - "$site/index.html" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
html = path.read_text(encoding="utf-8")
html = html.replace('<html lang="en-us">', '<html lang="es">')
html = html.replace('<title>Luanti for the Web</title>', '<title>NEXORA | Mundo abierto</title>')
html = html.replace('<body style="background-color: black">', '<body class="nexora-page">')
html = html.replace('<b>Select Network Proxy:</b>', '<b>REGIÓN DE CONEXIÓN</b>')
html = html.replace('<b>Select language:</b>', '<b>IDIOMA</b>')
html = html.replace('Launch Luanti', 'ENTRAR A NEXORA')
html = html.replace('Run Server In Browser', 'Servidor experimental')
html = html.replace('Launch Server', 'Iniciar servidor')

# Mantener los elementos técnicos que espera el lanzador, pero ocultar el
# modo servidor hasta que NEXORA tenga su propio servicio multijugador.
html = html.replace(
    '<b style="font-size: 20pt;">Servidor experimental</b>',
    '<div class="server-section"><b style="font-size: 20pt;">Servidor experimental</b>'
)
import re
html, closing_count = re.subn(
    r'(<button id="launch_server"[^>]*>Iniciar servidor</button>)',
    r'\1</div>',
    html,
    count=1
)
if closing_count != 1 or '<div class="server-section">' not in html:
    raise SystemExit("No se pudo ocultar el bloque de servidor sin romper el HTML.")

# El jugador entra al menú con NEXORA ya instalado y seleccionado para crear mundo.
needle = "const proxy = PROXIES[proxyIndex][0];\n              wipePage();"
replacement = (
    "const proxy = PROXIES[proxyIndex][0];\n"
    "              args.gameid = 'nexora';\n"
    "              mtl.overrideConf('menu_last_game', 'nexora');\n"
    "              wipePage();"
)
if needle not in html:
    raise SystemExit("No se encontro el punto seguro para seleccionar NEXORA en el lanzador.")
html = html.replace(needle, replacement, 1)

# Elegir por defecto el proxy sudamericano.
needle = "select_proxy.appendChild(opt);"
if needle not in html:
    raise SystemExit("No se encontro el selector de region.")
html = html.replace(needle, needle + "\n          select_proxy.value = '1';", 1)

style = r"""
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="theme-color" content="#101510">
    <meta name="description" content="NEXORA: explora, recolecta, construye y crea tu propio mundo.">
    <style>
      :root { color-scheme: dark; }
      * { box-sizing: border-box; }
      body.nexora-page {
        min-height: 100vh; margin: 0; padding: 28px 16px 40px;
        color: #edf1e9; background:
          radial-gradient(ellipse at 50% 0%, rgba(88,119,75,.28), transparent 48%),
          radial-gradient(ellipse at 15% 90%, rgba(37,66,49,.20), transparent 42%),
          #101510;
        font-family: Inter, ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif;
      }
      #temporary_console {
        width: min(760px, 100%); margin: 0 auto 16px; padding: 10px 14px;
        max-height: 105px; overflow: auto; border: 1px solid #303c32;
        border-radius: 12px; background: rgba(7,11,8,.72);
        color: #9caf9b !important; font: 11px/1.35 ui-monospace, monospace;
      }
      #launch_form {
        width: min(640px, 100%); margin: 4vh auto 0; padding: 34px 36px;
        border: 1px solid rgba(168,190,151,.24); border-radius: 22px;
        background: linear-gradient(145deg, rgba(32,43,33,.97), rgba(17,24,18,.97));
        box-shadow: 0 28px 90px rgba(0,0,0,.48);
        color: #e9efe4 !important;
      }
      #launch_form::before {
        content: "NEXORA"; display: block; margin: 0 0 5px;
        color: #d8e5c9; font-size: clamp(38px, 8vw, 58px);
        font-weight: 900; letter-spacing: .22em; text-align: center;
      }
      #launch_form::after {
        content: "UN MUNDO POR DESCUBRIR"; display: block;
        margin: 0 0 30px; color: #98ad8b; font-size: 11px;
        font-weight: 700; letter-spacing: .30em; text-align: center;
      }
      #launch_form hr { border: 0; border-top: 1px solid #344334; margin: 20px 0; }
      #launch_form b { display: block; margin: 13px 0 8px; color: #cfddc2; font-size: 11px; letter-spacing: .14em; }
      #launch_form select {
        display: block; width: 100%; height: 45px; padding: 0 13px;
        border: 1px solid #52664e; border-radius: 10px;
        color: #f0f4ec; background: #182219; font-size: 14px;
      }
      #launch_form button#launch {
        display: block; width: 100% !important; height: 54px !important; min-height: 54px; margin: 24px 0 10px;
        border: 1px solid #c1d4a9; border-radius: 11px;
        color: #172015; background: linear-gradient(135deg, #d6e5bd, #a9c28f);
        font-size: 15px !important; font-weight: 900; letter-spacing: .13em;
        cursor: pointer; box-shadow: 0 8px 26px rgba(117,151,91,.2);
      }
      #launch_form button#launch:hover { filter: brightness(1.08); transform: translateY(-1px); }
      #launch_form .nexora-instructions {
        margin: 18px 0 0; color: #a8b5a0; font-size: 12px; line-height: 1.6; text-align: center;
      }
      .server-section { display: none !important; }
      #join_form { width: min(640px, 100%); margin: 8vh auto; padding: 26px; }
      @media (max-width: 560px) {
        body.nexora-page { padding: 14px 10px 28px; }
        #launch_form { margin-top: 2vh; padding: 26px 20px; }
        #launch_form::after { letter-spacing: .18em; }
      }
    </style>
"""
html = html.replace('</head>', style + '\n  </head>', 1)
html = html.replace(
    '<button id="launch" style="width: 300px; height: 50px; font-size: 20pt;">ENTRAR A NEXORA</button>',
    '<button id="launch" style="width: 300px; height: 50px; font-size: 20pt;">ENTRAR A NEXORA</button>'
    '<p class="nexora-instructions">Al entrar, crea un mundo nuevo. NEXORA estará seleccionado para comenzar tu aventura.</p>'
)
path.write_text(html, encoding="utf-8")
PY

# 5) Cabeceras necesarias para WebAssembly con hilos/SharedArrayBuffer.
# Funcionan en Netlify y Cloudflare Pages.
cat > "$site/_headers" <<'EOF'
/*
  Cross-Origin-Opener-Policy: same-origin
  Cross-Origin-Embedder-Policy: require-corp
  X-Content-Type-Options: nosniff
  Referrer-Policy: strict-origin-when-cross-origin
EOF

cat > "$site/LEEME.txt" <<'EOF'
NEXORA - VERSION WEB

Esta carpeta contiene la pagina web lista para publicar.
Sube TODO el contenido de esta carpeta a un alojamiento estatico compatible
con los encabezados COOP/COEP (por ejemplo, Netlify o Cloudflare Pages).

Archivo principal: index.html
No cambies de carpeta engine ni de carpeta engine/packs.
El archivo _headers es necesario para el aislamiento del navegador.

Al abrir la pagina:
1. Pulsa ENTRAR A NEXORA.
2. En el menu del juego, selecciona Un jugador.
3. Crea un mundo nuevo. NEXORA aparecera como juego seleccionado.
EOF

# 6) Verificar los tres paquetes en el formato que realmente consume Luanti-WASM.
for pack in base certs nexora; do
  test -s "$site/engine/packs/$pack.pack"
  zstd -t "$site/engine/packs/$pack.pack"
done
# Evitar SIGPIPE: grep -q puede cerrar el pipe antes de que tar termine,
# y con pipefail eso marca como fallida una compilacion que ya genero los packs.
tar --zstd -tf "$site/engine/packs/base.pack" > "$stage/base.contents.txt"
tar --zstd -tf "$site/engine/packs/nexora.pack" > "$stage/nexora.contents.txt"
tar --zstd -tf "$site/engine/packs/certs.pack" > "$stage/certs.contents.txt"
grep -q 'luanti/builtin/mainmenu/init.lua' "$stage/base.contents.txt"
grep -q 'luanti/games/nexora/game.conf' "$stage/nexora.contents.txt"
grep -q 'etc/ssl/certs/ca-certificates.crt' "$stage/certs.contents.txt"
test -s "$site/engine/luanti.js"
test -s "$site/engine/luanti.wasm"
test -s "$site/engine/launcher.js"
test -s "$site/engine/worker.js"
test -s "$site/engine/lockworker.js"

echo "NEXORA WEB SITE READY"
find "$site" -type f -printf '%P %s bytes\n' | sort
