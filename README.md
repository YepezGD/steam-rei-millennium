# REI AYANAMI // Steam Millennium

Tema de **Rei Ayanami** (Neon Genesis Evangelion) para el cliente de Steam con
[Millennium](https://steambrew.app/): superficies azul marino, acentos cian,
rojo de Rei y arte de la Unidad-00. Basado en [SpaceTheme](https://github.com/SpaceTheme/Steam)
(MIT) con la paleta **REI ICE**.

Funciona en **Linux** (Steam nativo o Flatpak) y **Windows** (Steam nativo).
Repositorio **autónomo**: solo contiene el tema y sus instaladores. No depende de
ningún otro dotfile.

![Vista previa](docs/banner.webp)

---

## Contenido

```
steam-rei-millennium/
├── install.sh          # instalador para Linux
├── install.ps1         # instalador para Windows (PowerShell 5.1+)
├── theme/              # tema ReiAyanami (skin.json, CSS, JS, assets)
├── docs/banner.webp
└── README.md
```

## Requisitos

- Steam (Linux nativo/Flatpak o Windows).
- [Millennium](https://docs.steambrew.app/users/getting-started/installation):

  ```bash
  # Linux: Arch / CachyOS / Archcraft (AUR)
  yay -S millennium
  # o paru -S millennium
  ```

  En Windows usa el instalador oficial de <https://steambrew.app/>.
- Steam **cerrado** es lo recomendado para que cargue el tema al abrir.

## Instalación en Linux

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/YepezGD/steam-rei-millennium/main/install.sh)"
```

O clona el repositorio:

```bash
git clone https://github.com/YepezGD/steam-rei-millennium.git
cd steam-rei-millennium
./install.sh --restart
```

El instalador:

1. Detecta tu instalación de Steam (nativa o Flatpak).
2. Copia el tema en `…/Steam/millennium/themes/ReiAyanami`.
3. Respalda el tema anterior en `~/.local/share/rei-millennium-backups/`.
4. Marca `activeTheme: "ReiAyanami"` y habilita estilos/scripts en
   `~/.config/millennium/config.json` (o su equivalente en Flatpak).
5. Con `--restart`, cierra y vuelve a abrir Steam.

### Opciones (Linux)

```bash
./install.sh                     # instalar y activar
./install.sh --dry-run           # ver qué haría, sin cambios
./install.sh --restart           # instalar + reiniciar Steam
./install.sh --steam-dir DIR     # instalación de Steam concreta
./install.sh --uninstall         # quitar el tema y restaurar el respaldo
```

## Instalación en Windows

Abre **PowerShell** (no hace falta administrador) y ejecuta:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/YepezGD/steam-rei-millennium/main/install.ps1 | iex"
```

Si quieres pasar opciones al instalador de una línea:

```powershell
$s = irm https://raw.githubusercontent.com/YepezGD/steam-rei-millennium/main/install.ps1
& ([scriptblock]::Create($s)) -Restart
```

O clona el repositorio y ejecútalo directamente:

```powershell
git clone https://github.com/YepezGD/steam-rei-millennium.git
cd steam-rei-millennium
powershell -ExecutionPolicy Bypass -File .\install.ps1 -Restart
```

El instalador de Windows:

1. Localiza Steam en el registro (`HKCU\Software\Valve\Steam\SteamPath` y
   `HKLM\...\Valve\Steam\InstallPath`) y en las rutas por defecto
   `C:\Program Files (x86)\Steam` y `C:\Program Files\Steam`.
2. Copia el tema en `%STEAM%\millennium\themes\ReiAyanami`.
3. Respalda el tema anterior en `%LOCALAPPDATA%\rei-millennium-backups\`.
4. Actualiza `%STEAM%\millennium\config\config.json` (o el antiguo
   `%STEAM%\millennium\config.json` si existe) sin perder tus otros temas.
5. Con `-Restart`, cierra y vuelve a abrir Steam.

### Opciones (Windows)

```powershell
.\install.ps1                    # instalar y activar
.\install.ps1 -DryRun            # ver qué haría, sin cambios
.\install.ps1 -Restart           # instalar + reiniciar Steam
.\install.ps1 -SteamDir 'D:\Steam'  # instalación de Steam concreta
.\install.ps1 -Uninstall         # quitar el tema y restaurar el respaldo
```

> El instalador de Windows está probado con PowerShell 7 y escrito para
> funcionar también con Windows PowerShell 5.1 (el que trae Windows 10/11).

## Activarlo a mano (si lo prefieres)

1. Copia `theme/` a la carpeta de temas de Millennium:
   - Linux nativo: `~/.local/share/Steam/millennium/themes/ReiAyanami`
   - Linux Flatpak: `~/.var/app/com.valvesoftware.Steam/data/Steam/millennium/themes/ReiAyanami`
   - Windows: `%STEAM%\millennium\themes\ReiAyanami`
     (por defecto `C:\Program Files (x86)\Steam\millennium\themes\ReiAyanami`)
2. Abre Steam → **Ajustes → Millennium → Themes** y elige **Rei Ayanami**.
3. Reinicia Steam (Millennium cachea los temas al arrancar).

## Solución de problemas

### El tema no se ve en la tienda ni en la comunidad

No es un fallo de la instalación: Valve aplica una **Content-Security-Policy**
en `store.steampowered.com` y `steamcommunity.com` que bloquea los scripts que
Millennium inyecta desde `millennium.host`. El CSS sí se aplica; las funciones
JavaScript de esas páginas no. Ocurre igual en Linux y en Windows.

Opciones:

- Usa la biblioteca y las páginas del cliente (`steamloopback.host`), donde no
  hay CSP y el tema funciona completo.
- Instala el puente comunitario
  [millennium-csp-bridge](https://github.com/EastMG/millennium-csp-bridge)
  (extensión de Chromium vía Extendium) si quieres también el JS en tienda.

### Solo se aplica una parte del tema / la biblioteca se ve distinta

El tema está hecho para una versión concreta del cliente de Steam. Si Steam se
actualizó y cambió clases CSS:

1. Actualiza el tema (`git pull` y vuelve a ejecutar el instalador).
2. Prueba la rama **beta** de Steam si el tema apunta a la UI nueva, o vuelve a
   **stable** si tu build no usa el «module build».
3. Reinicia Steam después de cualquier cambio; Millennium cachea los archivos.

### Millennium no aparece en Steam

Comprueba que está inyectado:

```bash
# Linux
ls /usr/lib/millennium/libmillennium_x64.so
pgrep -af steamwebhelper | grep millennium
```

```powershell
# Windows
Test-Path "$env:ProgramFiles(x86)\Steam\wsock32.dll"
Get-Process steamwebhelper | Select-Object Id, Path
```

Si no aparece, reinstala Millennium desde <https://steambrew.app/>. En Linux,
ejecuta `sudo millennium patch` si tu paquete lo requiere.

### El instalador no encuentra Steam en Windows

Pásale la ruta explícitamente:

```powershell
.\install.ps1 -SteamDir 'D:\SteamLibrary\Steam'
```

### ¿Se puede romper algo?

No. Este repositorio solo copia archivos de tema y edita el `config.json` de
Millennium (con respaldo `.bak-rei`). No toca juegos, drivers, kernel, GPU ni la
instalación de Steam. Para revertir:

```bash
./install.sh --uninstall        # Linux
```

```powershell
.\install.ps1 -Uninstall        # Windows
```

o restaura el `config.json.bak-rei` que queda junto al archivo original.

## Créditos y licencia

- Tema base: [SpaceTheme](https://github.com/SpaceTheme/Steam) © SpaceTheme,
  licencia MIT.
- Adaptación Rei Ayanami / REI ICE: YepezGD.
- El archivo `theme/LICENSE` conserva la licencia MIT original.
