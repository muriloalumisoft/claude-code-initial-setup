# Tratamento de erros

O mecanismo de erro do projeto (tipo de resultado, classes de erro de domínio, handler global, formato de erro da API) está no `CLAUDE.md`. As regras abaixo valem para qualquer implementação.

## Três tipos de falha

| Tipo                                    | Mecanismo                                                     |
| --------------------------------------- | ------------------------------------------------------------- |
| Entrada inválida (formato, obrigatório) | Validação declarativa na borda → erro de validação (400/422)  |
| Falha de negócio esperada               | Retorno explícito (tipo de resultado, erro tipado)            |
| Falha inesperada / infraestrutura       | Exceção/erro propagado até o handler global                   |

- Não usar exceção para controle de fluxo esperado (não encontrado, duplicidade previsível, permissão) quando o projeto tem mecanismo de resultado.
- Erro novo de negócio tem código estável (ex.: `order.already_approved`) e mensagem para o usuário final, no catálogo/local de erros do projeto.
- Se o domínio lança erro ao violar invariante, garantir que ele é convertido em resposta adequada — não pode virar 500.

## Handler global

- Um único ponto transforma erro não tratado em resposta (HTTP, código de saída, nack); não duplicar `try/catch` genérico em cada endpoint.
- O correlation id é propagado/gerado ali; manter ao criar novos middlewares/interceptors.

## Captura de erros

- Capturar só erros específicos que você sabe tratar (timeout, conflito de concorrência, erro tipado de cliente externo).
- Nunca capturar genericamente e silenciar. Se capturar para continuar (item de lote, consumidor de fila), logar com contexto e registrar a falha.
- Ao relançar, preservar o erro original (stack/causa).
- Cancelamento iniciado pelo cliente/requisição não é erro: deixar propagar e não logar como Error.

## Integrações e mensageria

- Falha de cliente externo vira erro tipado com status/código do parceiro, sem expor payload sensível na mensagem.
- Consumidores de fila são idempotentes e decidem explicitamente entre ack, retry e dead-letter; erro de deserialização/validação não entra em loop de retry.
- Erros retornados a integrações seguem o contrato documentado — não inventar formato.

## Frontend

- Erros de requisição tratados na camada de dados ou na tela, exibindo a mensagem do corpo de erro da API quando houver; fallback genérico amigável.
- Tipar o erro; sem `any`.
- Renovação de sessão/401 tratada de forma centralizada no cliente HTTP; não reimplementar por tela.
- Não engolir erro com `catch` vazio; se ignorar intencionalmente, deixar claro no código por quê.
