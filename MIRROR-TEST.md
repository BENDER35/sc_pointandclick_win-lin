# Verificación del espejo bidireccional

Repositorios:

- GitHub: `BENDER35/sc_pointandclick_win-lin`
- GitLab: `BENDER_5000/sc_pointandclick_win-lin`

| Prueba | Resultado | Evidencia |
|---|---|---|
| Commit inicial desde GitHub aparece en GitLab | ✅ | `actions/checkout` + `tools/mirror.sh`; workflow `46308047892` → "Espejo actualizado" |
| GitLab CI sin cambios no vuelve a empujar (anti-bucle) | ✅ | Pipeline `3129520802` → "Ya sincronizados ... nada que hacer" |
| Fallo por checkout en HEAD desacoplado | detectado y corregido | Pipeline `3129519424` falló; `mirror.sh` ahora usa `HEAD` como origen alternativo |
| Fallo por variable `GH_PAT` no mapeada | detectado y corregido | Pipeline `3129521527` falló; `.gitlab-ci.yml` exporta `GH_TOKEN="$GH_PAT"` |
| Commit creado directamente en GitLab (`0cd5de2`) se propaga a GitHub | ⏳ ver abajo | En curso tras la corrección |

## Configuración de secretos

- GitHub Actions → Secrets and variables → Actions: `GL_PAT` (token de proyecto de GitLab con `api` + `write_repository`, caduca 2027-11-29).
- GitLab → Settings → CI/CD → Variables: `GH_PAT` (masked, protected).

## Cómo repetir la comprobación

```bash
GH_TOKEN=$(gh auth token)
GL_TOKEN=<token de GitLab con write_repository>
export GH_TOKEN GL_TOKEN
./tools/check_mirror.sh
```

El script imprime el SHA de `main` en ambos remotos y termina con `OK: el espejo está sincronizado` si coinciden.

> `tools/mirror.sh` nunca fuerza un push: si las dos ramas divergen, falla con código 3 y pide resolución manual.

## Propagación GitLab -> GitHub (segunda comprobación)

Commit creado solo en GitLab para verificar el empuje inverso con `GH_PAT` ya mapeado.
