# Observabilidade

Biblioteca de log, destinos (console, arquivo, APM, OpenTelemetry), métricas, tracing e trilhas de auditoria existentes estão no `CLAUDE.md`.

## Logging estruturado

- Logs estruturados com campos nomeados (message template ou chave/valor), nunca interpolando/concatenando valores na mensagem.
  - Bom: `log.info("Pedido {OrderId} enviado para {Provider}", orderId, provider)` / `logger.info("order sent", order_id=..., provider=...)`.
- Objetos complexos só quando pequenos e sem dados sensíveis.
- Logger identificado pelo módulo/classe que loga.

## Níveis

| Nível       | Quando                                                                       |
| ----------- | ---------------------------------------------------------------------------- |
| Debug       | Detalhe útil só em investigação local                                         |
| Info        | Marcos de negócio e de integração (pedido criado, arquivo importado, evento publicado) |
| Warning     | Situação anormal recuperável (retry, dado ignorado, config ausente com fallback) |
| Error       | Operação falhou e precisa de atenção; sempre anexar o erro/stack             |
| Critical    | Serviço não consegue operar                                                   |

- Não logar em Info dentro de loops de alto volume.
- Não logar o mesmo erro em várias camadas: quem trata, loga; quem relança, não.

## Contexto obrigatório

- Incluir identificadores de contexto: usuário/tenant quando aplicável e, em integrações, o identificador externo da operação.
- Preservar e propagar o correlation id/trace id em chamadas HTTP e mensagens entre serviços.
- Ao publicar/consumir evento, logar tipo do evento e id da mensagem.

## O que nunca logar

- Senhas, tokens, API keys, secrets, connection strings, cookies, headers `Authorization`/`X-Api-Key`.
- Dados pessoais (documentos, telefones, e-mails, conteúdo de mensagens) acima de Debug, salvo necessidade explícita.
- Payloads completos de request/response — se houver auditoria dedicada, não duplicar.

## Auditoria

- Mecanismos de auditoria existentes não são desativados, reduzidos nem reordenados sem pedido explícito.
- Novas entidades auditáveis usam o mecanismo existente em vez de criar outro.
