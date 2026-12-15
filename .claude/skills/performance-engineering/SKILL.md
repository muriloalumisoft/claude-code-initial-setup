---
name: performance-engineering
description: Investiga e otimiza a performance do EGShop. Cobre EF Core e SQL, N+1 queries, alocação de memória, caching, async e concorrência, profiling, benchmarking e análise de gargalos.
argument-hint: "[sintoma ou alvo, ex.: GET /api/quotes lento | importacao XLS consome muita memoria]"
disable-model-invocation: true
---

# Performance engineering — EGShop

Sintoma ou alvo informado: **$ARGUMENTS**

Regra de ouro: **medir antes, otimizar depois e medir de novo**. Toda otimização precisa de um número de antes e de depois, obtido no mesmo cenário. Não otimize por intuição nem mude comportamento (resultado, ordenação, filtro de tenant, payload) para ganhar velocidade. As regras de `.claude/rules/` continuam valendo.

## 1. Definir o problema

1. Transforme o sintoma em algo mensurável: qual endpoint, job ou tela, com qual volume (tenant grande, quantidade de itens no orçamento, tamanho do arquivo) e qual métrica (latência p50/p95, número de queries, memória, CPU, tempo total).
2. Defina a meta antes de mexer (ex.: "listar orçamentos < 500 ms p95 com 5 mil orçamentos").
3. Localize o caminho do código: controller → service → queries. Os pontos quentes conhecidos são `OrcamentoService` (listagem e detalhe), `OrcamentoItemService`, `ErpWebhookService`/`ErpIntegrationService` (lotes), importações `XlsImportService`/`MofImportService`/`MobiQuoteImportService`, `ConversationOrchestrator` e os interceptors `QuoteHistoryInterceptor`/`CustomerQuoteCopyInterceptor`, que rodam a cada `SaveChanges`.

## 2. Medir e achar o gargalo

### Onde olhar primeiro

- **Logs Serilog**, enviados ao Application Insights pelo sink `Serilog.Sinks.ApplicationInsights`: tempo das requisições e das integrações em produção e HML. O SDK do Application Insights não está instalado, então não há rastreamento automático de dependências SQL/HTTP; adicioná-lo é decisão a combinar com o usuário.
- **SQL gerado pelo EF Core em dev:** ative temporariamente, só em ambiente local, o nível `Microsoft.EntityFrameworkCore.Database.Command` = `Information` no `appsettings.Development.json` (não versionado) ou via variável de ambiente no `docker-compose`. Conte as queries por requisição e copie o SQL lento. Nunca versione essa mudança nem habilite `EnableSensitiveDataLogging` fora da máquina local.
- **SQL Server:** rode a query capturada com `SET STATISTICS IO, TIME ON` e o plano de execução real. Procure scans em tabelas grandes, key lookups, estimativas muito erradas e conversões implícitas. Em Azure SQL, use o Query Store para regressões de plano.

### Profiling (.NET)

- `dotnet-counters monitor -p <pid> --counters System.Runtime,Microsoft.AspNetCore.Hosting,Microsoft.EntityFrameworkCore` para CPU, GC, alocação, thread pool e queries por segundo.
- `dotnet-trace collect -p <pid>` para CPU e caminho quente (abra no PerfView ou no Visual Studio).
- `dotnet-gcdump collect -p <pid>` para alocação e retenção de memória.
- Ferramentas de diagnóstico do Visual Studio (CPU Usage, .NET Object Allocation) quando o backend roda pelo VS em debug.
- Essas ferramentas são globais do `dotnet tool`. Se não estiverem instaladas, peça antes de instalar.

### Frontend

- Aba Network (waterfall, requisições duplicadas, payloads grandes) e React DevTools Profiler (re-renders).
- `npm run build` informa chunks acima de 500 kB; hoje não há `React.lazy` nas rotas do `App.tsx`.
- Revise `staleTime` e `queryKey` do TanStack Query quando houver refetch excessivo.

