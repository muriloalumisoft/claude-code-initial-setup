# Padrões de código

Regras de comentários e de escopo da alteração estão em "Regras importantes" do `CLAUDE.md`. Ferramentas de formatação/lint, convenções de nomes e bibliotecas do projeto também ficam lá. Estas regras valem para qualquer linguagem.

## Formatação e lint

- Usar o formatador e o linter configurados no projeto (`.editorconfig`, configs na raiz, scripts no `CLAUDE.md`).
- Formatar antes de finalizar, só nos arquivos alterados; não introduzir estilo diferente do existente.
- Não desabilitar regra de lint para fazer o código passar; corrigir a causa. Se a exceção for legítima, restrita à linha e justificada.

## Tipagem

- Em linguagens tipadas (ou com type hints), tipar explicitamente fronteiras públicas e não contornar o sistema de tipos (`any`, `object`, `dynamic`, casts forçados, `# type: ignore`, `@ts-ignore`, `!` não nulo sem garantia).
- Tratar ausência de valor explicitamente (null/None/undefined/Option) em vez de assumir que existe.

## Assincronismo e recursos

- I/O assíncrono de ponta a ponta onde a stack for assíncrona; nunca bloquear esperando uma operação assíncrona.
- Propagar cancelamento/timeout para chamadas de banco e rede quando suportado.
- Liberar recursos (arquivos, conexões, streams) com o mecanismo da linguagem (`using`, `with`, `defer`, `try/finally`).

## Modelo de domínio

- Estado alterado por operações com nome de negócio que validam invariantes, em vez de atribuição livre de campos.
- Constantes/enums em vez de strings e números mágicos para status, perfis e códigos.
- Datas persistidas em UTC; conversão de fuso só na apresentação. Código que depende de horário recebe o relógio por injeção, para ser testável.
- Não misturar idiomas dentro do mesmo conceito; seguir a língua que o domínio já usa.

## Nomes

- Nomes descritivos e no vocabulário do domínio; evitar abreviações obscuras.
- Seguir a convenção de nomes da linguagem e do projeto (arquivos, classes, funções, variáveis).

## Testes

- Toda regra de negócio nova ou bug corrigido ganha teste. Em recurso com dono/tenant, incluir caso que prova que outro dono/tenant não acessa.
- Testes seguem o framework, a localização e a convenção de nomes já adotados no projeto (ver skill `test-engineering`).

## Frontend

- Componentes pequenos e focados; extrair componente/hook/função quando houver reutilização.
- Formulários validados por schema, com o tipo do formulário derivado do schema quando a stack permitir.
- Telas novas responsivas e acessíveis: elementos interativos semânticos (`button`, `a`), rótulo acessível quando só ícone, foco gerenciado em modais.
- Não adicionar bibliotecas de UI novas sem necessidade.

## Geral

- Funções pequenas e com um propósito; early return em vez de aninhamento profundo.
- Não deixar código morto, logs de depuração, `TODO` sem contexto ou código comentado.
