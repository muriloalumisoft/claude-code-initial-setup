# Design de API

Vale para APIs HTTP/REST expostas pelo projeto. Convenções específicas (prefixos de rota, áreas, rotas legadas, formato de erro, tipo paginado) ficam no `CLAUDE.md` e vencem em caso de conflito. Na falta delas, seguir o que está abaixo e o padrão do endpoint vizinho.

## Rotas

- Recurso no plural, em inglês e kebab-case, sob um prefixo comum (ex.: `/api/products`, `/api/order-items`).
- Recurso filho aninhado só quando não existe fora do pai: `/api/products/{productId}/images`.
- Validar/restringir o tipo dos parâmetros de rota (id numérico, UUID).
- Rotas legadas fora do padrão não são renomeadas sem pedido explícito — quebra consumidores; rotas novas seguem o padrão.

## Endpoints

- Autorização declarada explicitamente em cada endpoint ou grupo (ver `security.md`).
- Propagar cancelamento/timeout da requisição para as camadas inferiores quando a stack suportar.
- Documentar os status e contratos possíveis (OpenAPI ou equivalente); a documentação é o contrato dos consumidores.
- Retornar DTOs/representações próprias da API, nunca entidades de domínio ou modelos de banco.

## Status HTTP

| Situação                                        | Status |
| ----------------------------------------------- | ------ |
| Leitura ok / atualização ok com corpo           | 200    |
| Criação                                         | 201 + `Location` |
| Ação sem corpo de retorno                       | 204    |
| Entrada inválida / regra de negócio violada     | 400 (ou 422, se o projeto adotar) |
| Sem autenticação                                | 401    |
| Autenticado sem permissão                       | 403 (ou 404 para não revelar existência) |
| Não encontrado                                  | 404    |
| Duplicidade / conflito de concorrência          | 409    |
| Limite de requisições                           | 429    |

## Corpo de erro

- Toda resposta de erro segue um único formato no projeto (o definido no `CLAUDE.md`; na falta, Problem Details / RFC 9457).
- Erro carrega um código estável, legível por máquina (ex.: `order.already_approved`), e uma mensagem pronta para exibir ao usuário.
- Nunca incluir stack trace, SQL ou detalhes internos fora do ambiente de desenvolvimento.
- Endpoints antigos com formato diferente não são refatorados fora do escopo; código novo usa o formato padrão.

## Representações e serialização

- Convenção de nomes do JSON (camelCase, snake_case) e de enums definida globalmente — não sobrescrever por endpoint.
- Request e response são tipos separados; nunca reaproveitar o modelo de entrada como saída.
- Listagens paginadas retornam o tipo paginado padrão do projeto, com tamanho de página limitado no backend e ordenação determinística.
- Nunca aceitar identificadores de acesso (usuário, tenant, perfil) no corpo para decidir acesso — vêm da identidade autenticada.
- Datas em ISO 8601 com fuso (UTC).

## Compatibilidade

- Remover/renomear campo, mudar tipo, semântica ou status é breaking change. Verificar todos os consumidores listados no `CLAUDE.md` antes de mudar contrato.
- Campos novos em response são aditivos; campos novos em request são opcionais ou têm default quando há consumidores externos.
- Breaking change inevitável vai em nova versão do endpoint/API, combinada com o usuário.

## Cliente (frontend/apps)

- Acesso à API centralizado em uma camada de cliente/serviço por recurso, com tipos de request/response explícitos.
- Mensagem de erro lida do corpo padrão da API; não reconstruir mensagens no cliente.
