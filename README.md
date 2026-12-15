# REI AYANAMI // Steam Millennium

Tema de **Rei Ayanami** (Neon Genesis Evangelion) para el cliente de Steam con
[Millennium](https://steambrew.app/): superficies azul marino, acentos cian,
rojo de Rei y arte de la Unidad-00. Basado en [SpaceTheme](https://github.com/SpaceTheme/Steam)
(MIT) con la paleta **REI ICE**.

Repositorio **autónomo**: solo contiene el tema y su instalador. No depende de
ningún otro dotfile.

![Vista previa](docs/banner.webp)

---

## Contenido

```
steam-rei-millennium/
├── install.sh          # instala, activa y (opcional) reinicia Steam
├── theme/              # tema ReiAyanami (skin.json, CSS, JS, assets)
├── docs/banner.webp
└── README.md
```

## Requisitos

- Steam para Linux (nativo o Flatpak).
- [Millennium](https://docs.steambrew.app/users/getting-started/installation):

  ```bash
  # Arch / CachyOS / Archcraft (AUR)
  yay -S millennium
  # o paru -S millennium
  ```

  También puedes usar el instalador oficial de Millennium.
- Steam **cerrado** es lo recomendado para que cargue el tema al abrir.

## Instalación en una línea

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

### Opciones

```bash
./install.sh                     # instalar y activar
./install.sh --dry-run           # ver qué haría, sin cambios
./install.sh --restart           # instalar + reiniciar Steam
./install.sh --steam-dir DIR     # instalación de Steam concreta
./install.sh --uninstall         # quitar el tema y restaurar el respaldo
```

## Activarlo a mano (si lo prefieres)

1. Copia `theme/` a:
   - Nativo: `~/.local/share/Steam/millennium/themes/ReiAyanami`
   - Flatpak: `~/.var/app/com.valvesoftware.Steam/data/Steam/millennium/themes/ReiAyanami`
2. Abre Steam → **Ajustes → Millennium → Themes** y elige **Rei Ayanami**.
3. Reinicia Steam (Millennium cachea los temas al arrancar).

## Solución de problemas

### El tema no se ve en la tienda ni en la comunidad

No es un fallo de la instalación: Valve aplica una **Content-Security-Policy**
en `store.steampowered.com` y `steamcommunity.com` que bloquea los scripts que
Millennium inyecta desde `millennium.host`. El CSS sí se aplica; las funciones
JavaScript de esas páginas no.

Opciones:

- Usa la biblioteca y las páginas del cliente (`steamloopback.host`), donde no
  hay CSP y el tema funciona completo.
- Instala el puente comunitario
  [millennium-csp-bridge](https://github.com/EastMG/millennium-csp-bridge)
  (extensión de Chromium vía Extendium) si quieres también el JS en tienda.

### Solo se aplica una parte del tema / la biblioteca se ve distinta

El tema está hecho para una versión concreta del cliente de Steam. Si Steam se
actualizó y cambió clases CSS:

1. Actualiza el tema (`git pull` y vuelve a ejecutar `./install.sh`).
2. Prueba la rama **beta** de Steam si el tema apunta a la UI nueva, o vuelve a
   **stable** si tu build no usa el «module build».
3. Reinicia Steam después de cualquier cambio; Millennium cachea los archivos.

### Millennium no aparece en Steam

Comprueba que está inyectado:

```bash
ls /usr/lib/millennium/libmillennium_x64.so
pgrep -af steamwebhelper | grep millennium
```

Si no aparece, reinstala Millennium y ejecuta `sudo millennium patch` si tu
paquete lo requiere.

### ¿Se puede romper algo?

No. Este repositorio solo copia archivos de tema y edita
`~/.config/millennium/config.json` (con respaldo `.bak-rei`). No toca juegos,
drivers, kernel, GPU ni la instalación de Steam. Para revertir:

```bash
./install.sh --uninstall
```

o restaura `~/.config/millennium/config.json.bak-rei`.

## Créditos y licencia

- Tema base: [SpaceTheme](https://github.com/SpaceTheme/Steam) © SpaceTheme,
  licencia MIT.
- Adaptación Rei Ayanami / REI ICE: YepezGD.
- El archivo `theme/LICENSE` conserva la licencia MIT original.
