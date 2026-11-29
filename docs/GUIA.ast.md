# Guía didáctica n'asturianu (bable)

Apriende a instalar y xugar xuegos *point-and-click* (d'apuntar y clic) gratuitos en Windows y Linux, pasu a pasu.

## 1. Lo que necesites

| Sistema | Requisitos |
|---|---|
| Windows 10/11 | PowerShell 5.1 o posterior (yá vien incluyíu). Winget, Chocolatey o Scoop son opcionales, pero dexen qu'el script instale ScummVM solo. |
| Linux | `bash`, `curl` o `wget`, `unzip`, `sha256sum` y un xestor de paquetes (apt, dnf, pacman, zypper, flatpak o snap). |

Precises conexón a internet. Nun precises cuenta nin tarxeta: tolos xuegos del catálogu son gratuitos.

## 2. Windows: instalación pasu a pasu

### Pasu 1: consiguir l'instalador

Baxa `install_pointandclick-windows.zip` de la [release](https://github.com/BENDER35/sc_pointandclick_win-lin/releases/latest) y descomprimi-lo, por exemplu en `C:\Juegos\pointandclick`.

Si tienes git, tamién puedes clonar el repositoriu:

```bat
git clone https://github.com/BENDER35/sc_pointandclick_win-lin.git
cd sc_pointandclick_win-lin\scripts
```

### Pasu 2: probar primero (recomendao)

Facer doble clic en `install_pointandclick.cmd` instala de verdá. Pa probar ensin camudar nada, abre una terminal na carpeta `scripts` y escribe:

```bat
install_pointandclick.cmd -DryRun
```

Les llinies que principien por `[simulación]` son simulades: nun se baxa nin s'instala nada.

### Pasu 3: instalar

```bat
install_pointandclick.cmd
```

El script fai esto:

1. Busca `scummvm.exe`. Si nun ta, instálu con winget (o Chocolatey/Scoop).
2. Baxa cada ZIP del servidor oficial de ScummVM.
3. Comprueba'l SHA-256. Si nun coincide, borra'l ficheru y avisa: **nun instala nunca un ficheru estropiáu**.
4. Estraye los xuegos en `%LOCALAPPDATA%\PointAndClick`.
5. Crea llanzadores `play-<id>.cmd` y accesos directos nel Escritoriu.

> Si Windows amuesa una alvertencia de SmartScreen, comprueba que'l ficheru vien d'esti repositoriu y escueye *Más información → Executar de toes formes*. El códigu ye abiertu y puedes llelu enantes.

### Pasu 4: xugar

Fai doble clic en `play-sky.cmd` (Beneath a Steel Sky) o nel accesu directu del Escritoriu. Tamién puedes abrir ScummVM y usar *Añadir xuegu* apuntando a la carpeta del xuegu.

### Variantes útiles

```bat
install_pointandclick.cmd -Profile completo
install_pointandclick.cmd -Games sky,queen -InstallDir "D:\Los mios xuegos"
install_pointandclick.cmd -Profile todos -WithStores
install_pointandclick.cmd -DryRun -Lang en -NoLaunchers
```

## 3. Linux: instalación pasu a pasu

```bash
git clone https://github.com/BENDER35/sc_pointandclick_win-lin.git
cd sc_pointandclick_win-lin
chmod +x scripts/install_pointandclick.sh
./scripts/install_pointandclick.sh --dry-run
./scripts/install_pointandclick.sh --profile completo
```

El destín predetermináu ye `${XDG_DATA_HOME:-$HOME/.local/share}/pointandclick`. Los llanzadores van en `~/.local/share/applications` col nome `pointandclick-<id>.desktop`; l'ambiente d'escritoriu pue tardar un minutu n'amosalos.

Exemplos:

```bash
./scripts/install_pointandclick.sh --games sky,queen --dir ~/Juegos/pointandclick
./scripts/install_pointandclick.sh --lang en --no-launchers
./scripts/install_pointandclick.sh --force --profile todos
```

## 4. Los perfiles

- **esencial**: seis xuegos pequeños y representativos (~190 MiB). Encamientu pa empezar.
- **completo**: seis más, incluyendo Dráscula y DreamWeb (~400 MiB más).
- **todos**: toles entraes del catálogu.
- `--games` / `-Games`: IDs concretos; ignoren el perfil.

Los IDs tán na primer columna de `catalog.tsv`.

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

Cada xuegu tien un ficheru `.installed` cola data. Si vuelves executar l'instalador ensin `--force`/`-Force`, esos xuegos sáltanse.

## 6. Problemes habituales

| Síntoma | Solución |
|---|---|
| `No se encontró winget` | Instala [winget](https://aka.ms/getwinget), Chocolatey o Scoop; o usa `-SkipEngine` si yá tienes ScummVM. |
| `SHA-256 incorrecto` | Pudo cortase la descarga o camudar el ficheru na fonte. El script borra'l ZIP; vuelve a intentar. Si sigue, abre un issue. |
| El llanzador nun atopa ScummVM | Añade la carpeta de ScummVM al PATH o reinicia la terminal dempués d'instalar. |
| El xuegu nun apaez en ScummVM | Usa *Añadir xuegu → busca automática* y escueye la carpeta del xuegu. |
| `No se pudo descargar` | Revisa'l proxy/firewall y l'accesu a `downloads.scummvm.org`. |
| Enllaz caducáu | `catalog.tsv` sigue les fontes oficiales; avisa pa corrixilu. |

## 7. Seguridá y llicencies

L'instalador namás baxa ficheros per HTTPS de `downloads.scummvm.org` y comprueba'l SHA-256 publicáu por ScummVM. Los xuegos caltienen la so llicencia (freeware o dominiu públicu según `catalog.tsv`); esti repositoriu nun inclúi copies de los xuegos. `-WithStores`/`--stores` namás abre páxines de tiendes pa les recomendaciones de pagu: nun merda nada.

---

*Esta traducción al asturianu ye collaborativa: si atopes daqué mal dichu, unvia una corrección al repositoriu. Gracies.*
