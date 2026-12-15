#Requires -Version 5.1
<#
    REI AYANAMI // Steam Millennium theme (Windows / PowerShell)

    Copia el tema a la carpeta de Millennium y lo deja activo.
    No modifica juegos, drivers, GPU ni la instalación de Steam.

    Uso:
      .\install.ps1                 # instalar y dejar el tema activo
      .\install.ps1 -DryRun         # mostrar qué haría, sin cambios
      .\install.ps1 -Restart        # instalar y reiniciar Steam
      .\install.ps1 -SteamDir DIR   # instalación de Steam concreta
      .\install.ps1 -Uninstall      # quitar el tema y restaurar el respaldo
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$Restart,
    [switch]$Uninstall,
    [string]$SteamDir,
    [switch]$Help
)

$ErrorActionPreference = 'Stop'

$ThemeName    = 'ReiAyanami'
$ThemeDisplay = 'Rei Ayanami'

# ── Salida ──────────────────────────────────────────────────────────────
function Write-Log  { param([string]$Message) Write-Host "[rei-steam] $Message" -ForegroundColor Cyan }
function Write-Ok   { param([string]$Message) Write-Host "[   ok   ] $Message" -ForegroundColor Green }
function Write-Warn { param([string]$Message) Write-Host "[  aviso ] $Message" -ForegroundColor Yellow }
function Write-Say  { param([string]$Message) Write-Host "           $Message" -ForegroundColor DarkGray }
function Write-Die  { param([string]$Message) Write-Host "[  error ] $Message" -ForegroundColor Red; exit 1 }

function Show-Usage {
    Write-Host @"
REI AYANAMI // tema de Steam para Millennium (Windows)

Uso:
  .\install.ps1 [opciones]

Opciones:
  -DryRun           Muestra lo que haría sin modificar nada
  -Restart          Cierra y vuelve a abrir Steam al terminar
  -SteamDir DIR     Usa una instalación concreta de Steam
  -Uninstall        Quita el tema y restaura el respaldo anterior
  -Help             Esta ayuda

No toca juegos, drivers, kernel ni la GPU: solo el tema visual de Steam.
"@
}

if ($Help) { Show-Usage; exit 0 }

# ── Bootstrap cuando se ejecuta con irm | iex ───────────────────────────
# En ese modo no hay $PSScriptRoot ni theme\ junto al script: se descarga el
# repositorio en caché y se relanza desde allí.
$Here = if ($PSScriptRoot) { $PSScriptRoot } else { $null }
$ThemeSrc = if ($Here) { Join-Path $Here 'theme' } else { $null }

if (-not $ThemeSrc -or -not (Test-Path (Join-Path $ThemeSrc 'skin.json'))) {
    $RepoUrl = 'https://github.com/YepezGD/steam-rei-millennium/archive/refs/heads/main.zip'
    $CacheRoot = if ($env:LOCALAPPDATA) {
        Join-Path $env:LOCALAPPDATA 'steam-rei-millennium'
    } elseif ($env:XDG_CACHE_HOME) {
        Join-Path $env:XDG_CACHE_HOME 'steam-rei-millennium'
    } else {
        Join-Path ([System.IO.Path]::GetTempPath()) 'steam-rei-millennium'
    }
    $SourceDir = Join-Path $CacheRoot 'src'

    $RepoDir = Join-Path $SourceDir 'steam-rei-millennium-main'
    $Inner   = Join-Path $RepoDir 'install.ps1'

    # Se descarga siempre para no quedarse con una copia antigua en caché.
    Write-Log "Descargando el tema en $SourceDir ..."
    $Zip = Join-Path ([System.IO.Path]::GetTempPath()) 'steam-rei-millennium-main.zip'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $RepoUrl -OutFile $Zip -UseBasicParsing
        if (Test-Path $SourceDir) { Remove-Item $SourceDir -Recurse -Force }
        New-Item -ItemType Directory -Path $SourceDir -Force | Out-Null
        Expand-Archive -LiteralPath $Zip -DestinationPath $SourceDir -Force
        Remove-Item $Zip -Force -ErrorAction SilentlyContinue
    } catch {
        if (Test-Path $Inner) {
            Write-Warn "No se pudo actualizar el tema; se usa la copia en caché."
        } else {
            Write-Die "No se pudo descargar el repositorio: $($_.Exception.Message)"
        }
    }

    if (-not (Test-Path $Inner)) { Write-Die "El paquete descargado no contiene install.ps1." }

    $PassArgs = @{}
    if ($DryRun)    { $PassArgs['DryRun'] = $true }
    if ($Restart)   { $PassArgs['Restart'] = $true }
    if ($Uninstall) { $PassArgs['Uninstall'] = $true }
    if ($SteamDir)  { $PassArgs['SteamDir'] = $SteamDir }
    & $Inner @PassArgs
    exit $LASTEXITCODE
}

