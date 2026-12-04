# Infraestrutura: decisões e recomendações

## CI/CD: GitHub Actions (recomendado) ou Jenkins

Os quatro repositórios já têm CI e segurança em **GitHub Actions** (`.github/workflows/`). A decisão final é do Pedro.

| | GitHub Actions | Jenkins |
|---|---|---|
| Servidor | Nenhum, roda no GitHub | Precisa de uma VPS própria (2 GB de RAM no mínimo) e manutenção |
| Custo | 2.000 min/mês grátis em repositório privado (plano Free) | Custo da VPS extra (~US$ 12/mês) |
| Integração com PR, Dependabot e proteção de branch | Nativa: o check verde é o que libera o merge | Via plugin e webhook |
| Segurança | Segredos por ambiente, sem servidor exposto | Mais uma máquina exposta para manter atualizada (o próprio Jenkins tem CVEs frequentes) |

**Recomendação:** GitHub Actions. Para um time pequeno, tira uma máquina inteira do caminho e os checks já ficam ligados ao fluxo `pre-develop -> develop -> main`. Se a escolha for Jenkins, os mesmos passos viram um `Jenkinsfile` por repositório.

Deploy (a montar depois da VPS confirmada): cada repositório publica a imagem no GHCR ao entrar em `develop` (tag `develop`) e em `main` (tag `main` + SHA). Um job em `pplanejados-infra` entra na VPS por SSH com chave dedicada e roda `docker compose pull && docker compose up -d`. Produção com aprovação manual via GitHub Environments.

## VPS DigitalOcean (a confirmar)

Sugestão enxuta para começar, com staging e produção separados:

| Ambiente | Droplet | Uso |
|---|---|---|
| Staging (`develop`) | Basic 2 GB / 1 vCPU (~US$ 12/mês) | Nginx + api + app + site + Postgres |
| Produção (`main`) | Basic 4 GB / 2 vCPU (~US$ 24/mês) | Nginx + api + app + site + Postgres |

Endurecimento mínimo: login só por chave SSH, root desativado, firewall da DigitalOcean liberando só 22 (do seu IP), 80 e 443; `unattended-upgrades`; backups automáticos do droplet + `pg_dump` diário para um Space. Se o banco crescer, migrar para o Managed PostgreSQL (~US$ 15/mês) e tirar o Postgres do droplet.

## Observabilidade: começar barato

Grafana + Prometheus completos pedem memória (1 a 2 GB só para eles) e manutenção. Recomendação por etapas:

1. **Agora (grátis):** Monitoring da DigitalOcean (CPU, RAM, disco, alertas por e-mail), uptime check do `/health` (UptimeRobot ou o da DigitalOcean), logs do Docker com rotação.
2. **Quando houver usuários reais:** Grafana Cloud no plano Free (10 mil séries, 50 GB de logs) recebendo métricas por um agente leve (Grafana Alloy). Mesmas telas do Grafana, sem hospedar nada.
3. **Só se o Free não bastar:** Prometheus + Grafana próprios num droplet separado.
