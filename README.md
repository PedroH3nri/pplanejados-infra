# pplanejados-infra

Infraestrutura do PPlanejados (site público + sistema interno): Docker Compose da VPS, Nginx, CI/CD e decisões de infraestrutura.
Regras do projeto em [`CLAUDE.md`](CLAUDE.md).

- [`docs/infra.md`](docs/infra.md): CI/CD, VPS e observabilidade
- [`docs/skills.md`](docs/skills.md): skills do Claude Code (superpowers, impeccable, graphify)
- [`scripts/protect-branches.sh`](scripts/protect-branches.sh): proteção de `main`, `develop` e `pre-develop`

## Subir a stack

```bash
cp .env.example .env && cp api.env.example api.env   # preencha os valores e os domínios
mkdir -p secrets && openssl rand -base64 32 > secrets/db_password.txt
docker compose up -d
```
