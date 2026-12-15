---
paths:
  - "backend/**/*.cs"
  - "gateway/**/*.cs"
  - "whatsapp/**/*.cs"
---

# Observabilidade

Logs: Serilog (console, arquivo em `Logs/`, Application Insights). Startup passa por `StartupLogger`.

## Logging estruturado

- Sempre message template com placeholders nomeados em PascalCase: `_logger.LogInformation("Pedido {OrderId} enviado ao ERP do tenant {TenantId}", orderId, tenantId)`.
- Nunca interpolação (`$"..."`) ou concatenação na mensagem de log.
- Objetos complexos com `{@Objeto}` apenas quando pequenos e sem dados sensíveis.
- Injetar `ILogger<T>` da própria classe.

## Níveis

| Nível       | Quando                                                                       |
| ----------- | ---------------------------------------------------------------------------- |
| Debug       | Detalhe útil só em investigação local                                         |
| Information | Marcos de negócio e de integração (pedido enviado, orçamento importado, evento publicado) |
| Warning     | Situação anormal recuperável (retry, dado ignorado, config ausente com fallback) |
| Error       | Operação falhou e precisa de atenção; sempre passar a exceção como 1º argumento |
| Critical    | Serviço não consegue operar                                                   |

- Não logar em Information dentro de loops de alto volume.
- Não logar a mesma exceção em várias camadas: quem trata, loga; quem relança, não.

## Contexto obrigatório

- Em operações tenant-scoped incluir `TenantId`; em integrações, o identificador externo (número do pedido ERP, id do orçamento CEM, `wamid` do WhatsApp).
- Preservar `X-Correlation-Id` e propagá-lo em chamadas HTTP e mensagens RabbitMQ entre backend, gateway e whatsapp.
- Ao publicar/consumir evento, logar tipo do evento e id da mensagem.

## O que nunca logar

- Senhas, tokens JWT/refresh, API keys, `AppSecret`, connection strings, cookies, headers `Authorization`/`X-Api-Key`.
- Documentos pessoais (CPF/CNPJ completos quando não necessários), telefones e conteúdo de mensagens do WhatsApp em nível acima de Debug.
- Payloads completos de request/response — a auditoria de ERP já é feita por `ErpHttpAuditMiddleware`; não duplicar.

## Auditoria

- `AuditLogMiddleware` e `ErpHttpAuditMiddleware` são trilhas de auditoria: não desativar, não reduzir o que registram e não mudar a ordem no pipeline sem pedido explícito.
- Mudanças de estado relevantes de orçamentos seguem o histórico existente (`QuoteHistoryInterceptor`); usar o mesmo mecanismo para novas entidades auditáveis em vez de criar outro.
