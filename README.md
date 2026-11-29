# Point & Click Win/Lin

Instalador **multiplataforma** de juegos *point-and-click* gratuitos. Descarga los juegos desde los servidores oficiales de [ScummVM](https://www.scummvm.org/games/), comprueba el SHA-256 de cada archivo, instala el motor y crea lanzadores.

- 🖥️ **Windows**: PowerShell 5.1+ (`install_pointandclick.ps1`) + envoltorio `.cmd`.
- 🐧 **Linux**: bash (`install_pointandclick.sh`).
- 📚 Guías: [Español](docs/GUIA.es.md) · [English](docs/GUIDE.en.md) · [Asturianu / bable](docs/GUIA.ast.md)
- 🔁 Espejo automático bidireccional GitHub ↔ GitLab.

> Los juegos **no** se redistribuyen aquí: el script siempre descarga desde la fuente oficial. Cada juego conserva su licencia (freeware o dominio público).

## Inicio rápido

### Windows

1. Descarga `install_pointandclick-windows.zip` desde la [última release](../../releases/latest) o clona el repo.
2. Descomprime y haz doble clic en `install_pointandclick.cmd`.
3. Para probar sin instalar nada:

```bat
install_pointandclick.cmd -DryRun
```

Si prefieres PowerShell directo:

```powershell
powershell -ExecutionPolicy Bypass -File .\install_pointandclick.ps1 -Profile completo
```

### Linux

```bash
git clone https://github.com/BENDER35/sc_pointandclick_win-lin.git
cd sc_pointandclick_win-lin
chmod +x scripts/install_pointandclick.sh
./scripts/install_pointandclick.sh --dry-run          # simulación
./scripts/install_pointandclick.sh --profile completo # instalación real
```

## Opciones principales

| Linux | Windows | Descripción |
|---|---|---|
| `--dry-run` | `-DryRun` | Simula sin descargar ni instalar |
| `--profile esencial\|completo\|todos` | `-Profile esencial\|completo\|todos` | Selecciona el catálogo |
| `--games sky,queen` | `-Games sky,queen` | Instala IDs concretos |
| `--dir RUTA` | `-InstallDir RUTA` | Cambia el destino |
| `--stores` | `-WithStores` | Abre tiendas con juegos recomendados |
| `--no-launchers` | `-NoLaunchers` | No crea lanzadores |
| `--force` | `-Force` | Reinstala juegos ya instalados |
| `--skip-engine` | `-SkipEngine` | No instala ScummVM |
| `--skip-hash` | `-SkipHash` | Omite SHA-256 (**no recomendado**) |

## Catálogo

`catalog.tsv` es compartido por ambos instaladores. Columnas: `id`, `name`, `engine`, `url`, `sha256`, `dir`, `profiles`, `size_mb`, `license`.

**Perfil `esencial`** (≈190 MiB): Beneath a Steel Sky, Flight of the Amazon Queen, Lure of the Temptress (EN/ES), The Griffon Legend, Mystery House.

**Perfil `completo`** añade: Dráscula (+ pack ES/DE/FR/IT), DreamWeb, God of Thunder, Nippon Safes, Sołtys (ES) y Sfinx.

`stores.tsv` contiene enlaces a tiendas (Steam/GOG/itch.io) para juegos de pago; se abren solo con `--stores` / `-WithStores`.

### Juegos incluidos

| ID | Juego | Motor | Tamaño |
|---|---|---|---|
| `sky` | Beneath a Steel Sky (CD) | sky | 66 MiB |
| `queen` | Flight of the Amazon Queen (Talkie) | queen | 107 MiB |
| `temptress-en` / `temptress-es` | Lure of the Temptress | temptress | 5 / 2 MiB |
| `griffon` | The Griffon Legend | griffon | 9 MiB |
| `hires1` | Mystery House | adl | <1 MiB |
| `drascula` / `drascula-es` | Dráscula + idiomas | drascula | 31 / 33 MiB |
| `dreamweb` | DreamWeb | dreamweb | 10 MiB |
| `got` | God of Thunder | got | 1 MiB |
| `nippon` | Nippon Safes, Inc. | parallaction | 2 MiB |
| `soltys-es` | Sołtys | cge | 3 MiB |
| `sfinx` | Sfinx | cge2 | 16 MiB |

## Cómo funciona

1. Detecta o instala **ScummVM** con el gestor nativo (winget/Chocolatey/Scoop en Windows; apt/dnf/pacman/zypper/flatpak/snap en Linux).
2. Descarga cada ZIP a `<destino>/.cache` y valida el **SHA-256** contra el catálogo.
3. Extrae en `<destino>/<dir>`, aplanando el directorio raíz si el ZIP trae una sola carpeta.
4. Crea lanzadores: `.cmd` y accesos directos en Windows; `.desktop` y `play-*.sh` en Linux.
5. Escribe `installed.tsv` con el registro de lo instalado. La repetición del script es segura (idempotente).

## Espejo GitHub ↔ GitLab

- GitHub: `https://github.com/BENDER35/sc_pointandclick_win-lin`
- GitLab: `https://gitlab.com/BENDER_5000/sc_pointandclick_win-lin`

El espejo se sincroniza en **ambos sentidos** con `tools/mirror.sh`:
- `.github/workflows/mirror-to-gitlab.yml` reacciona a `push` en `main` y empuja a GitLab.
- `.gitlab-ci.yml` reacciona a `push` en `main` y empuja a GitHub.
- Si los dos repositorios están iguales, el script no hace nada (evita bucles). Si han divergido, **falla con un aviso** en lugar de sobrescribir: resuelve el conflicto manualmente.

Secretos necesarios (ya configurados para esta cuenta):
- GitHub Actions: `GL_PAT` (token de GitLab con `write_repository`).
- GitLab CI: `GH_PAT` (token de GitHub con `repo` + `workflow`).

Verificación: `tools/check_mirror.sh` (necesita `GH_TOKEN` y `GL_TOKEN`) o revisa [MIRROR-TEST.md](MIRROR-TEST.md).

## Pruebas

```bash
bash tests/run_tests.sh
```

Incluye: análisis sintáctico bash/PowerShell, simulación en ambos instaladores, instalación real contra un servidor HTTP local con un ZIP de prueba, comprobación de hash, idempotencia y detección de corrupción.

## Licencia

MIT — ver [LICENSE](LICENSE). Los juegos descargados mantienen su propia licencia.
