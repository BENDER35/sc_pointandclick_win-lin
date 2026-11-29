# Tutorial guide (English)

Install and play free point-and-click adventures on Windows and Linux, step by step.

## 1. Requirements

| OS | Requirements |
|---|---|
| Windows 10/11 | PowerShell 5.1+ (built in). winget, Chocolatey or Scoop is optional but lets the script install ScummVM automatically. |
| Linux | `bash`, `curl` or `wget`, `unzip`, `sha256sum`, and a package manager (apt, dnf, pacman, zypper, flatpak or snap). |

Internet access is required. No account or payment is needed: every game in `catalog.tsv` is freeware or public domain.

## 2. Windows, step by step

### Step 1 — get the installer

Download `install_pointandclick-windows.zip` from the [latest release](https://github.com/BENDER35/sc_pointandclick_win-lin/releases/latest) and unzip it, e.g. into `C:\Games\pointandclick`.

With git:

```bat
git clone https://github.com/BENDER35/sc_pointandclick_win-lin.git
cd sc_pointandclick_win-lin\scripts
```

### Step 2 — dry run first (recommended)

Double-clicking `install_pointandclick.cmd` performs a real install. To rehearse instead, open a terminal in `scripts` and run:

```bat
install_pointandclick.cmd -DryRun
```

Lines prefixed with `[simulación]` are simulated: nothing is downloaded or installed.

### Step 3 — install

```bat
install_pointandclick.cmd
```

The script:
1. Looks for `scummvm.exe`; if missing, installs it with winget (or Chocolatey/Scoop).
2. Downloads each ZIP from the official ScummVM server.
3. Verifies its SHA-256. On mismatch it deletes the file and warns you — it never installs a corrupted archive.
4. Extracts games into `%LOCALAPPDATA%\PointAndClick`.
5. Creates `play-<id>.cmd` launchers and Desktop shortcuts.

> If SmartScreen warns about the `.cmd`, confirm the file comes from this repository and choose *More info → Run anyway*. The script is open source: read it first if you prefer.

### Step 4 — play

Double-click `play-sky.cmd` (Beneath a Steel Sky) or the Desktop shortcut. You can also open ScummVM and use *Add Game* pointing at the game folder.

### Useful variants

```bat
install_pointandclick.cmd -Profile completo
install_pointandclick.cmd -Games sky,queen -InstallDir "D:\My games"
install_pointandclick.cmd -Profile todos -WithStores
install_pointandclick.cmd -DryRun -Lang en -NoLaunchers
```

## 3. Linux, step by step

```bash
git clone https://github.com/BENDER35/sc_pointandclick_win-lin.git
cd sc_pointandclick_win-lin
chmod +x scripts/install_pointandclick.sh
./scripts/install_pointandclick.sh --dry-run
./scripts/install_pointandclick.sh --profile completo
```

Default destination: `${XDG_DATA_HOME:-$HOME/.local/share}/pointandclick`. Launchers are written to `~/.local/share/applications` as `pointandclick-<id>.desktop`; your desktop environment may need a minute to pick them up.

Examples:

```bash
./scripts/install_pointandclick.sh --games sky,queen --dir ~/Games/pointandclick
./scripts/install_pointandclick.sh --lang en --no-launchers
./scripts/install_pointandclick.sh --force --profile todos
```

## 4. Profiles

- **esencial** — six small, representative games (~190 MiB). Start here.
- **completo** — six more, including Dráscula and DreamWeb (~400 MiB extra).
- **todos** — every entry in the catalog.
- `--games` / `-Games` — explicit IDs; these ignore the profile.

IDs are the first column of `catalog.tsv`.

## 5. Verify the installation

Windows:

```powershell
Get-ChildItem "$env:LOCALAPPDATA\PointAndClick"
Get-Content "$env:LOCALAPPDATA\PointAndClick\installed.tsv"
```

Linux:

```bash
ls -R ~/.local/share/pointandclick | head -40
cat ~/.local/share/pointandclick/installed.tsv
```

Every game contains an `.installed` timestamp file. Re-running the installer without `--force`/`-Force` skips those games.

## 6. Troubleshooting

| Symptom | Fix |
|---|---|
| `No se encontró winget` | Install [winget](https://aka.ms/getwinget), Chocolatey or Scoop, or use `-SkipEngine` if ScummVM is already installed. |
| `SHA-256 mismatch` | The download may have been truncated or the upstream file changed. The script deletes the ZIP; retry. Open an issue if it persists. |
| Launcher cannot find ScummVM | Add the ScummVM folder to `PATH`, or restart the terminal after installing it. |
| Game missing in ScummVM | Use *Add Game → automatic scan* and select the game folder. |
| Download failure | Check proxy/firewall and access to `downloads.scummvm.org`. |
| Stale link | `catalog.tsv` tracks the official sources; please report it. |

## 7. Security and licensing

The installer only downloads HTTPS files from `downloads.scummvm.org` and checks the SHA-256 published by ScummVM. Games keep their own licenses (freeware/public domain as noted in `catalog.tsv`); no game binaries live in this repository. `-WithStores`/`--stores` merely opens store pages for paid recommendations — it never buys anything.
