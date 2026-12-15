#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════
#  REI AYANAMI // Steam Millennium theme
#
#  Copia el tema a la carpeta de Millennium y lo deja activo.
#  No modifica juegos, drivers, GPU ni la instalación de Steam.
#
#  Uso:
#    ./install.sh                # instalar y dejar el tema activo
#    ./install.sh --dry-run      # mostrar qué haría, sin cambios
#    ./install.sh --restart      # ademas cerrar y abrir Steam
#    ./install.sh --steam-dir DIR
#    ./install.sh --uninstall    # quitar el tema y restaurar el respaldo
# ═══════════════════════════════════════════════════════════════════════
set -euo pipefail

THEME_NAME="ReiAyanami"
THEME_DISPLAY="Rei Ayanami"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
THEME_SRC="$HERE/theme"

# Si se ejecuta con `bash -c "$(curl ...)"`, no hay theme/ junto al script:
# se clona el repositorio en caché y se reintenta desde allí.
if [ ! -f "$THEME_SRC/skin.json" ]; then
    REPO_URL="https://github.com/YepezGD/steam-rei-millennium.git"
    BOOT_SRC="${REI_STEAM_SRC:-${XDG_CACHE_HOME:-$HOME/.cache}/steam-rei-millennium}"
    if [ ! -f "$BOOT_SRC/theme/skin.json" ]; then
        command -v git >/dev/null 2>&1 || {
            printf 'Falta git para descargar el tema. Instala git o clona el repositorio a mano.\n' >&2
            exit 1
        }
        printf '[rei-steam] Descargando el tema en %s ...\n' "$BOOT_SRC"
        rm -rf "$BOOT_SRC"
        git clone --depth 1 "$REPO_URL" "$BOOT_SRC" >/dev/null 2>&1 || {
            printf 'No se pudo clonar %s\n' "$REPO_URL" >&2
            exit 1
        }
    fi
    exec bash "$BOOT_SRC/install.sh" "$@"
fi

C_RESET='\033[0m'; C_CYAN='\033[1;36m'; C_YEL='\033[1;33m'
C_RED='\033[1;31m'; C_DIM='\033[2m'; C_OK='\033[1;32m'
log()  { printf "${C_CYAN}[rei-steam]${C_RESET} %s\n" "$*"; }
ok()   { printf "${C_OK}[   ok   ]${C_RESET} %s\n" "$*"; }
warn() { printf "${C_YEL}[  aviso ]${C_RESET} %s\n" "$*"; }
say()  { printf "${C_DIM}           %s${C_RESET}\n" "$*"; }
die()  { printf "${C_RED}[  error ]${C_RESET} %s\n" "$*" >&2; exit 1; }

DRY=0
RESTART=0
UNINSTALL=0
STEAM_DIR_OVERRIDE=""

usage() {
    cat <<'EOF'
REI AYANAMI // tema de Steam para Millennium

Uso:
  ./install.sh [opciones]

Opciones:
  --dry-run          Muestra lo que haria sin modificar nada
  --restart          Cierra y vuelve a abrir Steam al terminar
  --steam-dir DIR    Usa una instalacion concreta de Steam
  --uninstall        Quita el tema y restaura el respaldo anterior
  -h, --help         Esta ayuda

No toca juegos, drivers, kernel ni la GPU: solo el tema visual de Steam.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run)     DRY=1 ;;
        --restart)     RESTART=1 ;;
        --uninstall)   UNINSTALL=1 ;;
        --steam-dir)   shift; STEAM_DIR_OVERRIDE="${1:-}" ;;
        --steam-dir=*) STEAM_DIR_OVERRIDE="${1#*=}" ;;
        -h|--help)     usage; exit 0 ;;
        *) die "Opcion desconocida: $1 (usa --help)" ;;
    esac
    shift
done

[ -d "$THEME_SRC" ] || die "No se encontro la carpeta theme/ junto a install.sh."
[ -f "$THEME_SRC/skin.json" ] || die "Falta theme/skin.json; el repositorio esta incompleto."

# ── Localizar Steam y Millennium ───────────────────────────────────────
find_steam() {
    local candidates=()
    [ -n "$STEAM_DIR_OVERRIDE" ] && candidates+=("$STEAM_DIR_OVERRIDE")
    candidates+=(
        "${REI_STEAM_DIR:-}"
        "$HOME/.local/share/Steam"
        "$HOME/.steam/steam"
        "$HOME/.steam/root"
        "$HOME/.var/app/com.valvesoftware.Steam/data/Steam"
        "$HOME/.var/app/com.valvesoftware.Steam/.local/share/Steam"
    )
    local c
    for c in "${candidates[@]}"; do
        [ -n "$c" ] || continue
        if [ -d "$c" ] && { [ -d "$c/steamapps" ] || [ -f "$c/steam.sh" ]; }; then
            printf '%s\n' "$c"
            return 0
        fi
    done
    return 1
}

