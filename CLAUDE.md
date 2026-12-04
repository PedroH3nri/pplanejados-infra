# pplanejados-infra: regras do projeto

## Projeto

SaaS interno para uma empresa de móveis planejados: orçamentos, negociações, pedidos, clientes e obras em aberto,
mais um site estático público com portfólio, serviços em 3D e avaliações de clientes. São quatro repositórios:

| Repositório | Conteúdo |
|---|---|
| `pplanejados-back` | API Python (FastAPI), estrutura MDSC por módulo |
| `pplanejados-front-app` | Sistema interno em Vue 3 (uso dos funcionários) |
| `pplanejados-front-site` | Site estático público: portfólio, serviços em 3D e avaliações |
| `pplanejados-infra` | Docker Compose, Nginx, CI/CD e documentação de infraestrutura |

Estas regras valem para qualquer pessoa ou agente que escreva código aqui. Na dúvida, pergunte antes.

## Regra 1: branches e entrega

| Branch | Ambiente | Entra como |
|---|---|---|
| `pre-develop` | Desenvolvimento | Todo código nasce aqui: branch de feature a partir de `pre-develop` e PR de volta para ela. |
| `develop` | Staging | Só via PR `pre-develop -> develop`, com CI e testes verdes. |
| `main` | Produção | Só via PR `develop -> main`, depois de validado em staging **e** de auditoria de segurança e de código. |

- Nunca commitar direto em `develop` ou `main`, nunca usar `--force` nelas.
- Nomes: `feat/<modulo>-<descricao>`, `fix/<modulo>-<descricao>`. Urgência em produção: `hotfix/<descricao>` a partir de `main`, que depois volta para `develop` e `pre-develop`.
- O job `Fluxo de branches` do CI barra PR que pule etapa.
- Auditoria antes de `main`: rodar `/security-review` e `/code-review` no diff `main...develop`, resolver os achados e marcar o checklist do PR.

## Regra 2: organização por módulo

Tudo é organizado **pelo nome do módulo de negócio** (`clientes`, `orcamentos`, `negociacoes`, `pedidos`, `obras`, `avaliacoes`, `portfolio`...), com as subpastas dentro dele. Módulo novo é pasta nova com a mesma estrutura, no back e nos fronts com o mesmo nome.

### Conteúdo deste repositório

```
docker-compose.yml   stack da VPS: nginx -> site, app e api -> db (db em rede interna)
nginx/               proxy reverso: site e app em domínios separados, HTTPS, cabeçalhos de segurança
scripts/             automações (proteção de branches)
docs/                decisões: CI/CD, VPS, observabilidade, skills
```

- Só o Nginx publica portas. Banco nunca exposto para fora da rede `data`.
- No domínio do site só passa `/api/publico/`, e só leitura (GET).
- Imagens vêm do GHCR, publicadas por `pplanejados-back`, `pplanejados-front-app` e `pplanejados-front-site`, com tag fixa por ambiente.
- Senha do banco por Docker secret (`secrets/db_password.txt`, fora do git).

## Regra 3: infraestrutura

VPS na DigitalOcean (tamanho a confirmar), Docker, Nginx como proxy reverso (único serviço exposto) e PostgreSQL em rede interna.
Segredos só em variáveis de ambiente ou Docker secrets; `.env` nunca vai para o git (só `.env.example`). Detalhes em `pplanejados-infra`.

## Regra 4: UI e UX

Visual limpo e elegante, seletor de tema claro/escuro, cores e animações em inputs e botões, principalmente no hover. Detalhes em `pplanejados-front-app`.

## Regra 5: protótipo antes de tela

**Nenhuma tela é implementada sem protótipo aprovado.** Para feature com interface:

1. Plano de implementação da feature (`superpowers:brainstorming`, depois `superpowers:writing-plans`).
2. Protótipo das telas apresentado ao Pedro.
3. Aprovação explícita do Pedro.
4. Só então a implementação. O link do protótipo aprovado vai no PR.

## Regra 6: segurança

Toda mudança, de front, back ou infra, é verificada contra vazamento de dados, exploits, bypass e backdoor.

- **No código:** toda entrada validada; SQL só por ORM ou parâmetros; toda rota autenticada e com checagem de permissão; dados pessoais de clientes (nome, telefone, endereço, CPF/CNPJ) fora de logs; sem `eval`, código ofuscado ou chamada de rede sem explicação; nenhuma dependência nova sem justificativa.
- **No CI (`.github/workflows/security.yml`):** gitleaks (segredos), semgrep (SAST), trivy (vulnerabilidades e misconfig) e o auditor de dependências do repositório. Falha bloqueia o merge.
- **Dependabot (`.github/dependabot.yml`):** PRs semanais contra `pre-develop`.
- GitHub Actions sempre fixadas por SHA de commit, com a versão em comentário.
- Antes de `main`: `/security-review` obrigatório.

## Skills

| Skill | Para que | Quando usar |
|---|---|---|
| superpowers | Metodologia: brainstorming, plano, TDD, revisão | Toda feature nova. |
| impeccable | Vocabulário e revisão de design, detector de "cara de IA" | Toda tela no `pplanejados-front-app`, depois do protótipo aprovado. |
| graphify | Grafo de conhecimento do código | Antes de mexer em módulo que você não conhece. |

Instalação e cuidados: `docs/skills.md` em `pplanejados-infra`.
