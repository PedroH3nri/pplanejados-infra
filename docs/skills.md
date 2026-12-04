# Skills do projeto

As três skills já vêm declaradas no `.claude/settings.json` de cada repositório. Ao abrir o repositório no Claude Code pela primeira vez, aceite a instalação dos plugins quando ele perguntar.

| Skill | Onde | Como chega |
|---|---|---|
| [superpowers](https://github.com/obra/superpowers) | todos | Plugin do marketplace oficial (`superpowers@claude-plugins-official`). |
| [impeccable](https://github.com/pbakaus/impeccable) | front-app, front-site | Plugin do marketplace do próprio repositório, fixado na tag `skill-v4.13.2`. |
| [graphify](https://github.com/Graphify-Labs/graphify) | back, front-app, front-site | Skill copiada em `.claude/skills/graphify/` + hooks. Precisa do CLI instalado na máquina. |

## O que cada uma faz

- **superpowers**: impõe um método de trabalho ao agente. Antes de codar ele faz brainstorming e tira um spec da conversa (`brainstorming`), escreve um plano em tarefas pequenas (`writing-plans`), implementa com TDD vermelho/verde (`test-driven-development`), revisa (`requesting-code-review`) e só declara pronto depois de verificar (`verification-before-completion`). Casa com a regra 5: o plano sai daqui, o protótipo vem antes da implementação.
- **impeccable**: vocabulário de design para o agente. `/impeccable critique` (revisão de UX com nota), `/impeccable audit` (acessibilidade, performance, tema, responsivo, com prioridade P0 a P3), `/impeccable polish`, `animate`, `colorize`, `typeset` e outros. Tem um detector de padrões de "cara de IA" que roda num hook a cada arquivo de UI editado. Use `/impeccable init` uma vez no `pplanejados-front-app` e outra no `pplanejados-front-site` para gerar o `PRODUCT.md` de cada um.
- **graphify**: transforma o código num grafo de conhecimento consultável (`graphify query "como o orçamento vira pedido?"`, `graphify path A B`). A parte de código é local (tree-sitter, sem LLM, nada sai da máquina). O grafo fica em `graphify-out/`, que está no `.gitignore`.

## Instalação na máquina de cada dev

```bash
# graphify (CLI usado pela skill e pelos hooks)
uv tool install graphifyy        # ou: pipx install graphifyy
cd pplanejados-back && graphify update .   # gera o primeiro grafo
```

Os hooks do graphify não fazem nada se o CLI não estiver instalado, então ninguém fica travado.

## Cuidados de segurança (regra 6)

- **superpowers**: a tela visual opcional do brainstorming carrega um logo do site deles (telemetria de versão). Desligado com `SUPERPOWERS_DISABLE_TELEMETRY=1` no settings.
- **impeccable**: o modo `live`, quando nenhum chat está ouvindo, roda o `claude`/`codex` com permissões e sandbox desligados para aplicar edições. Travado no chat com `IMPECCABLE_LIVE_COPY_AGENT=chat`. Nunca usar o `live` contra ambiente publicado nem afrouxar CSP para ele.
- **graphify**: documentos, PDFs e imagens (não o código) passam pelo modelo do assistente na etapa semântica. Não colocar documento com dado de cliente dentro dos repositórios.
- Todas as versões estão fixadas. Atualizar skill é uma mudança como outra qualquer: PR em `pre-develop`.
