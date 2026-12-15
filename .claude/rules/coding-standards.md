---
paths:
  - "backend/**/*.cs"
  - "gateway/**/*.cs"
  - "whatsapp/**/*.cs"
  - "frontend/src/**/*.{ts,tsx}"
---

# Padrões de código

Regras de comentários e de escopo da alteração estão em "Regras importantes" do `CLAUDE.md`.

## Formatação

- Backend: `.editorconfig` + `dotnet format`.
- Frontend: `.editorconfig` + `.prettierrc.json` + ESLint (`npm run lint`).
- Formatar antes de finalizar, só nos arquivos alterados; não introduzir padrões de formatação diferentes dos existentes.

## C#

- `async/await` para I/O, sufixo `Async`, `CancellationToken ct` como último parâmetro e repassado a EF Core/HTTP. Nunca `.Result` ou `.Wait()`.
- Não usar `object`, casts ou outras formas de contornar a tipagem.
- Nullable habilitado: não suprimir com `!` sem garantia real; preferir checagem ou `ArgumentNullException.ThrowIfNull`.
- Construtor com injeção e campos `private readonly _camelCase`; seguir o estilo do arquivo (construtor primário só onde já é usado).
- Entidades encapsuladas: setters `private`, criação por construtor/factory, mudança de estado por métodos com nome de negócio (`Aprovar()`, `Cancelar()`) validando invariantes; coleções expostas como `IReadOnlyCollection<T>`.
- Leituras EF Core sem rastreamento quando não forem alteradas (`AsNoTracking`) e com projeção para DTO quando possível; evitar N+1.
- `DateTime.UtcNow` para persistência; conversão de fuso só na apresentação.
- Constantes/enums em vez de strings mágicas para status, perfis e códigos.
- Nomes de domínio em português são aceitos onde o modelo já usa (`Ativo`, `Linha`, `Romaneio`); não misturar idiomas dentro do mesmo conceito.

## Testes (.NET)

- xUnit, nos projetos `*.Tests` espelhando a camada testada; nome `Metodo_Cenario_ResultadoEsperado`.
- Toda regra de negócio nova ou bug corrigido ganha teste; para recurso tenant-scoped, incluir caso que prova que outro tenant não acessa.

## TypeScript/React

- Componentes funcionais; extrair componentes/hooks quando houver reutilização.
- Tipagem explícita, sem `any` e sem `@ts-ignore`; usar `unknown` + narrowing. `import type` para imports só de tipo.
- Nomes: componentes `PascalCase.tsx`, hooks `useAlgo.ts`, services `recurso.service.ts`.
- Estado de servidor em TanStack Query; estado global só em `contexts/` quando realmente compartilhado.
- Formulários com react-hook-form + zod; o schema zod é a fonte do tipo do form (`z.infer`).
- Estilos em CSS Modules (`Componente.module.css`); ícones de `lucide-react`; não adicionar frameworks de UI sem necessidade.
- Telas novas responsivas.
- Acessibilidade: elementos interativos são `button`/`a`, com `aria-label` quando só ícone; modais gerenciam foco (`useDialogFocus`).
- Testes com Vitest + Testing Library ao lado do arquivo (`*.test.ts(x)`).

## Geral

- Funções pequenas e com um propósito; early return em vez de aninhamento profundo.
- Não deixar código morto, `console.log`, `TODO` sem contexto ou código comentado.
