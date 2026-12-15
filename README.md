# claude-code-initial-setup

Setup inicial e reutilizável do [Claude Code](https://docs.claude.com/en/docs/claude-code) para **qualquer projeto**, independente de linguagem ou framework.

Ele reúne rules (boas práticas), agents (revisores) e skills (fluxos guiados) genéricos. O que é específico de cada projeto (stack, comandos, arquitetura, convenções) fica no `CLAUDE.md` do próprio projeto, criado a partir do template incluído aqui.

## Como funciona

```
setup genérico (este repo)          projeto
──────────────────────────          ──────────────────────────────────
.claude/rules/*      ──────────▶    "como fazer bem" (qualquer stack)
.claude/agents/*     ──────────▶    revisores de arquitetura e segurança
.claude/skills/*     ──────────▶    fluxos de testes e performance
templates/CLAUDE.md  ──────────▶    CLAUDE.md  ◀── você preenche com o
                                                  que é do projeto
```

As rules não citam nenhuma tecnologia específica. Sempre que precisam de um detalhe do projeto (formato de erro da API, branch base, onde ficam os testes, helpers existentes…), elas consultam a seção correspondente do `CLAUDE.md`. **Se o `CLAUDE.md` divergir de uma rule, o `CLAUDE.md` vence.**

## Estrutura

```
.claude/
├── agents/
│   ├── arch-reviewer.md        # revisão de arquitetura, API, erros, logs e padrões
│   └── security-auditor.md     # auditoria de segurança (authz, IDOR, multi-tenant, secrets)
├── rules/
│   ├── api-design.md           # rotas, status HTTP, formato de erro, compatibilidade
│   ├── architecture.md         # camadas, dependências, abstrações, frontend
│   ├── coding-standards.md     # formatação, tipagem, async, nomes, testes
│   ├── configuration.md        # settings, ambientes, secrets, resiliência
│   ├── design-principles.md    # SOLID, YAGNI, KISS, DRY, CQS, patterns, refatoração
│   ├── error-handling.md       # tipos de falha, handler global, integrações
│   ├── observability.md        # logs estruturados, níveis, contexto, o que não logar
│   └── security.md             # isolamento de dados, authn/authz, entrada, frontend
└── skills/
    ├── performance-engineering/SKILL.md   # /performance-engineering
    └── test-engineering/SKILL.md          # /test-engineering
templates/
└── CLAUDE.md                   # template do CLAUDE.md do projeto
install.ps1                     # instalador (Windows/PowerShell)
install.sh                      # instalador (Linux/macOS/Git Bash)
```

## Instalação em um projeto

Clone este repositório uma vez e rode o instalador apontando para o projeto:

**Windows (PowerShell)**

```powershell
.\install.ps1 -Target C:\caminho\do\projeto
```

**Linux / macOS / Git Bash**

```bash
./install.sh /caminho/do/projeto
```

O instalador:

- copia `.claude/` (agents, rules e skills) para o projeto;
- cria o `CLAUDE.md` a partir do template **se o projeto ainda não tiver um**;
- **não sobrescreve** arquivos que já existem. Para atualizar com a versão mais nova deste repo, use `-Force` (PowerShell) ou `--force` (bash). Atenção: isso substitui as customizações que você tenha feito nesses arquivos.

Depois de instalar:

1. Abra o projeto no Claude Code e preencha o `CLAUDE.md`. Uma forma rápida é rodar `/init` e pedir que ele complete o template a partir do código.
2. Apague do `CLAUDE.md` as seções que não se aplicam (ex.: "Multi-tenancy").
3. Versione `.claude/` e `CLAUDE.md` no repositório do projeto, para todo o time usar o mesmo setup.

## Uso

### Rules

São carregadas automaticamente pelo Claude Code e valem para todo o código. Não é preciso fazer nada.

Se quiser que uma rule só seja carregada para certos arquivos (para economizar contexto em projetos grandes), adicione um frontmatter `paths` no início dela:

```markdown
---
paths:
  - "src/api/**/*"
---
```

### Agents

Revisores somente leitura: não alteram arquivos nem fazem commit. Use antes de abrir um PR:

- `arch-reviewer`: *"use o arch-reviewer para revisar minhas alterações"*
- `security-auditor`: *"rode o security-auditor na branch atual"*

Sem um alvo informado, eles revisam o diff local ou, se não houver, o diff da branch contra a branch base definida no `CLAUDE.md`.

### Skills

São acionadas só quando você chama explicitamente:

- `/test-engineering <objetivo>`: estratégia de testes, cobertura, regressão, testes flaky.
  Ex.: `/test-engineering cobrir o cálculo de frete`
- `/performance-engineering <sintoma>`: investigação de gargalos com medição de antes e depois.
  Ex.: `/performance-engineering GET /api/orders lento com muitos registros`

Ambas descobrem primeiro o ferramental do projeto (frameworks, comandos, ferramentas de profiling) e não instalam nada sem perguntar.

## Personalização

- **Ajuste por projeto:** prefira escrever a exceção no `CLAUDE.md` do projeto em vez de editar a rule. Assim você continua podendo atualizar o setup com `-Force`.
- **Regras para uma stack:** se você usa muito uma stack (ex.: .NET, Node, Python), crie rules extras no projeto (ex.: `.claude/rules/dotnet.md`) com `paths` restritos aos arquivos daquela linguagem.
- **Evoluir o setup:** melhorias que valem para todos os projetos entram neste repositório. Depois é só reinstalar nos projetos com `-Force`.

## Idioma

Rules, agents e skills estão em pt-BR, e os agents respondem em pt-BR.
