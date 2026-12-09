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
touch secrets/ia_chave.txt && sudo chown 10001 secrets/ia_chave.txt && chmod 400 secrets/ia_chave.txt   # vazio = IA desligada; 10001 = usuário da API no contêiner
scripts/cifra-chave.sh   # uma vez: chave mestra que cifra a chave da IA cadastrada nos Ajustes
docker compose up -d   # o serviço migrar aplica as migrações antes da API subir
```

Geração do ambiente com IA: crie uma chave no Claude Console (organização com os créditos de API) e grave só no servidor, sem passar por chat, git ou histórico do shell:

```bash
read -rs CHAVE && printf '%s' "$CHAVE" | sudo tee secrets/ia_chave.txt > /dev/null && unset CHAVE
docker compose up -d api
```

Modelo e limite por usuário por dia mudam no `api.env` (`PPLANEJADOS_IA_MODELO`, padrão `claude-sonnet-5-5`; `PPLANEJADOS_IA_LIMITE_DIA`, padrão 30).

O gerente também pode cadastrar, trocar e remover a chave, o modelo e o limite em **Ajustes › Inteligência artificial**, sem abrir o servidor; o que estiver lá passa na frente do `ia_chave.txt` e do `api.env`. A chave fica cifrada no banco com a chave mestra de `secrets/cifra_chave.txt` (gerada por `scripts/cifra-chave.sh`, que nunca sobrescreve uma existente). Guarde uma cópia dessa chave mestra fora da VPS: sem ela, o backup do banco não abre a chave da IA e é preciso cadastrar de novo. Remover a chave nos Ajustes não a revoga na Anthropic: revogue também no Console.

Primeiro acesso (uma vez por ambiente): crie o gerente e depois apague `PPLANEJADOS_GERENTE_SENHA` do `api.env`.

```bash
docker compose run --rm api /app/.venv/bin/python -m app.cli criar-gerente --email voce@empresa.com.br --nome "Seu Nome"
```

## Ambiente local

Clone `pplanejados-back`, `pplanejados-front-app` e `pplanejados-front-site` na mesma pasta deste repositório e use `scripts/local.sh` (Docker com Compose v2). Nada daqui serve para servidor: senhas e segredo são de desenvolvimento e as portas ficam presas a `127.0.0.1`.

| Comando | O que faz |
|---|---|
| `scripts/local.sh banco` | Só o Postgres em `127.0.0.1:5432`. A API roda com `uv run uvicorn app.main:app --reload` e o app com `npm run dev` (o Vite manda `/api` para a API). |
| `scripts/local.sh ensaio` | Gera as imagens a partir das pastas vizinhas e sobe tudo como em produção, em HTTP: site em <http://localhost:8081>, app em <http://localhost:8082>. As migrações rodam sozinhas. |
| `scripts/local.sh gerente` | Cria `gerente@exemplo.com.br` e mostra a senha (ou use `GERENTE_SENHA=...`). |
| `GERENTE_SENHA=... scripts/local.sh exemplo` | Semeia pela API uma vendedora, um marceneiro e 6 clientes fictícios com endereço e negociações em todas as etapas do funil (uma perdida). Só roda contra localhost e não repete se já houver clientes. |
| `GERENTE_SENHA=... scripts/local.sh fumaca` | Confere API, app (inclusive link direto para uma tela), site, leitura da API pública, POST recusado no site (405), rota interna sem login (401) e login. |
| `scripts/local.sh parar` / `apagar` | Para tudo; `apagar` também apaga banco e arquivos locais. |

Já tem outro Postgres na 5432? Use `export DEV_DB_PORTA=5433` antes dos comandos (no modo `banco`, aponte a API com `PPLANEJADOS_DATABASE_URL=postgresql+psycopg://pplanejados:pplanejados@localhost:5433/pplanejados`). Ou use o seu próprio Postgres: crie o usuário e o banco `pplanejados` (senha `pplanejados`) nele e pule o `banco`.

O Nginx local (`nginx/dev/default.conf`) tem as mesmas rotas e cabeçalhos do de produção, menos HTTPS e HSTS.
