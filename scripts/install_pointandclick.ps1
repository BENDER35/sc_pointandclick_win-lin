#requires -Version 5.1
<#
.SYNOPSIS
    Instalador de juegos point-and-click gratuitos para Windows.

.DESCRIPTION
    Instala ScummVM (winget/Chocolatey/Scoop) y descarga juegos freeware desde
    el servidor oficial de ScummVM, verificando el hash SHA-256 de cada archivo.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File install_pointandclick.ps1 -DryRun

.EXAMPLE
    .\install_pointandclick.ps1 -Profile completo -InstallDir "$env:LOCALAPPDATA\MisJuegos"

.EXAMPLE
    .\install_pointandclick.ps1 -Games sky,queen -WithStores
#>
[CmdletBinding()]
param(
    [string]$InstallDir  = '',
    [Alias('Profile')]
    [ValidateSet('esencial', 'completo', 'todos')]
    [string]$Preset      = 'esencial',
    [string[]]$Games     = @(),
    [string]$CatalogPath = '',
    [string]$StoresPath  = '',
    [string]$Lang        = 'es',
    [switch]$DryRun,
    [switch]$WithStores,
    [switch]$NoLaunchers,
    [switch]$Force,
    [switch]$SkipEngine,
    [switch]$SkipHash
)

