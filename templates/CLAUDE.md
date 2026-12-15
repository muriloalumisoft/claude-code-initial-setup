# <Nome do projeto>

<!--
Template gerado pelo claude-code-initial-setup.
Preencha as seções abaixo com o que é específico deste projeto e apague o que não se aplica.
As rules em .claude/rules/ são genéricas e apontam para as seções deste arquivo;
quando algo aqui divergir de uma rule, este arquivo vence.
Dica: rode /init no Claude Code para ele sugerir o conteúdo a partir do código.
-->

## Visão geral

<O que o sistema faz, para quem, e os principais módulos/serviços em 3–5 linhas.>

## Stack

- Backend: <linguagem/runtime, framework, ORM/driver, banco>
- Frontend: <framework, roteamento, estado/cache de dados, formulários, UI>
- Infra: <containers, nuvem, mensageria, cache, CI/CD>

## Comandos

```bash
# instalar dependências
<comando>
# rodar localmente
<comando>
# build / typecheck
<comando>
# lint / formatação
<comando>
# testes (todos | um arquivo | um teste por nome | com cobertura)
<comando>
# migrations
<comando>
```

## Arquitetura

<Camadas/módulos e a regra de dependência entre eles; onde fica cada coisa (entidades, casos de uso, DTOs, validação, acesso a dados, integrações, mensageria, DI); padrões adotados e os que NÃO devem ser introduzidos.>

## Convenções de API

- Prefixo e padrão de rotas: <ex.: /api/<recurso-plural>>
- Formato de erro: <ex.: Problem Details | { success, error: { code, message } }>
- Tipo paginado: <nome e campos>
- Rotas legadas fora do padrão (não renomear): <lista>
- Consumidores dos contratos (checar antes de breaking change): <frontend, apps, integrações, outros serviços>

## Tratamento de erros

<Tipo de resultado (ex.: Result/Error), onde ficam os catálogos de erro, exceção de domínio, handler global.>

## Autenticação e autorização

<Mecanismo (JWT, sessão, API key), perfis/permissões, policies, middlewares e helpers de identidade.>

## Multi-tenancy

<Apague se não for multi-tenant. Como o tenant é resolvido, como as consultas são filtradas, helpers existentes.>

## Configuração e ambientes

<Ambientes (dev/hml/prd), onde ficam as configurações e secrets de cada um, arquivo de dev (.env.example, docker-compose).>

## Observabilidade

<Biblioteca de log, destinos (APM, OpenTelemetry), correlation id, trilhas de auditoria existentes.>

## Testes

<Frameworks, onde ficam os testes, convenção de nomes, fixtures/builders existentes, testes que dependem de infraestrutura.>

## Helpers e componentes existentes

<Lista curta do que deve ser reutilizado antes de criar algo novo.>

## Pontos de atenção

<Classes/módulos grandes demais para crescer, pontos quentes de performance, áreas sem testes, backlog de refatoração.>

## Git e fluxo de trabalho

- Branch base para PRs: <ex.: main | develop>
- Padrão de commit: <ex.: Conventional Commits>
- Specs/documentação de funcionalidades: <pasta>

## Regras importantes

- Fazer a menor alteração que resolve a tarefa; não refatorar, renomear ou reformatar o que não é da tarefa.
- Comentários só para explicar o porquê não óbvio; nada de comentário que repete o código.
- Nunca expor ou versionar secrets.
- Antes de mudar contrato (API, evento, banco), verificar os consumidores listados acima.
- <outras regras do projeto>