STEAM_DIR="$(find_steam || true)"
[ -n "$STEAM_DIR" ] || die "No se encontro una instalacion de Steam. Usa --steam-dir DIR."
STEAM_DIR="$(cd "$STEAM_DIR" && pwd)"

IS_FLATPAK=0
case "$STEAM_DIR" in
    *"/.var/app/com.valvesoftware.Steam/"*) IS_FLATPAK=1 ;;
esac

if [ "$IS_FLATPAK" -eq 1 ]; then
    CONFIG_DIR="$HOME/.var/app/com.valvesoftware.Steam/.config/millennium"
else
    CONFIG_DIR="$HOME/.config/millennium"
fi

log "Steam: $STEAM_DIR"
say "Millennium config: $CONFIG_DIR/config.json"

millennium_present() {
    [ -d "$CONFIG_DIR" ] && return 0
    [ -f /usr/lib/millennium/libmillennium_x64.so ] && return 0
    [ -e "$STEAM_DIR/linux64/libmillennium_x64.so" ] && return 0
    [ -e "$STEAM_DIR/ubuntu12_64/libmillennium_hhx64.so" ] && return 0
    command -v millennium >/dev/null 2>&1 && return 0
    return 1
}

if ! millennium_present; then
    warn "No se detecto Millennium."
    say "Instalalo primero (Arch/Archcraft: 'yay -S millennium' o el instalador oficial):"
    say "  https://docs.steambrew.app/users/getting-started/installation"
    say "Luego vuelve a ejecutar ./install.sh"
    exit 1
fi

THEMES_DIR="$STEAM_DIR/millennium/themes"
THEME_DEST="$THEMES_DIR/$THEME_NAME"
BACKUP_ROOT="$HOME/.local/share/rei-millennium-backups"

# ── Desinstalar ────────────────────────────────────────────────────────
if [ "$UNINSTALL" -eq 1 ]; then
    log "Quitando el tema $THEME_DISPLAY..."
    if [ "$DRY" -eq 1 ]; then
        say "borraria $THEME_DEST"
    else
        rm -rf "$THEME_DEST"
    fi
    if [ -f "$CONFIG_DIR/config.json" ] && command -v python3 >/dev/null 2>&1; then
        [ "$DRY" -eq 1 ] || cp -f "$CONFIG_DIR/config.json" "$CONFIG_DIR/config.json.bak-rei-uninstall"
        if [ "$DRY" -eq 0 ]; then
            python3 - "$CONFIG_DIR/config.json" <<'PY'
import json, sys
path = sys.argv[1]
with open(path, encoding="utf-8") as fh:
    data = json.load(fh)
themes = data.setdefault("themes", {})
if themes.get("activeTheme") == "ReiAyanami":
    themes["activeTheme"] = "Steam" if "Steam" in themes.get("conditions", {}) else ""
themes.get("conditions", {}).pop("ReiAyanami", None)
themes.get("themeColors", {}).pop("ReiAyanami", None)
with open(path, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=4, ensure_ascii=False)
    fh.write("\n")
PY
        fi
        ok "Tema desactivado en config.json."
    fi
    ok "Tema eliminado. Reinicia Steam para ver el cambio."
    exit 0
fi

# ── Instalar tema ──────────────────────────────────────────────────────
log "Instalando $THEME_DISPLAY en $THEME_DEST ..."
if [ "$DRY" -eq 1 ]; then
    say "copiaria theme/ -> $THEME_DEST"
else
    mkdir -p "$THEMES_DIR"
    if [ -d "$THEME_DEST" ]; then
        stamp="$(date +%Y%m%d-%H%M%S)"
        mkdir -p "$BACKUP_ROOT/$stamp"
        cp -a "$THEME_DEST" "$BACKUP_ROOT/$stamp/$THEME_NAME"
        say "respaldo del tema anterior: $BACKUP_ROOT/$stamp/$THEME_NAME"
    fi
    rm -rf "$THEME_DEST"
    mkdir -p "$THEME_DEST"
    cp -a "$THEME_SRC/." "$THEME_DEST/"
    ok "Tema copiado."
