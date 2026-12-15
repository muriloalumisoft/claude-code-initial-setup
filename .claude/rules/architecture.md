---
paths:
  - "backend/**/*.cs"
  - "gateway/**/*.cs"
  - "whatsapp/**/*.cs"
  - "frontend/src/**/*.{ts,tsx}"
---

# Arquitetura

Complementa as seções "Arquitetura" e "Frontend" do `CLAUDE.md`. Em caso de dúvida, seguir o padrão já usado no módulo vizinho.

## Dependências entre camadas (.NET)

- `Domain` não referencia nenhum outro projeto nem pacotes de infraestrutura (EF Core, ASP.NET, HTTP, Azure).
- `Application` referencia só `Domain`. Nunca usar `EgshopDbContext`, `HttpContext` ou clientes HTTP concretos em `Application`.
- `Infrastructure` implementa as interfaces declaradas em `Domain/Interfaces` (repositórios, `IUnitOfWork`) e `Application/Interfaces` (serviços externos, contexto de tenant).
- `Api` só compõe: controllers, middlewares, filtros, autenticação e configuração do pipeline.

## Onde cada coisa fica

| O quê                                   | Onde                                                                  |
| --------------------------------------- | --------------------------------------------------------------------- |
| Entidade e invariantes                  | `Domain/Entities` (lança `DomainException` ao violar regra)           |
| Erros de domínio previsíveis            | `Domain/Errors/<Agregado>Errors.cs` (`Error(Code, Message)`)          |
| Interface de repositório                | `Domain/Interfaces/I<Agregado>Repository.cs`                          |
| Caso de uso                             | `Application/Services/<Domínio>/` + interface em `Application/Interfaces` |
| DTOs de request/response                | `Application/DTOs/<Domínio>/`                                         |
| Validação de entrada                    | `Application/Validators` (FluentValidation)                           |
| EF Core, repositórios, migrations       | `Infrastructure/Data`                                                 |
| Cliente HTTP externo (CEM, MOF, Meta…)  | `Infrastructure/ExternalServices` + settings em `Infrastructure/Configuration` |
| Mensageria RabbitMQ                     | `Infrastructure/Messaging`                                            |
| Registro de DI                          | `DependencyInjection.cs` da própria camada (`AddApplication`, `AddInfrastructure`) |

Não registrar serviços de Application/Infrastructure direto no `Program.cs`.

## Fluxo de um caso de uso

1. Controller recebe o DTO, passa `CancellationToken` e chama um service.
2. Service busca via repositório **filtrando `TenantId`**, chama métodos da entidade, persiste com `IUnitOfWork`.
3. Falha esperada retorna `Result`/`Result<T>` com um `Error` de `Domain/Errors`; `DomainException` lançada pela entidade é capturada no service e convertida em `Result.Failure`.
4. Controller traduz `Result` em status HTTP (ver `api-design.md`).

## Abstrações

- Não introduzir MediatR, repositório genérico, AutoMapper ou novos padrões de camada. Mapeamento manual em `Application/Mappers`.
- Criar interface só quando houver mais de uma implementação, necessidade de mock em teste ou fronteira de camada.

## Microsserviços

- Backend, gateway e whatsapp se comunicam só por RabbitMQ ou HTTP explícito já existente; nunca acessar o banco de outro serviço.
- Mudança em contrato de evento exige atualizar publicador e consumidor no mesmo PR e manter compatibilidade com mensagens já enfileiradas.

## Frontend

- Fluxo: `pages/` → hooks (`hooks/`, TanStack Query) → `services/*.service.ts`; componentes e páginas não chamam `axios` nem `api` diretamente.
- Query keys como constantes exportadas pelo hook; mutações invalidam as keys afetadas.
- Permissões e somente leitura vêm da API; o frontend só reflete.