$IsWindowsHost = ($env:OS -eq 'Windows_NT')

# ── Localizar Steam ────────────────────────────────────────────────────
function Test-SteamFolder {
    param([string]$Path)
    if (-not $Path) { return $false }
    return (Test-Path (Join-Path $Path 'steamapps')) -or
           (Test-Path (Join-Path $Path 'steam.exe')) -or
           (Test-Path (Join-Path $Path 'steam.sh'))
}

function Get-SteamFolders {
    $found = New-Object System.Collections.Generic.List[string]

    if ($SteamDir) { $found.Add($SteamDir) }
    if ($env:REI_STEAM_DIR) { $found.Add($env:REI_STEAM_DIR) }

    if ($IsWindowsHost) {
        $registryKeys = @(
            @{ Path = 'HKCU:\Software\Valve\Steam'; Name = 'SteamPath' },
            @{ Path = 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam'; Name = 'InstallPath' },
            @{ Path = 'HKLM:\SOFTWARE\Valve\Steam'; Name = 'InstallPath' }
        )
        foreach ($key in $registryKeys) {
            try {
                $value = (Get-ItemProperty -Path $key.Path -Name $key.Name -ErrorAction Stop).($key.Name)
                if ($value) { $found.Add(($value -replace '/', '\')) }
            } catch { }
        }
        foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
            if ($base) { $found.Add((Join-Path $base 'Steam')) }
        }
        if ($env:LOCALAPPDATA) { $found.Add((Join-Path $env:LOCALAPPDATA 'Steam')) }
    } else {
        # Útil para probar el script en Linux/macOS con -SteamDir.
        foreach ($candidate in @(
            (Join-Path $HOME '.local/share/Steam'),
            (Join-Path $HOME '.steam/steam'),
            (Join-Path $HOME '.steam/root')
        )) { $found.Add($candidate) }
    }

    return $found
}

$SteamPath = $null
foreach ($candidate in Get-SteamFolders) {
    if (-not $candidate) { continue }
    try { $resolved = (Resolve-Path -LiteralPath $candidate -ErrorAction Stop).Path } catch { continue }
    if (Test-SteamFolder $resolved) { $SteamPath = $resolved; break }
}

if (-not $SteamPath) {
    Write-Die "No se encontró una instalación de Steam. Usa -SteamDir 'C:\Program Files (x86)\Steam'."
}

$MillenniumDir = Join-Path $SteamPath 'millennium'
$ThemesDir     = Join-Path $MillenniumDir 'themes'
$ThemeDest     = Join-Path $ThemesDir $ThemeName
$ConfigDir     = Join-Path $MillenniumDir 'config'
$ConfigPath    = Join-Path $ConfigDir 'config.json'
$LegacyConfig  = Join-Path $MillenniumDir 'config.json'

if ((Test-Path $LegacyConfig) -and -not (Test-Path $ConfigPath)) {
    # Builds intermedios de Millennium guardaban config.json directamente en millennium\.
    $ConfigDir  = $MillenniumDir
    $ConfigPath = $LegacyConfig
}

if ($env:LOCALAPPDATA) {
    $BackupRoot = Join-Path $env:LOCALAPPDATA 'rei-millennium-backups'
} else {
    $BackupRoot = Join-Path $HOME '.local/share/rei-millennium-backups'
}

Write-Log "Steam: $SteamPath"
Write-Say "Millennium config: $ConfigPath"

function Test-Millennium {
    if (Test-Path $MillenniumDir) { return $true }
    if (Test-Path (Join-Path $SteamPath 'wsock32.dll')) { return $true }
    if (Test-Path (Join-Path $MillenniumDir 'lib')) { return $true }
    return $false
}

if (-not (Test-Millennium)) {
    Write-Warn "No se detectó Millennium."
    Write-Say "Instálalo primero desde https://steambrew.app/ (instalador oficial de Windows)."
    Write-Say "Luego vuelve a ejecutar .\install.ps1"
    exit 1
}

# ── JSON helpers ────────────────────────────────────────────────────────
function ConvertTo-Hashtable {
    param($Object)
    if ($null -eq $Object) { return $null }
    if ($Object -is [System.Collections.IDictionary]) {
        $copy = @{}
        foreach ($key in $Object.Keys) { $copy[$key] = ConvertTo-Hashtable $Object[$key] }
        return $copy
    }
    if ($Object -is [System.Management.Automation.PSCustomObject]) {
        $copy = @{}
        foreach ($prop in $Object.PSObject.Properties) { $copy[$prop.Name] = ConvertTo-Hashtable $prop.Value }
        return $copy
    }
    if ($Object -is [System.Collections.IEnumerable] -and $Object -isnot [string]) {
        $items = @()
        foreach ($item in $Object) { $items += ,(ConvertTo-Hashtable $item) }
        return ,$items
    }
    return $Object
}

function Read-JsonFile {
    param([string]$Path)
    $text = [System.IO.File]::ReadAllText($Path, [System.Text.Encoding]::UTF8)
    return (ConvertTo-Hashtable (ConvertFrom-Json -InputObject $text))
}

function Write-JsonFile {
    param([string]$Path, $Data)
    $json = ConvertTo-Json -InputObject $Data -Depth 100
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $json + "`n", $utf8)
}

function Get-ConditionDefaults {
    param($Skin)
    $defaults = [ordered]@{}
    if (-not $Skin.ContainsKey('Conditions')) { return $defaults }
    foreach ($name in $Skin['Conditions'].Keys) {
        $spec = $Skin['Conditions'][$name]
        $value = $null
        if ($spec -is [System.Collections.IDictionary]) {
            if ($spec.ContainsKey('slider') -and $spec['slider'] -is [System.Collections.IDictionary]) {
                if ($spec['slider'].ContainsKey('default')) { $value = $spec['slider']['default'] }
                elseif ($spec.ContainsKey('default'))     { $value = $spec['default'] }
            } elseif ($spec.ContainsKey('default')) {
                $value = $spec['default']
            }
        }
        if ($null -eq $value) { $value = 'no' }
        $defaults[$name] = $value
    }
    return $defaults
}

function Get-ThemeColors {
    param($Skin, [string]$ThemeDir)
    $colors = [ordered]@{}
    if (-not $Skin.ContainsKey('RootColors')) { return $colors }
    $relative = ([string]$Skin['RootColors']) -replace '^\./', ''
    $cssPath = Join-Path $ThemeDir $relative
    if (-not (Test-Path $cssPath)) { return $colors }
    $css = [System.IO.File]::ReadAllText($cssPath)
    foreach ($match in [regex]::Matches($css, '(--st-[a-z0-9-]+)\s*:\s*([^;]+);')) {
        $variable = $match.Groups[1].Value
        $value = ($match.Groups[2].Value -replace '\s+', ' ').Trim()
        if ($value -and $value -notmatch 'url\(' -and -not $colors.Contains($variable)) {
            $colors[$variable] = $value
        }
    }
    return $colors
}

function Get-SteamRunning {
    if (-not $IsWindowsHost) { return $false }
    return [bool](Get-Process -Name steam -ErrorAction SilentlyContinue)
}

function Invoke-SteamShutdown {
    $exe = Join-Path $SteamPath 'steam.exe'
    if (-not (Test-Path $exe)) { return }
    try { Start-Process -FilePath $exe -ArgumentList '-shutdown' -Wait -WindowStyle Hidden } catch { }
    for ($i = 0; $i -lt 30; $i++) {
        if (-not (Get-SteamRunning)) { return }
        Start-Sleep -Seconds 1
    }
}

# ── Desinstalar ─────────────────────────────────────────────────────────
if ($Uninstall) {
    Write-Log "Quitando el tema $ThemeDisplay..."
    if ($DryRun) {
        Write-Say "borraría $ThemeDest"
    } else {
        if (Test-Path $ThemeDest) { Remove-Item $ThemeDest -Recurse -Force }
    }

    if (Test-Path $ConfigPath) {
        if ($DryRun) {
            Write-Say "desactivaría ReiAyanami en $ConfigPath"
        } else {
            Copy-Item $ConfigPath "$ConfigPath.bak-rei-uninstall" -Force -ErrorAction SilentlyContinue
            $config = Read-JsonFile $ConfigPath
            if (-not $config.ContainsKey('themes')) { $config['themes'] = @{} }
            $themes = $config['themes']

            if ($themes['activeTheme'] -eq $ThemeName) {
                if ($themes.ContainsKey('conditions') -and $themes['conditions'].ContainsKey('Steam')) {
                    $themes['activeTheme'] = 'Steam'
                } else {
                    $themes['activeTheme'] = ''
                }
            }
            if ($themes.ContainsKey('conditions')) { $themes['conditions'].Remove($ThemeName) }
            if ($themes.ContainsKey('themeColors')) { $themes['themeColors'].Remove($ThemeName) }

            Write-JsonFile -Path $ConfigPath -Data $config
            Write-Ok "Tema desactivado en config.json."
        }
    }

    Write-Ok "Tema eliminado. Reinicia Steam para ver el cambio."
    exit 0
}

# ── Instalar tema ───────────────────────────────────────────────────────
Write-Log "Instalando $ThemeDisplay en $ThemeDest ..."
if ($DryRun) {
    Write-Say "copiaría theme\ -> $ThemeDest"
} else {
    New-Item -ItemType Directory -Path $ThemesDir -Force | Out-Null
    if (Test-Path $ThemeDest) {
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        $backupDir = Join-Path (Join-Path $BackupRoot $stamp) $ThemeName
        New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
        Copy-Item (Join-Path $ThemeDest '*') -Destination $backupDir -Recurse -Force
        Write-Say "respaldo del tema anterior: $backupDir"
        Remove-Item $ThemeDest -Recurse -Force
    }
    New-Item -ItemType Directory -Path $ThemeDest -Force | Out-Null
    Get-ChildItem -LiteralPath $ThemeSrc -Force | Copy-Item -Destination $ThemeDest -Recurse -Force
    Write-Ok "Tema copiado."
}

# ── Activar en config.json ──────────────────────────────────────────────
Write-Log "Activando el tema en Millennium..."
if ($DryRun) {
    Write-Say "pondría activeTheme=$ThemeName y habilitaría estilos/scripts"
} else {
    New-Item -ItemType Directory -Path $ConfigDir -Force | Out-Null
    if (-not (Test-Path $ConfigPath)) {
        [System.IO.File]::WriteAllText($ConfigPath, "{}`n", (New-Object System.Text.UTF8Encoding($false)))
    } elseif (-not (Test-Path "$ConfigPath.bak-rei")) {
        Copy-Item $ConfigPath "$ConfigPath.bak-rei" -Force
    }

    $config = Read-JsonFile $ConfigPath
    $skin   = Read-JsonFile (Join-Path $ThemeSrc 'skin.json')

    if (-not $config.ContainsKey('general')) { $config['general'] = @{} }
    $config['general']['injectCSS'] = $true
    $config['general']['injectJavascript'] = $true

    if (-not $config.ContainsKey('themes')) { $config['themes'] = @{} }
    $themes = $config['themes']
    $themes['activeTheme'] = $ThemeName
    $themes['allowedStyles'] = $true
    $themes['allowedScripts'] = $true

    if (-not $themes.ContainsKey('conditions')) { $themes['conditions'] = @{} }
    if (-not $themes['conditions'].ContainsKey($ThemeName)) { $themes['conditions'][$ThemeName] = @{} }
    $conditions = $themes['conditions'][$ThemeName]
    $conditionDefaults = Get-ConditionDefaults $skin
    foreach ($name in $conditionDefaults.Keys) {
        if (-not $conditions.ContainsKey($name)) {
            $conditions[$name] = $conditionDefaults[$name]
        }
    }

    if (-not $themes.ContainsKey('themeColors')) { $themes['themeColors'] = @{} }
    if (-not $themes['themeColors'].ContainsKey($ThemeName)) { $themes['themeColors'][$ThemeName] = @{} }
    $colors = $themes['themeColors'][$ThemeName]
    $themeColors = Get-ThemeColors -Skin $skin -ThemeDir $ThemeSrc
    foreach ($name in $themeColors.Keys) {
        if (-not $colors.ContainsKey($name)) {
            $colors[$name] = $themeColors[$name]
        }
    }

    Write-JsonFile -Path $ConfigPath -Data $config
    Write-Ok "Configuración actualizada: activeTheme=$ThemeName."
}

# ── Reiniciar Steam (opcional) ──────────────────────────────────────────
if ($Restart) {
    if ($IsWindowsHost) {
        if (Get-SteamRunning) {
            Write-Log "Cerrando Steam..."
            if ($DryRun) {
                Write-Say "ejecutaría: steam.exe -shutdown"
            } else {
                Invoke-SteamShutdown
            }
        }
        if ($DryRun) {
            Write-Say "abriría Steam de nuevo"
        } else {
            Write-Log "Abriendo Steam..."
            Start-Process -FilePath (Join-Path $SteamPath 'steam.exe')
            Write-Ok "Steam iniciado."
        }
    } else {
        Write-Say "Reinicio de Steam omitido: este script es para Windows."
    }
}

Write-Host ''
Write-Ok "Tema $ThemeDisplay instalado y activo."
Write-Say "Si Steam estaba abierto, reinícialo para que Millennium cargue el tema:"
Write-Say "  .\install.ps1 -Restart"
Write-Say "También puedes activarlo desde Steam > Ajustes > Millennium > Themes."
Write-Say "El tema no se ve en la tienda/comunidad: es una restricción CSP de Valve;"
Write-Say "consulta el apartado «Solución de problemas» del README."
exit 0