fi

# ── Activar en config.json ─────────────────────────────────────────────
log "Activando el tema en Millennium..."
if [ "$DRY" -eq 1 ]; then
    say "pondria activeTheme=$THEME_NAME y habilitaria estilos/scripts"
else
    mkdir -p "$CONFIG_DIR"
    if [ ! -f "$CONFIG_DIR/config.json" ]; then
        printf '{}\n' > "$CONFIG_DIR/config.json"
    else
        [ -f "$CONFIG_DIR/config.json.bak-rei" ] || cp -f "$CONFIG_DIR/config.json" "$CONFIG_DIR/config.json.bak-rei"
    fi

    if command -v python3 >/dev/null 2>&1; then
        python3 - "$CONFIG_DIR/config.json" "$THEME_DEST/skin.json" "$THEME_NAME" <<'PY'
import json, re, sys

config_path, skin_path, theme_name = sys.argv[1], sys.argv[2], sys.argv[3]

try:
    with open(config_path, encoding="utf-8") as fh:
        data = json.load(fh)
except Exception:
    data = {}

with open(skin_path, encoding="utf-8") as fh:
    skin = json.load(fh)

general = data.setdefault("general", {})
general["injectCSS"] = True
general["injectJavascript"] = True

themes = data.setdefault("themes", {})
themes["activeTheme"] = theme_name
themes["allowedStyles"] = True
themes["allowedScripts"] = True

# Condiciones del tema: parte de los valores por defecto de skin.json.
conditions = themes.setdefault("conditions", {})
reitheme = conditions.setdefault(theme_name, {})
for name, spec in (skin.get("Conditions") or {}).items():
    if name in reitheme:
        continue
    if isinstance(spec, dict) and "slider" in spec:
        reitheme[name] = spec["slider"].get("default", spec.get("default"))
    else:
        reitheme[name] = spec.get("default", "no")

# Colores del tema (--st-*) leidos de src/css/root.css.
colors = themes.setdefault("themeColors", {}).setdefault(theme_name, {})
root_css = skin.get("RootColors")
if isinstance(root_css, str):
    css_path = skin_path.rsplit("/", 1)[0] + "/" + root_css.lstrip("./")
    try:
        with open(css_path, encoding="utf-8") as fh:
            css = fh.read()
        for var, value in re.findall(r"(--st-[a-z0-9-]+)\s*:\s*([^;]+);", css):
            value = " ".join(value.split())
            if value and "url(" not in value:
                colors.setdefault(var, value)
    except OSError:
        pass

with open(config_path, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=4, ensure_ascii=False)
    fh.write("\n")
PY
        ok "Configuración actualizada: activeTheme=$THEME_NAME."
    else
        warn "python3 no está instalado; activa el tema a mano en Ajustes > Millennium > Themes."
    fi
fi

# ── Reiniciar Steam (opcional) ─────────────────────────────────────────
steam_cmd() {
    if [ "$IS_FLATPAK" -eq 1 ]; then
        printf '%s\n' "flatpak run com.valvesoftware.Steam"
    elif command -v steam >/dev/null 2>&1; then
        printf '%s\n' "steam"
    else
        printf '%s\n' "$STEAM_DIR/steam.sh"
    fi
}

if [ "$RESTART" -eq 1 ]; then
    if pgrep -x steam >/dev/null 2>&1; then
        log "Cerrando Steam..."
        if [ "$DRY" -eq 1 ]; then
            say "ejecutaria: $(steam_cmd) -shutdown"
        else
            $(steam_cmd) -shutdown >/dev/null 2>&1 || true
            for _ in $(seq 1 30); do
                pgrep -x steam >/dev/null 2>&1 || break
                sleep 1
            done
        fi
    fi
    if [ "$DRY" -eq 1 ]; then
        say "abriria Steam de nuevo"
    else
        log "Abriendo Steam..."
        setsid nohup $(steam_cmd) >/dev/null 2>&1 </dev/null &
        ok "Steam iniciado."
    fi
fi

printf '\n'
ok "Tema $THEME_DISPLAY instalado y activo."
say "Si Steam estaba abierto, reinícialo para que Millennium cargue el tema:"
say "  ./install.sh --restart"
say "También puedes activarlo desde Ajustes > Millennium > Themes."
say "El tema no se ve en la tienda/comunidad: es una restricción CSP de Valve;"
say "consulta el apartado «Solución de problemas» del README."
exit 0
