#!/bin/bash
# Exporta dos versiones de prueba y comprueba que la vieja se descarga, instala y abre la nueva.
# Uso: update_e2e.sh <godot> <proyecto> <Windows|Linux> <carpeta de trabajo que no exista>
# Las plantillas de exportación se buscan donde siempre. Usa el puerto 8099.
set -eu
GODOT=$1; PROJECT=$2; OS_NAME=$3; W=$4
[ ! -e "$W" ] || { echo "$W ya existe"; exit 1; }
mkdir -p "$W/web" "$W/datos"; W=$(cd "$W" && pwd)
PY=$(command -v python3 || command -v python)
if [ "$OS_NAME" = Windows ]; then EXE=GLORP.exe; PACK=GLORP-windows.zip; native() { cygpath -m "$1"; }; PY=python
else EXE=GLORP.x86_64; PACK=GLORP-linux.tar.gz; native() { echo "$1"; }; fi

cp -r "$PROJECT" "$W/p"; cp "$W/p/tests/tools/update_e2e_driver.gd" "$W/p/src/e2e_driver.gd"
sed -i 's|^Updater=.*|&\nE2e="*res://src/e2e_driver.gd"|' "$W/p/project.godot"
"$GODOT" --headless --path "$(native "$W/p")" --import > "$W/import.log" 2>&1 || true
for v in 0.0.1 0.0.2; do
	mkdir -p "$W/$v/GLORP"
	sed -i "s|^config/version=.*|config/version=\"$v\"|" "$W/p/project.godot"
	"$GODOT" --headless --path "$(native "$W/p")" --export-release $OS_NAME "$(native "$W/$v/GLORP/$EXE")" > "$W/export_$v.log" 2>&1
	test -s "$W/$v/GLORP/$EXE"; test -s "$W/$v/GLORP/GLORP.pck"; chmod +x "$W/$v/GLORP/$EXE"
	echo "licencia $v" > "$W/$v/GLORP/GODOT_LICENSE.txt"
done
(cd "$W" && "$PY" - "$PACK" <<'P'
import hashlib, json, os, sys, tarfile, zipfile
pack = sys.argv[1]
if pack.endswith("zip"):
    with zipfile.ZipFile("web/" + pack, "w", zipfile.ZIP_DEFLATED, compresslevel=1) as z:
        for f in os.listdir("0.0.2/GLORP"): z.write("0.0.2/GLORP/" + f, "GLORP/" + f)
else:
    with tarfile.open("web/" + pack, "w:gz", compresslevel=1) as t: t.add("0.0.2/GLORP", "GLORP")
raw = open("web/" + pack, "rb").read()
json.dump({"tag_name": "v0.0.2", "draft": False, "prerelease": False, "body": "Prueba", "published_at": "2026-12-27T00:00:00Z",
    "assets": [{"name": pack, "state": "uploaded", "size": len(raw), "digest": "sha256:" + hashlib.sha256(raw).hexdigest(),
    "browser_download_url": "http://127.0.0.1:8099/" + pack}]}, open("web/latest.json", "w"))
P
)
# Carpeta y nombre como los puede tener un jugador
HOME_DIR="$W/Mis juegos ñ"; mkdir "$HOME_DIR"; cp "$W/0.0.1/GLORP/"* "$HOME_DIR/"
NAME="Mi GLORP.${EXE##*.}"; mv "$HOME_DIR/$EXE" "$HOME_DIR/$NAME"; mv "$HOME_DIR/GLORP.pck" "$HOME_DIR/Mi GLORP.pck"
echo "no tocar" > "$HOME_DIR/apuntes.txt"
"$PY" -m http.server 8099 --bind 127.0.0.1 --directory "$(native "$W/web")" > "$W/web.log" 2>&1 & WEB=$!
trap 'kill $WEB 2>/dev/null || true' EXIT
if [ "$OS_NAME" = Windows ]; then export APPDATA="$(cygpath -w "$W/datos")"; DATA="$W/datos/Godot/app_userdata/GLORP"
else export XDG_DATA_HOME="$W/datos"; DATA="$W/datos/godot/app_userdata/GLORP"; fi
"$HOME_DIR/$NAME" > "$W/juego.log" 2>&1 || true
for i in $(seq 90); do grep -q "^fin\|^FALLO" "$DATA/e2e.log" 2>/dev/null && break; sleep 1; done
sleep 2
echo "--- pasos"; cat "$DATA/e2e.log"; echo "--- carpeta"; ls -la "$HOME_DIR"
ok() { if eval "$2"; then echo "[OK] $1"; else echo "[FAIL] $1"; BAD=1; fi; }
BAD=0
ok "termina en la versión nueva" 'grep -q "^fin 0.0.2" "$DATA/e2e.log"'
ok "el juego sabe que se actualizó" 'grep -q "actualizado=0.0.2" "$DATA/e2e.log"'
ok "el ejecutable es el nuevo y conserva su nombre" 'cmp -s "$HOME_DIR/$NAME" "$W/0.0.2/GLORP/$EXE" && [ ! -e "$HOME_DIR/$EXE" ]'
ok "el paquete es el nuevo" 'cmp -s "$HOME_DIR/Mi GLORP.pck" "$W/0.0.2/GLORP/GLORP.pck"'
ok "las licencias se renuevan" 'grep -q 0.0.2 "$HOME_DIR/GODOT_LICENSE.txt"'
ok "los archivos ajenos siguen" 'grep -q "no tocar" "$HOME_DIR/apuntes.txt" && [ "$(ls "$HOME_DIR" | wc -l)" = 4 ]'
ok "el personaje sigue" '[ "$(ls "$DATA/characters" | grep -c "json$")" = 1 ]'
ok "no queda la copia temporal" '[ ! -e "$DATA/actualizacion" ]'
ok "sin errores de script" '! grep -rq "SCRIPT ERROR" "$DATA/logs" "$W/juego.log"'
exit $BAD
