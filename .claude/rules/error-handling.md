---
paths:
  - "backend/**/*.cs"
  - "gateway/**/*.cs"
  - "whatsapp/**/*.cs"
  - "frontend/src/**/*.{ts,tsx}"
---

# Tratamento de erros

## Três tipos de falha

| Tipo                                  | Mecanismo                                                             |
| ------------------------------------- | --------------------------------------------------------------------- |
| Entrada inválida (formato, obrigatório) | FluentValidation em `Application/Validators` → 400 automático        |
| Falha de negócio esperada             | `Result`/`Result<T>` com `Error` de `Domain/Errors`                   |
| Falha inesperada / infraestrutura     | Exceção propagada até `ExceptionHandlerMiddleware`                    |

- Entidades lançam `DomainException` ao violar invariantes; o service captura e retorna `Result.Failure(...)`. `DomainException` **não** é mapeada no middleware global — se escapar, vira 500.
- Não usar exceção para controle de fluxo esperado (não encontrado, duplicidade previsível, permissão).
- Novo `Error` vai no `<Agregado>Errors.cs` correspondente, com código `Agregado.Motivo` e mensagem em pt-BR para o usuário final.

## Middleware global

- `ExceptionHandlerMiddleware` é o único ponto que transforma exceção não tratada em resposta HTTP; não duplicar `try/catch` genérico em controllers.
- O mapeamento por `InvalidOperationException` com mensagem contendo "não encontrad" é legado; não depender disso em código novo — retornar `Result` com erro `NotFound`.
- `X-Correlation-Id` é propagado/gerado ali; manter ao criar novos middlewares.

## try/catch

- Capturar só exceções específicas que você sabe tratar (`HttpRequestException`, `DbUpdateConcurrencyException`, exceções de cliente externo como `CemDesktopApiException`).
- Nunca `catch (Exception) { }` silencioso. Se capturar para continuar (ex.: item de lote, consumidor de fila), logar com contexto e registrar a falha.
- Ao relançar, usar `throw;` (não `throw ex;`) ou encapsular preservando `innerException`.
- `OperationCanceledException` causada pelo `CancellationToken` da requisição não é erro: deixar propagar, não logar como Error.

## Integrações e mensageria

- Falha de cliente externo vira exceção tipada em `Application/Exceptions` (`<Sistema>ApiException`) com status/código do parceiro, sem expor payload sensível na mensagem.
- Consumidores RabbitMQ devem ser idempotentes e decidir explicitamente entre ack, retry e dead-letter; erro de deserialização/validação não deve entrar em loop de retry.
- Erros retornados ao ERP/CEM seguem o contrato documentado em `Docs/integracao-erp-*.md` — não inventar formato.

## Frontend

- Erros de requisição tratados no hook (`onError` do TanStack Query) ou na página, exibindo `error.response.data.error.message` quando houver; fallback genérico em pt-BR.
- Tipar o erro (`AxiosError<ApiErrorResponse>`), sem `any`.
- 401 já é tratado pelo interceptor de refresh em `api.ts`; não reimplementar por tela.
- Não engolir erro com `catch {}` vazio; se ignorar intencionalmente, deixar claro no código por quê.
