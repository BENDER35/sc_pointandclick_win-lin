# Verificación del espejo bidireccional

Repositorios:

- GitHub: `BENDER35/sc_pointandclick_win-lin`
- GitLab: `BENDER_5000/sc_pointandclick_win-lin`

Fecha de la verificación: 2026-11-29.

| Prueba | Resultado | Evidencia |
|---|---|---|
| Commit inicial desde GitHub aparece en GitLab | ✅ | Workflow `46308047892` → `Espejo actualizado: main -> 1378f76` |
| GitLab CI no vuelve a empujar cuando ya están iguales (anti-bucle) | ✅ | Pipeline `3129520802` → `Ya sincronizados ... nada que hacer` |
| Fallo por checkout en HEAD desacoplado | detectado y corregido | Pipeline `3129519424` falló; `mirror.sh` ahora usa `HEAD` como origen alternativo |
| Fallo por variable `GH_PAT` no mapeada | detectado y corregido | Pipeline `3129521527` falló; `.gitlab-ci.yml` exporta `GH_TOKEN="$GH_PAT"` |
| Commit creado directamente en GitLab (`0cd5de2`) se integra en GitHub | ✅ | El commit pasó a formar parte de la historia de GitHub |
| Segundo commit solo en GitLab (`2b7c25b`) se empuja a GitHub | ✅ | Pipeline `3129524500` → `Espejo actualizado: main -> 2b7c25b` |
| El workflow de GitHub no devuelve ese mismo commit (sin bucle) | ✅ | Workflow `46308405100` → `Ya sincronizados en main (2b7c25b): nada que hacer` |
| Igualdad de SHA final en ambos remotos | ✅ | `tools/check_mirror.sh` → `OK: el espejo está sincronizado` |

SHA verificado en ambos extremos: `2b7c25bb7869d9589e497d6c290ec7e9ea0a86d6`.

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