## 3. EF Core e SQL

O projeto usa EF Core 9 com SQL Server. Não há split query, compiled queries, `ExecuteUpdate`/`ExecuteDelete` nem `EnableRetryOnFailure` configurados, e todo filtro de tenant é explícito (`ForTenant()` ou `TenantId ==`).

- **N+1:** acesso a navegação ou consulta dentro de `foreach`/`Select` em memória, ou uma chamada a repositório por item. Corrija com uma única query: projeção `Select` para DTO, `Include` do necessário ou um carregamento em lote (`Where(x => ids.Contains(x.Id))` e depois um dicionário em memória).
- **Leitura:** use `AsNoTracking()` quando nada será alterado e projete só as colunas usadas em vez de carregar a entidade inteira com vários `Include`.
- **Explosão cartesiana:** vários `Include` de coleções no mesmo nível (ex.: versão → perfis + componentes) multiplicam linhas. Avalie projeção ou `AsSplitQuery()` medindo os dois. Split query perde a consistência de snapshot entre as queries.
- **Avaliação no cliente:** `ToList()`/`AsEnumerable()` antes de `Where`, `OrderBy`, `Skip/Take` ou `Count` traz a tabela inteira. Filtre, ordene e pagine no SQL. Use `AnyAsync` em vez de `CountAsync() > 0`.
- **Paginação:** use `PagedResult<T>`/`CursorPagedResult<T>` com `pageSize` limitado no backend e `OrderBy` determinístico. Para listas grandes e profundas, prefira cursor a `Skip` alto.
- **Escrita em lote:** acumule e chame `SaveChangesAsync` uma vez por lote, não por item. `ExecuteUpdateAsync`/`ExecuteDeleteAsync` ignoram interceptors, eventos de domínio, histórico de orçamento e o change tracker: só use quando nada disso se aplica e confirme com o usuário.
- **Índices:** as configurações ficam em `Infrastructure/Data/Configurations` (`HasIndex`). Índice novo deve cobrir os filtros reais, quase sempre começando por `TenantId` e seguido pelas colunas de filtro e ordenação, e entra via migration (`dotnet ef migrations add`). Avalie o custo nas escritas e o tamanho da tabela em produção.
- **Parâmetros:** evite construir SQL com strings. `Contains` com listas muito grandes gera muitos parâmetros; divida em lotes.
- **Concorrência:** não troque a estratégia de concorrência otimista nem a de retry (`DbUpdateConcurrencyException` no `ErpWebhookService`) por desempenho sem um teste que prove o mesmo resultado.

## 4. Memória e alocação

- Arquivos e importações grandes (XLS, MOF, XML do CEM, anexos do chat): processe em streaming (`Stream`, leitura por linha) em vez de carregar tudo em `byte[]`/`string`. Descarte `Stream`, `HttpResponseMessage` e `JsonDocument` com `using`.
- Evite materializar listas intermediárias em cadeias LINQ grandes. Pré-dimensione `List<T>`/`Dictionary` quando o tamanho for conhecido. Use `StringBuilder` em concatenação dentro de loop.
- `JsonSerializerOptions` e `HttpClient` são reutilizáveis: crie uma vez (estático ou DI), não a cada requisição.
- Use `ArrayPool`, `Span<T>` e `stackalloc` só em caminho quente comprovado pelo profiler (KISS).
- Para vazamentos, compare dois `gcdump` ao longo do tempo e procure retenção por singletons, caches sem limite e eventos não desinscritos.

## 5. Caching

Hoje só existe `IMemoryCache` no rate limit de login (`MemoryRateLimitService`). Cache é decisão de arquitetura: proponha ao usuário antes de implementar.

