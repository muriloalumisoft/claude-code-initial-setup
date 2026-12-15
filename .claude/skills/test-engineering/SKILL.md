---
name: test-engineering
description: Orienta o trabalho de testes no EGShop. Cobre estratégia, cobertura existente, testes unitários, de integração e e2e, xUnit, mocks, fixtures, builders, regressão, execução seletiva ou completa e diagnóstico de testes flaky.
argument-hint: "[objetivo, ex.: cobrir OrderService | investigar teste flaky X | regressao do bug Y]"
disable-model-invocation: true
---

# Test engineering — EGShop

Objetivo informado: **$ARGUMENTS**

Siga as etapas na ordem e pule as que não se aplicam ao objetivo. As regras de `.claude/rules/` continuam valendo, principalmente `coding-standards.md` (nomes e local dos testes) e `design-principles.md` (refatoração sem mudar comportamento).

## 1. Entender o alvo e escolher a estratégia

1. Leia o código alvo e a spec da funcionalidade (`specs/`, `kitty-specs/`, `Docs/produto/`). O teste verifica a regra documentada, não o que o código faz hoje. Se os dois divergirem, avise antes de seguir.
2. Escolha a camada mais barata que ainda prova o comportamento:

| Camada | Quando usar | Onde fica |
| --- | --- | --- |
| Unitário de domínio | Invariantes, transições e cálculos de entidade | `backend/tests/Egshop.Domain.Tests` |
| Unitário/serviço | Caso de uso, orquestração, `Result`/`Error`, filtro de tenant | `backend/tests/Egshop.Application.Tests` |
| Integração HTTP | Rota, status, corpo, autorização, policies, middleware, API key | `backend/tests/Egshop.Api.Tests` (`SuperAdminTestHost`, `WebApplicationFactory`) |
| Integração SQL Server | Tradução de LINQ para SQL, migrations, concorrência, índices únicos, transações | `backend/tests/Egshop.Api.Tests/Integration/*SqlServer*` (LocalDB) |
| Integração Cosmos | Persistência do whatsapp | `whatsapp/tests/Egshop.WhatsApp.Infrastructure.Tests` (`CosmosEmulatorFixture`) |
| Gateway/WhatsApp | Envelopes, webhooks e consumidores | `gateway/tests/*`, `whatsapp/tests/*` |
| Frontend unitário/componente | Hooks, utils, componentes, páginas | `*.test.ts(x)` ao lado do arquivo (Vitest + Testing Library) |
| E2E | Fluxo crítico de ponta a ponta no navegador | `frontend/e2e/*.spec.ts` (Playwright) |

3. **Limite do EF Core InMemory**, usado na maioria dos testes de serviço: ele não traduz LINQ para SQL, não aplica constraints, índices únicos, transações nem tokens de concorrência como o SQL Server. Para esses comportamentos, use o padrão LocalDB de `TenantApiKeySqlServerFixture` ou `ErpWebhookConcurrencySqlServerTests`.
4. Recurso tenant-scoped sempre ganha um caso provando que **outro tenant não acessa** (lê, altera ou lista).
5. Para cada cenário, cubra o caminho feliz, o caminho negativo (entrada inválida, não encontrado, sem permissão), os limites e, quando houver, idempotência e concorrência.

## 2. Mapear a cobertura existente

- Procure testes que já citam o alvo: `Grep` pelo nome da classe ou do método em `backend/tests`, `gateway/tests`, `whatsapp/tests` e `frontend/src/**/*.test.*`.
- Cobertura medida no .NET (todos os projetos já têm `coverlet.collector`):

```powershell
dotnet test .\backend\Egshop.sln --collect:"XPlat Code Coverage" --results-directory .\TestResults
```

  O relatório Cobertura sai em `TestResults/**/coverage.cobertura.xml`. Leia as linhas e branches da classe alvo, não só o percentual global.
- No frontend não há provider de coverage instalado. Não adicione dependência sem pedir; mapeie a cobertura pelos testes existentes.
- `Docs/engenharia/testing-plan.md` está desatualizado: ainda diz que o frontend não tem testes, mas hoje há Vitest e Playwright. Use-o só como referência de cenários.
- Entregue a lacuna como lista objetiva: cenário, camada sugerida e prioridade, com o risco de negócio na frente.

## 3. Escrever os testes

### xUnit (.NET)

- Nome `Metodo_Cenario_ResultadoEsperado`, com Arrange/Act/Assert separados por uma linha em branco e um comportamento por teste.
- `[Theory]` com `[InlineData]`/`[MemberData]` para variações da mesma regra (status, perfis, limites).
- Assertions nativas do xUnit (`Assert.Equal`, `Assert.Single`, `Assert.Collection`). FluentAssertions não está no projeto; não adicione.
- `async Task` em teste assíncrono, nunca `async void` nem `.Result`; passe `CancellationToken` quando a API pedir.
- Testes que dependem de infraestrutura externa usam `[SkippableFact]` com `Skip.If(fixture.SkipReason is not null, ...)`, como os de Cosmos e SQL Server. Nunca deixe o teste falhar só porque a infraestrutura não está disponível.

### Mocks e dublês

- Moq é o padrão: `new Mock<T>()` quando você precisa configurar ou verificar chamadas, e `Mock.Of<T>()` para dependências irrelevantes ao cenário.
- Faça mock só de fronteiras: clientes HTTP externos, mensageria, storage, `ITenantContext`/`ICurrentUserProvider`, relógio. Não faça mock de entidade, DTO, mapper nem do próprio `DbContext`; use InMemory ou SQL Server.
- Logger: `NullLogger<T>.Instance`. Relógio: `FakeTimeProvider` (`Microsoft.Extensions.TimeProvider.Testing`) quando o código recebe `TimeProvider`.
- Use `Verify` só quando a chamada é o próprio comportamento esperado (publicou o evento, enviou ao ERP). Não verifique detalhe de implementação.

