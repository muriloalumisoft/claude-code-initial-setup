---
paths:
  - "backend/src/Egshop.Api/**/*.cs"
  - "backend/src/Egshop.Application/DTOs/**/*.cs"
  - "frontend/src/services/**/*.ts"
---

# Design de API

## Rotas

- Prefixo `api/` + recurso no plural, em inglês e kebab-case: `api/products`, `api/supplier-associations`.
- Recurso filho aninhado só quando não existe fora do pai: `api/products/{productId:guid}/similarities`.
- Áreas: `api/admin/*` (super admin), `api/client/*` (portal do cliente), `api/public/*` (anônimo), `api/integration` (ERP/CEM via API key).
- Existem rotas legadas fora do padrão (`api/cliente/*`, `api/licences`, `api/[controller]`). Não renomear sem pedido explícito — quebra frontend e integrações; rotas novas seguem o padrão acima.
- Sempre restringir o tipo do parâmetro de rota (`{id:guid}`).

## Controllers

- `[ApiController]`, `[Route(...)]`, `[Produces("application/json")]` e autorização explícita na classe (ver `security.md`).
- Toda action recebe `CancellationToken ct = default` e repassa ao service.
- Declarar `[ProducesResponseType]` para cada status possível; o Swagger é a documentação dos consumidores.
- Retornar `ActionResult<TDto>`, nunca entidades de domínio.

## Status HTTP

| Situação                                        | Status |
| ----------------------------------------------- | ------ |
| Leitura ok / atualização ok com corpo           | 200    |
| Criação                                         | 201 + `CreatedAtAction` |
| Ação sem corpo de retorno                       | 204    |
| Entrada inválida / regra de negócio violada     | 400    |
| Sem autenticação                                | 401    |
| Autenticado sem permissão / fora do tenant      | 403 (ou 404 para não revelar existência) |
| Não encontrado                                  | 404    |
| Duplicidade / concorrência                      | 409    |

## Corpo de erro

- Resposta de erro segue `ApiErrorResponse` (`Application/DTOs/Common/ApiResponse.cs`): `{ success: false, error: { code, message, details? } }`.
- Códigos genéricos em `ErrorCodes` (`VALIDATION_ERROR`, `NOT_FOUND`, `DUPLICATE_ENTITY`…); códigos de domínio no formato `Agregado.Motivo` vindos de `Domain/Errors`.
- `message` em pt-BR, pronta para exibir ao usuário. Nunca incluir stack trace, SQL ou detalhes internos fora de Development.
- Controllers antigos retornam `new { code, message }` anônimo; em código novo preferir `ApiErrorResponse`, sem refatorar os antigos fora do escopo.

## DTOs e serialização

- JSON em camelCase e enums como string (configurado globalmente) — não sobrescrever por endpoint.
- Request e response são tipos separados (`Create<X>Request`, `Update<X>Request`, `<X>Dto`); usar `record` quando o padrão vizinho usar.
- Listagens paginadas retornam `PagedResult<T>` (ou `CursorPagedResult<T>` onde já existe), com `page`/`pageSize` limitados no backend.
- Nunca aceitar `TenantId`, `UserId` ou perfil no body para decidir acesso — vêm do token.

## Compatibilidade

- Remover/renomear campo, mudar tipo ou status é breaking change. Na checagem de consumidores do `CLAUDE.md`, olhar `frontend/src/services` e os contratos ERP em `Docs/integracao-erp-*.md`.
- Campos novos em response devem ser aditivos; campos novos em request devem ser opcionais ou ter default quando consumidos por integrações.

## Frontend

- Um `<recurso>.service.ts` por recurso, com tipos de request/response explícitos espelhando os DTOs.
- Erros de API lidos de `error.response.data.error.message`; não reconstruir mensagens no cliente.