- Candidatos: dados de referência raramente alterados e muito lidos (unidades, cores, linhas, grupos, configurações do tenant, catálogo de formas de pagamento).
- A chave **sempre inclui o `TenantId`** (e o perfil, se a resposta variar). Vazar cache entre tenants é falha de segurança.
- Defina expiração e invalidação explícita nas escritas. Com mais de uma instância no Azure App Service, `IMemoryCache` fica inconsistente entre instâncias: avalie `HybridCache` ou um cache distribuído, e só aceite memória local quando dado desatualizado por alguns minutos for tolerável.
- Não faça cache de dados com regra de negócio sensível a tempo real (preço, status do pedido ou do orçamento, estoque) sem validar com o usuário.
- No frontend, o cache é o TanStack Query: ajuste `staleTime` por tipo de dado e invalide as `queryKey` afetadas nas mutações.

## 6. Async e concorrência

- `async` de ponta a ponta com `CancellationToken` repassado ao EF Core e ao HTTP. Nunca use `.Result`, `.Wait()` ou `GetAwaiter().GetResult()`, que bloqueiam threads e esgotam o thread pool.
- **`DbContext` não é thread-safe:** nunca rode duas queries ao mesmo tempo no mesmo contexto (`Task.WhenAll` sobre o mesmo `DbContext` lança exceção). Para paralelizar leituras independentes, crie um escopo ou contexto por tarefa (`IServiceScopeFactory`/`IDbContextFactory`) e meça se compensa.
- Chamadas HTTP externas independentes podem rodar em paralelo com `Task.WhenAll`, limitadas por `SemaphoreSlim`/`Parallel.ForEachAsync` com `MaxDegreeOfParallelism` para não sobrecarregar ERP, CEM ou Meta.
- Trabalho longo fora da requisição (lotes de integração, notificações) vai para mensageria ou background service, nunca `Task.Run` sem aguardar dentro do controller.
- Use `lock` só para estado em memória curto. Em código async use `SemaphoreSlim`; para consistência entre instâncias, use o banco (concorrência otimista, constraint única), não lock em memória.
- Sinais de thread pool starvation no `dotnet-counters`: fila crescente com CPU baixa. Procure chamadas síncronas bloqueantes.

## 7. Benchmarking

- **Micro-benchmark** (função pura, serialização, parsing, cálculo de preço): BenchmarkDotNet num projeto de console separado e temporário, em Release, com `[MemoryDiagnoser]`. O pacote não está no repositório: peça antes de adicioná-lo e não versione o projeto sem combinar.
- **Endpoint:** meça com o backend em Release, dados de volume realista e aquecimento, repetindo N requisições (k6, `bombardier` ou script PowerShell com `Measure-Command`). Compare p50 e p95, não uma execução isolada.
- **Query:** compare `STATISTICS IO/TIME` e a contagem de queries antes e depois no mesmo banco e com os mesmos dados.
- Registre o ambiente (máquina, Docker ou VS, banco local ou HML) junto com os números.

## 8. Implementar e validar

1. Mude uma coisa por vez e meça depois de cada mudança.
2. Garanta que o comportamento não mudou: rode os testes da área (veja a skill `test-engineering`). Mudança de query que altera filtro, ordenação ou tenant precisa de teste, de preferência no SQL Server (LocalDB), porque o InMemory não reproduz tradução de LINQ nem planos de execução.
3. Prefira a otimização mais simples que atinge a meta (KISS). Cache, paralelismo e SQL manual vêm depois de query correta, índice e projeção.
4. Mudanças em banco (índice, coluna) exigem migration e avaliação de impacto nos consumidores (ERP, CEM, gateway/whatsapp), como o CLAUDE.md pede.

## 9. Entrega

Resuma para o usuário:
- o gargalo encontrado e a evidência (trace, SQL, contagem de queries, plano);
- as mudanças feitas;
- a tabela antes × depois com a métrica e o ambiente;
- os testes executados;
- os riscos e o que ficou como recomendação não implementada (ex.: cache distribuído, índice em tabela grande de produção).