### Fixtures e builders

- Banco InMemory isolado por teste: `UseInMemoryDatabase(Guid.NewGuid().ToString())`. Nunca compartilhe o nome do banco entre testes.
- Fixtures caras (LocalDB, Cosmos) ficam em `IClassFixture<T>` ou `[Collection]` e implementam `IAsyncLifetime`/`IAsyncDisposable`. Cada teste cria os dados de que precisa.
- Antes de criar um builder, procure os existentes (`MobiQuoteFixture`, `ErpWebhookServiceFactory`, `SuperAdminTestHost`, `frontend/src/test/helpers.tsx` com `buildQuoteListDto`, `buildQuoteDetailDto` e `renderWithProviders`).
- Um builder novo tem defaults válidos e métodos `With...` só para o que os cenários variam (YAGNI). Ele constrói a entidade pelos construtores ou factories do domínio, sem setar campos privados.
- Arquivos de exemplo (JSON e XML de integração) ficam em `Fixtures/`, versionados e copiados para a saída do projeto de teste.

### Frontend

- Vitest + Testing Library: renderize com `renderWithProviders`/`createTestQueryClient` e interaja com `userEvent`. Busque elementos por papel e nome acessível (`getByRole`), não por classe CSS.
- Faça mock dos `services/*.service.ts` com `vi.mock`, não do axios.
- E2E com Playwright só para fluxos críticos. Exige frontend e backend no ar (`webServer`/`baseURL` em `playwright.config.ts`). Rode só quando necessário, como o CLAUDE.md pede.

## 4. Testes de regressão

1. Para todo bug, primeiro escreva o teste que reproduz o defeito e **confirme que ele falha** no código atual.
2. Corrija e confirme que o teste passa sem alterar a assertion.
3. Nomeie pelo comportamento (`Aprovar_ComVersaoExpirada_RetornaErro`), não pelo número do ticket.
4. Antes de refatorar código sem testes, escreva testes de caracterização que fixem o comportamento atual (o catálogo em `Docs/planos/2026-12-15-boas-praticas-refatoracao.md` indica quais áreas não têm testes).

## 5. Execução seletiva e completa

Durante o desenvolvimento, rode o menor conjunto que prova a mudança:

```powershell
dotnet test .\backend\tests\Egshop.Application.Tests\ --filter "FullyQualifiedName~OrderServiceTests"
dotnet test .\backend\tests\Egshop.Api.Tests\ --filter "FullyQualifiedName~Quotes&FullyQualifiedName!~SqlServer"
dotnet test .\backend\tests\Egshop.Domain.Tests\ --filter "DisplayName~Aprovar"
```

```powershell
npx vitest run src/utils/formatters.test.ts
npx vitest run -t "nome do teste"
npx playwright test e2e/customer-contacts.spec.ts
```

Antes de finalizar, rode a suíte completa do que foi tocado:

```powershell
dotnet test .\backend\Egshop.sln
dotnet test .\gateway\Egshop.Gateway.sln
dotnet test .\whatsapp\Egshop.WhatsApp.sln
```

Em `frontend/`: `npm test` e `npm run build` (o build é a checagem de tipos real).

- Para gateway e whatsapp, rode as suítes só se o código deles ou um contrato de evento compartilhado mudou.
- Relate os números (aprovados, falhos, ignorados) e o motivo dos ignorados (LocalDB ou emulador do Cosmos ausentes).

## 6. Diagnóstico de testes flaky

1. **Reproduza:** rode o teste isolado várias vezes e depois junto com a classe ou o projeto inteiro. Se falhar só em conjunto, o problema é estado compartilhado ou ordem de execução.

```powershell
1..20 | ForEach-Object { dotnet test .\backend\tests\Egshop.Application.Tests\ --filter "FullyQualifiedName~NomeDoTeste" --no-build -v q }
```

2. **Causas comuns no EGShop:**
   - `DateTime.UtcNow`/`DateTime.Now` no teste ou no código, com expiração, validade ou datas perto da meia-noite e do fuso. Solução: `FakeTimeProvider` ou datas fixas.
   - Banco InMemory com nome fixo compartilhado entre testes, ou dados de seed alterados por outro teste.
   - Estado estático (caches, singletons, `static` mutável) e paralelismo do xUnit entre classes. Isole o estado; use `[Collection]` sem paralelismo só como último recurso, e justifique.
   - Ordem não determinística: `ToList()` sem `OrderBy` comparado com uma lista esperada, ou `Dictionary`/`HashSet` iterados.
   - `Task.Delay`/`Thread.Sleep` para esperar trabalho em segundo plano. Prefira aguardar a condição ou o evento, ou injetar o agendador.
   - Cultura: formatação de número e data dependente de `CultureInfo.CurrentCulture`. Fixe a cultura no código ou no teste.
   - Frontend: falta de `await findBy...`/`waitFor`, timers falsos (`vi.useFakeTimers`) não restaurados, mocks não resetados entre testes.
   - E2E: dados compartilhados entre specs e `workers` em paralelo; seletores frágeis. Use `getByRole` e esperas automáticas do Playwright, nunca `waitForTimeout`.
3. **Corrija a causa raiz.** Não use retry, `Skip` nem aumente timeout para esconder o problema. Se precisar desativar o teste temporariamente, avise o usuário e registre o motivo.
4. Depois da correção, repita o loop de execuções para confirmar a estabilidade.

## 7. Entrega

Resuma para o usuário:
- o que foi testado e em qual camada;
- as lacunas que ficaram, com prioridade;
- os comandos executados e os números de cada suíte;
- qualquer divergência entre spec e código.
