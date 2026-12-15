---
paths:
  - "backend/**/*.cs"
  - "gateway/**/*.cs"
  - "whatsapp/**/*.cs"
  - "frontend/src/**/*.{ts,tsx}"
---

# Princípios de design

Clean Code, SOLID, YAGNI, KISS e design patterns aplicados **ao código que a tarefa toca**, sem refatorar o que não é da tarefa (regra da menor alteração do `CLAUDE.md`). Complementa `architecture.md`, `coding-standards.md` e `error-handling.md`, sem repeti-los. Backlog priorizado de refatorações: `Docs/planos/2026-12-15-boas-praticas-refatoracao.md`.

## Refatoração

- Não muda comportamento: status HTTP, corpo de resposta, códigos e mensagens de erro ficam iguais.
- Testes existentes não são alterados para passar; antes de refatorar código sem testes, escrever teste de caracterização.
- Se as cópias a unificar divergirem, unificar só as idênticas e sinalizar a diferença em vez de escolher um comportamento.
- Refatoração vai em commit `refactor(...)` próprio, separado de `feat`/`fix`.

## SOLID

- **SRP:** uma classe por caso de uso ou agregado. Não aumentar classes que já são grandes demais (`OrcamentoService`, `OrcamentoItemService`, `ManufacturerQuoteService`, `ConversationOrchestrator`, `ErpWebhookService`): código novo vai para uma classe nova e coesa, injetada onde for usada.
- **OCP:** `switch`/`if` que cresce a cada novo tipo, status ou canal vira Strategy, mapa ou método polimórfico.
- **ISP:** interface pensada para quem a consome; ao tocar numa interface grande (`IOrcamentoService`), preferir uma interface nova e menor a acrescentar membros.
- **DIP:** depender de abstração na fronteira de camada e de serviços externos, seguindo os critérios de `architecture.md` para criar interfaces. Nunca chamar `BuildServiceProvider()` durante o registro, nem dar `new` em dependências com I/O. Em código novo que depende de horário, receber `TimeProvider` (sempre em UTC).

## YAGNI, KISS e DRY

- Nada de abstração, parâmetro, configuração ou extensibilidade para um uso hipotético. Repetir três linhas simples é melhor que uma abstração prematura.
- Unificar duplicação que carrega regra de negócio (cálculo, transição de status, montagem de payload para integração); duplicação acidental e trivial pode ficar.
- Antes de criar um helper, reutilizar o existente:
  - **Backend:** `ForTenant()` (`Application/Extensions`) para filtro de tenant; catálogos `Domain/Errors/*Errors.cs`; `ResultExtensions.ToActionResult` (`Api/Extensions`); `PanelClaimsExtensions`, `ITenantContext` e `ICurrentUserProvider` para identidade; constantes `Policies` e `QuoteRoles` (`Api/Auth`); `UtcDate.Normalize`; mappers em `Application/Mappers`; `TemporaryPassword` para senhas.
  - **Frontend:** `utils/formatters.ts` (moeda, data, documentos), `utils/apiError.ts` (`isHttpStatus`), `utils/orderStatus.ts`, `utils/permissions.ts`, `hooks/useDebounce.ts`, `Modal`, `ConfirmModal`, `LoadingSpinner`, `FullScreenLoader`, `Pagination`.
- Não classificar erro nem decidir fluxo pelo texto de uma mensagem; usar código, tipo ou outcome tipado.

## Consultas e comandos (CQS)

- Métodos `Get*`/`List*` e endpoints `GET` não gravam nem disparam efeito colateral.
- Serviços orquestram (carregam, chamam métodos da entidade, persistem); a regra de negócio fica na entidade.

## Design patterns

Usar só quando removem complexidade real; preferir os que já existem no repo:

| Padrão          | Quando                                                           | Exemplo no EGShop                                      |
| --------------- | ---------------------------------------------------------------- | ------------------------------------------------------ |
| Strategy        | Variação por tipo, status ou canal                               | Perfil × componente; público do orçamento              |
| Template Method | Fluxos com o mesmo esqueleto e passos que variam                 | Webhooks do ERP; importações XLS/MOF                   |
| Factory/Builder | Objeto grande montado da mesma forma em mais de um lugar         | Request de pedido gerado a partir do orçamento         |
| Decorator       | Comportamento transversal sem poluir o serviço                   | Auditoria de integração; cache                         |
| State           | Máquina de estados com muitas transições                         | Conversa do WhatsApp (`ConversationOrchestrator`)      |

Não introduzir MediatR, repositório genérico, AutoMapper ou outras camadas novas (ver `architecture.md`).

## Frontend

- O componente cuida de renderizar; cálculo, formatação e regra ficam em hooks ou `utils/`, com teste.
- Comparar status com predicados ou constantes de `utils/` e `types/`, não com literais espalhados.
- Componente com mais de ~300 linhas ou muitos `useState` é sinal para extrair hook ou subcomponente.
- Telas parecidas (detalhe de pedido, detalhe de orçamento) compartilham hook e componentes em vez de copiar a página.
