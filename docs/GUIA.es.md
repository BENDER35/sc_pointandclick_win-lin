# Guía didáctica (español)

Aprende a instalar y jugar, paso a paso, juegos point-and-click gratuitos en Windows y Linux.

## 1. Qué necesitas

| Sistema | Requisitos |
|---|---|
| Windows 10/11 | PowerShell 5.1 o superior (viene incluido). Opcional: winget, Chocolatey o Scoop para instalar ScummVM automáticamente. |
| Linux | `bash`, `curl` o `wget`, `unzip`, `sha256sum` y un gestor de paquetes (apt, dnf, pacman, zypper, flatpak o snap). |

Conexión a internet para descargar los juegos. No necesitas cuenta ni tarjeta: todo lo del catálogo es gratuito.

## 2. Windows: instalación paso a paso

### Paso 1: obtener el instalador

Descarga `install_pointandclick-windows.zip` desde la [release](https://github.com/BENDER35/sc_pointandclick_win-lin/releases/latest) y descomprímelo en una carpeta, por ejemplo `C:\Juegos\pointandclick`.

Si tienes git, también puedes clonar el repositorio:

```bat
git clone https://github.com/BENDER35/sc_pointandclick_win-lin.git
cd sc_pointandclick_win-lin\scripts
```

### Paso 2: probar antes de instalar (recomendado)

Haz doble clic en `install_pointandclick.cmd` para instalar de verdad, o abre una terminal en la carpeta `scripts` y ejecuta:

```bat
install_pointandclick.cmd -DryRun
```

Verás líneas como `[*] Descargando ...` precedidas de `[simulación]`. No se descarga ni se instala nada.

### Paso 3: instalar

```bat
install_pointandclick.cmd
```

El script:
1. Busca `scummvm.exe`. Si no está, usa winget (o Chocolatey/Scoop) para instalarlo.
2. Descarga cada ZIP del servidor oficial de ScummVM.
3. Comprueba el SHA-256. Si no coincide, borra el archivo y avisa: **nunca instala un archivo corrupto**.
4. Extrae los juegos en `%LOCALAPPDATA%\PointAndClick`.
5. Crea `play-<id>.cmd` y accesos directos en el Escritorio.

> Si Windows muestra una advertencia de SmartScreen al abrir el `.cmd`, comprueba que el archivo viene de esta fuente y pulsa *Más información → Ejecutar de todos modos*. El script es código abierto y puedes leerlo antes.

### Paso 4: jugar

Doble clic en `play-sky.cmd` (Beneath a Steel Sky) o en el acceso directo del Escritorio. También puedes abrir ScummVM y usar *Añadir juego* apuntando a la carpeta del juego.

### Variantes útiles

```bat
install_pointandclick.cmd -Profile completo
install_pointandclick.cmd -Games sky,queen -InstallDir "D:\Mis juegos"
install_pointandclick.cmd -Profile todos -WithStores
install_pointandclick.cmd -DryRun -Lang en -NoLaunchers
```

## 3. Linux: instalación paso a paso

```bash
git clone https://github.com/BENDER35/sc_pointandclick_win-lin.git
cd sc_pointandclick_win-lin
chmod +x scripts/install_pointandclick.sh
./scripts/install_pointandclick.sh --dry-run
./scripts/install_pointandclick.sh --profile completo
```

Por defecto instala en `${XDG_DATA_HOME:-$HOME/.local/share}/pointandclick` y crea lanzadores en `~/.local/share/applications` con nombre `pointandclick-<id>.desktop`. Ábrelos desde el menú de aplicaciones (puede tardar un par de minutos en aparecer).

Ejemplos:

```bash
./scripts/install_pointandclick.sh --games sky,queen --dir ~/Juegos/pointandclick
./scripts/install_pointandclick.sh --lang en --no-launchers
./scripts/install_pointandclick.sh --force --profile todos
```

## 4. Entender los perfiles

- **esencial**: seis juegos pequeños y representativos (≈190 MiB). Recomendado para empezar.
- **completo**: añade otros seis, incluidos Dráscula y DreamWeb (≈400 MiB más).
- **todos**: instala todas las entradas del catálogo.
- **--games / -Games**: elige IDs concretos; ignoran el perfil.

Los IDs están en la primera columna de `catalog.tsv`.

## 5. Comprobar la instalación

En Windows:

```powershell
Get-ChildItem "$env:LOCALAPPDATA\PointAndClick"
Get-Content "$env:LOCALAPPDATA\PointAndClick\installed.tsv"
```

En Linux:

```bash
ls -R ~/.local/share/pointandclick | head -40
cat ~/.local/share/pointandclick/installed.tsv
```

Cada juego tiene un fichero `.installed` con la fecha. Si vuelves a ejecutar el instalador sin `--force`/`-Force`, esos juegos se omiten.

## 6. Solución de problemas

| Síntoma | Solución |
|---|---|
| `No se encontró winget` | Instala [winget](https://aka.ms/getwinget), Chocolatey o Scoop; o usa `-SkipEngine` si ya tienes ScummVM. |
| `SHA-256 incorrecto` | El servidor pudo cambiar el archivo o la descarga se cortó. El script borra el ZIP; vuelve a intentarlo. Si persiste, abre un issue. |
| El lanzador no encuentra ScummVM | Añade la carpeta de ScummVM al PATH o reinicia la terminal tras instalarlo. |
| El juego no aparece en ScummVM | Usa *Añadir juego → búsqueda automática* y selecciona la carpeta del juego. |
| `No se pudo descargar` | Comprueba proxy/firewall y que `downloads.scummvm.org` sea accesible. |
| `404` en un lanzador | Reclama el enlace: `catalog.tsv` se actualiza con las fuentes oficiales. |

## 7. Seguridad y licencias

El instalador solo descarga HTTPS desde `downloads.scummvm.org` y verifica el SHA-256 publicado por ScummVM. Los juegos son freeware o de dominio público según `catalog.tsv`; no se incluyen copias en este repositorio. Para los juegos de pago, `-WithStores`/`--stores` solo abre las tiendas; no compra nada.