$ErrorActionPreference  = 'Stop'
$ProgressPreference     = 'SilentlyContinue'
$Version                = '1.0.0'
$ScriptDir              = Split-Path -Parent $MyInvocation.MyCommand.Path
$IsWindowsHost          = ($env:OS -eq 'Windows_NT')
# Permite tanto "-Games sky,queen" como "-Games sky -Games queen".
$Games = @($Games | ForEach-Object { $_ -split ',' } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
if ([string]::IsNullOrWhiteSpace($InstallDir)) {
    if ($env:LOCALAPPDATA) {
        $InstallDir = Join-Path $env:LOCALAPPDATA 'PointAndClick'
    } elseif ($env:HOME) {
        $InstallDir = Join-Path ([IO.Path]::Combine($env:HOME, '.local', 'share')) 'PointAndClick'
    } else {
        $InstallDir = Join-Path ([IO.Path]::GetTempPath()) 'PointAndClick'
    }
}
if ([string]::IsNullOrWhiteSpace($CatalogPath)) {
    $CatalogPath = Join-Path (Split-Path -Parent $ScriptDir) 'catalog.tsv'
}
if ([string]::IsNullOrWhiteSpace($StoresPath)) {
    $StoresPath = Join-Path (Split-Path -Parent $ScriptDir) 'stores.tsv'
}
if (-not [IO.Path]::IsPathRooted($CatalogPath)) { $CatalogPath = Join-Path $ScriptDir $CatalogPath }
if (-not [IO.Path]::IsPathRooted($StoresPath))  { $StoresPath  = Join-Path $ScriptDir $StoresPath }

function Write-Status {
    param([string]$Message)
    Write-Host '[*]' -ForegroundColor Cyan -NoNewline; Write-Host " $Message"
}
function Write-OK {
    param([string]$Message)
    Write-Host '[+]' -ForegroundColor Green -NoNewline; Write-Host " $Message"
}
function Write-Note {
    param([string]$Message)
    Write-Host '[!]' -ForegroundColor Yellow -NoNewline; Write-Host " $Message"
}
function Test-Command {
    param([string]$Name)
    return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Test-FileHash {
    param([string]$Path, [string]$Expected)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $false }
    if ((Get-Item -LiteralPath $Path).Length -le 0) { return $false }
    if ($SkipHash) {
        Write-Note "Verificación SHA-256 omitida para $([IO.Path]::GetFileName($Path))"
        return $true
    }
    $actual = Get-Sha256 -Path $Path
    if ($actual -ne $Expected.ToLowerInvariant()) {
        Write-Note "SHA-256 incorrecto: esperado $Expected, obtenido $actual"
        return $false
    }
    Write-OK "SHA-256 verificado: $([IO.Path]::GetFileName($Path))"
    return $true
}

function Find-Scummvm {
    $cmd = Get-Command 'scummvm.exe' -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $candidates = @()
    if ($env:LOCALAPPDATA) {
        $candidates += Join-Path $env:LOCALAPPDATA 'Programs\ScummVM\scummvm.exe'
    }
    if ($env:ProgramFiles) {
        $candidates += Join-Path $env:ProgramFiles 'ScummVM\scummvm.exe'
    }
    if (${env:ProgramFiles(x86)}) {
        $candidates += Join-Path ${env:ProgramFiles(x86)} 'ScummVM\scummvm.exe'
    }
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    return $null
}

function Install-Scummvm {
    if ($SkipEngine) {
        Write-Status 'Omitiendo la comprobación de ScummVM (-SkipEngine)'
        return
    }
    $found = Find-Scummvm
    if ($found) {
        Write-OK "ScummVM ya está instalado: $found"
        return
    }
    if ($DryRun) {
        Write-Status '[simulación] Instalar ScummVM con winget / Chocolatey / Scoop'
        return
    }
    Write-Status 'ScummVM no encontrado; instalando el motor...'
    if (Test-Command 'winget') {
        & winget install --id ScummVM.ScummVM -e --accept-source-agreements --accept-package-agreements | Out-Null
    } elseif (Test-Command 'choco') {
        & choco install scummvm -y --no-progress | Out-Null
    } elseif (Test-Command 'scoop') {
        & scoop install scummvm | Out-Null
    } else {
        throw 'No se encontró winget, Chocolatey ni Scoop. Descarga ScummVM desde https://www.scummvm.org/downloads/ o instala winget.'
    }
    $found = Find-Scummvm
    if (-not $found) {
        throw 'La instalación terminó pero no se encontró scummvm.exe. Cierra y abre una terminal nueva.'
    }
    Write-OK "ScummVM instalado: $found"
}

function Save-RemoteFile {
    param([string]$Uri, [string]$OutFile, [string]$Expected)
    $base = [IO.Path]::GetFileName($OutFile)
    if (Test-FileHash -Path $OutFile -Expected $Expected) {
        Write-Status "Usando descarga en caché: $base"
        return
    }
    if ($DryRun) {
        Write-Status "[simulación] Descargar $Uri -> $OutFile"
        return
    }
    $parent = Split-Path -Parent $OutFile
    if (-not (Test-Path -LiteralPath $parent)) {
        New-Item -ItemType Directory -Force -Path $parent | Out-Null
    }
    $partial = "$OutFile.part"
    if (Test-Path -LiteralPath $partial) { Remove-Item -LiteralPath $partial -Force }
    Write-Status "Descargando $base ..."
    try {
        if ($PSVersionTable.PSVersion.Major -lt 6) {
            Invoke-WebRequest -Uri $Uri -OutFile $partial -UseBasicParsing -TimeoutSec 300
        } else {
            Invoke-WebRequest -Uri $Uri -OutFile $partial -TimeoutSec 300
        }
    } catch {
        Remove-Item -LiteralPath $partial -Force -ErrorAction SilentlyContinue
        throw "No se pudo descargar $Uri : $($_.Exception.Message)"
    }
    if (-not (Test-FileHash -Path $partial -Expected $Expected)) {
        Remove-Item -LiteralPath $partial -Force
        throw "El archivo $base no pasó la verificación SHA-256; se ha borrado. Vuelve a intentarlo."
    }
    Move-Item -LiteralPath $partial -Destination $OutFile -Force
}

function Expand-GameArchive {
    param([string]$Zip, [string]$Dest)
    if ($DryRun) {
        Write-Status "[simulación] Extraer $([IO.Path]::GetFileName($Zip)) en $Dest"
        return
    }
    $stage = Join-Path ([IO.Path]::GetTempPath()) ('pnc-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage | Out-Null
    try {
        Expand-Archive -LiteralPath $Zip -DestinationPath $stage -Force
        if (-not (Test-Path -LiteralPath $Dest)) {
            New-Item -ItemType Directory -Force -Path $Dest | Out-Null
        }
        $top = @(Get-ChildItem -LiteralPath $stage -Force)
        if ($top.Count -eq 1 -and $top[0].PSIsContainer) {
            foreach ($child in Get-ChildItem -LiteralPath $top[0].FullName -Force) {
                Copy-Item -LiteralPath $child.FullName -Destination $Dest -Recurse -Force
            }
        } else {
            foreach ($child in $top) {
                Copy-Item -LiteralPath $child.FullName -Destination $Dest -Recurse -Force
            }
        }
        Write-OK "Extraído en $Dest"
    } finally {
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function New-GameLauncher {
    param([string]$Id, [string]$Name, [string]$Dir, [string]$EnginePath)
    if ($NoLaunchers) { return }
    if ($DryRun) {
        Write-Status "[simulación] Crear lanzador para $Name"
        return
    }
    $cmdPath = Join-Path $InstallDir ("play-$Id.cmd")
    $engine  = if ($EnginePath) { $EnginePath } else { 'scummvm.exe' }
    @"
@echo off
rem Lanzador generado por install_pointandclick.ps1
set "SCUMMVM=$engine"
start "" "%SCUMMVM%" --lang=$Lang "$Dir" %*
"@ | Set-Content -LiteralPath $cmdPath -Encoding ASCII
    Write-OK "Lanzador creado: $cmdPath"
    if ($IsWindowsHost) {
        try {
            $desktop = [Environment]::GetFolderPath('Desktop')
            $shell = New-Object -ComObject WScript.Shell
            $shortcut = $shell.CreateShortcut((Join-Path $desktop "PointAndClick - $Name.lnk"))
            $shortcut.TargetPath = $engine
            $shortcut.Arguments = "--lang=$Lang `"$Dir`""
            $shortcut.IconLocation = $engine
            $shortcut.Save()
        } catch {
            Write-Note "No se pudo crear el acceso directo en Escritorio: $($_.Exception.Message)"
        }
    }
}

function Get-CatalogRows {
    if (-not (Test-Path -LiteralPath $CatalogPath -PathType Leaf)) {
        throw "No se encontró el catálogo: $CatalogPath"
    }
    $rows = @(Import-Csv -LiteralPath $CatalogPath -Delimiter "`t" -Encoding UTF8)
    foreach ($required in @('id', 'name', 'engine', 'url', 'sha256', 'dir', 'profiles')) {
        if (-not ($rows[0].PSObject.Properties.Name -contains $required)) {
            throw "El catálogo no tiene la columna obligatoria '$required'"
        }
    }
    return $rows
}

function Select-GameRows {
    param([object[]]$Rows)
    $result = @()
    foreach ($row in $Rows) {
        if ([string]::IsNullOrWhiteSpace($row.id)) { continue }
        if ($Games.Count -gt 0 -and $Games -notcontains $row.id) { continue }
        if ($Games.Count -eq 0 -and $Preset -ne 'todos' -and (($row.profiles -split ',') -notcontains $Preset)) { continue }
        $result += $row
    }
    return $result
}

function Open-Stores {
    if (-not (Test-Path -LiteralPath $StoresPath -PathType Leaf)) {
        Write-Note "No se encontró $StoresPath"
        return
    }
    Write-Status 'Tiendas recomendadas (compra opcional):'
    foreach ($row in (Import-Csv -LiteralPath $StoresPath -Delimiter "`t" -Encoding UTF8)) {
        Write-Host ("   - {0,-52} {1}" -f $row.name, $row.url)
        if (-not $DryRun -and $IsWindowsHost) {
            try { Start-Process $row.url } catch { Write-Note "No se pudo abrir $($row.url)" }
        }
    }
}

# ---------------------------------------------------------------- main ----
Write-Host '================================================================' -ForegroundColor DarkGray
Write-Host " Instalador point-and-click v$Version (Windows)" -ForegroundColor DarkGray
Write-Host " Perfil: $Preset | Destino: $InstallDir | Simulación: [$([bool]$DryRun)]" -ForegroundColor DarkGray
Write-Host '================================================================' -ForegroundColor DarkGray

if ($Lang -notin @('es', 'en')) { throw "Idioma no soportado: $Lang (usa es o en)" }

Install-Scummvm
$enginePath = Find-Scummvm
$cacheDir   = Join-Path $InstallDir '.cache'
$manifest   = Join-Path $InstallDir 'installed.tsv'
$installed  = 0
$skipped    = 0

if (-not $DryRun) {
    New-Item -ItemType Directory -Force -Path $cacheDir | Out-Null
    @('id', 'name', 'dir', 'installed_at') -join "`t" | Set-Content -LiteralPath $manifest -Encoding UTF8
}

foreach ($row in (Select-GameRows -Rows (Get-CatalogRows))) {
    $name   = $row.name
    Write-Status "Juego: $name ($($row.id), ~$($row.size_mb) MiB)"
    $target = Join-Path $InstallDir $row.dir
    if ((Test-Path -LiteralPath (Join-Path $target '.installed')) -and -not $Force -and -not $DryRun) {
        Write-OK "Ya instalado (usa -Force para reinstalar): $target"
        $skipped++
        continue
    }
    $zip = Join-Path $cacheDir ([IO.Path]::GetFileName($row.url))
    Save-RemoteFile -Uri $row.url -OutFile $zip -Expected $row.sha256
    Expand-GameArchive -Zip $zip -Dest $target
    if (-not $DryRun) {
        "$(Get-Date -Format o)" | Set-Content -LiteralPath (Join-Path $target '.installed') -Encoding ASCII
        ("{0}`t{1}`t{2}`t{3}" -f $row.id, $name, $row.dir, (Get-Date -Format o)) |
            Add-Content -LiteralPath $manifest -Encoding UTF8
    }
    New-GameLauncher -Id $row.id -Name $name -Dir $target -EnginePath $enginePath
    $installed++
}

if ($installed -eq 0 -and $skipped -eq 0) {
    Write-Note 'Ningún juego coincide con los filtros. Revisa -Profile y -Games.'
}
if ($WithStores) { Open-Stores }

Write-Host '----------------------------------------------------------------' -ForegroundColor DarkGray
Write-OK "Proceso terminado: $installed instalados, $skipped ya estaban instalados"
if (-not $DryRun -and -not $NoLaunchers) {
    Write-Status "Abre $InstallDir y ejecuta los archivos play-*.cmd, o los accesos directos del Escritorio"
}
Write-Status 'Para jugar: scummvm.exe <directorio del juego>'
