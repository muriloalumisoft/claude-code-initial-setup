---
name: performance-engineering
description: Investiga e otimiza performance em qualquer projeto. Cobre acesso a banco e consultas, N+1, memória e alocação, caching, assincronismo e concorrência, profiling, benchmarking, frontend e análise de gargalos.
argument-hint: "[sintoma ou alvo, ex.: GET /api/orders lento | importação de CSV consome muita memória]"
disable-model-invocation: true
---

# Performance engineering

Sintoma ou alvo informado: **$ARGUMENTS**

Regra de ouro: **medir antes, otimizar depois e medir de novo**. Toda otimização precisa de um número de antes e de depois, obtido no mesmo cenário. Não otimize por intuição nem mude comportamento (resultado, ordenação, filtros de acesso, payload) para ganhar velocidade. As regras de `.claude/rules/` continuam valendo.

## 0. Descobrir o contexto do projeto

Leia o `CLAUDE.md` (stack, banco, infraestrutura, pontos quentes conhecidos, ferramentas de observabilidade) e identifique:

- linguagem/runtime, framework, ORM/driver de banco e banco de dados;
- onde estão logs, métricas e traces (APM, OpenTelemetry, logs estruturados);
- quais ferramentas de profiling e benchmark já existem no projeto ou na máquina.

**Não instale ferramentas, pacotes de benchmark ou agentes de APM sem pedir ao usuário.**

## 1. Definir o problema

1. Transforme o sintoma em algo mensurável: qual endpoint, job ou tela, com qual volume de dados e qual métrica (latência p50/p95/p99, número de consultas, memória, CPU, throughput, tempo total).
2. Defina a meta antes de mexer (ex.: "listar pedidos < 500 ms p95 com 50 mil registros").
3. Localize o caminho do código: entrada → caso de uso → acesso a dados/integrações. Considere também código que roda implicitamente (hooks/interceptors/middlewares do ORM ou do framework).

## 2. Medir e achar o gargalo

### Onde olhar primeiro

- **Telemetria existente:** traces e métricas do APM/OpenTelemetry e logs com duração mostram onde o tempo vai em ambientes reais.
- **Consultas geradas:** ative temporariamente, só em ambiente local, o log de SQL/consultas do ORM ou driver. Conte as consultas por requisição e copie as lentas. Nunca versione essa mudança nem logue parâmetros sensíveis fora da máquina local.
- **Banco de dados:** rode a consulta capturada com o plano de execução real (`EXPLAIN ANALYZE` ou equivalente) e estatísticas de I/O. Procure scans em tabelas grandes, lookups excessivos, estimativas muito erradas e conversões implícitas de tipo. Use as ferramentas de histórico de consultas do banco para regressões de plano.

### Profiling

- Use o profiler de CPU e de memória da plataforma (amostragem de CPU, flame graphs, snapshots/dumps de heap, contadores de GC e de thread pool/event loop).
- Faça profiling num cenário reproduzível, com volume realista e build de produção/release.

### Frontend

- Aba Network (waterfall, requisições duplicadas, payloads grandes, cache HTTP) e Performance/Lighthouse (Core Web Vitals).
- Profiler do framework de UI para renders desnecessários.
- Análise do bundle: chunks grandes, dependências pesadas, ausência de code splitting/lazy loading.
- Revise a estratégia de cache de dados do cliente quando houver refetch excessivo.

## 3. Banco de dados e acesso a dados

- **N+1:** consulta dentro de loop ou carregamento preguiçoso disparado por item. Corrija com uma única consulta: projeção, join/carregamento antecipado do necessário ou carregamento em lote (`WHERE id IN (...)` e depois um mapa em memória).
- **Leitura:** selecione só as colunas usadas; desligue rastreamento de mudanças do ORM quando nada será alterado.
- **Explosão cartesiana:** vários joins de coleções no mesmo nível multiplicam linhas. Avalie projeção ou consultas separadas, medindo os dois.
- **Filtragem no cliente:** materializar a lista antes de filtrar, ordenar, paginar ou contar traz a tabela inteira. Filtre, ordene e pagine no banco. Use "existe" em vez de "contar > 0".
- **Paginação:** tamanho de página limitado no backend e ordenação determinística. Para listas grandes e profundas, prefira paginação por cursor/keyset a offset alto.
- **Escrita em lote:** agrupe e persista uma vez por lote, não por item. Operações em massa que ignoram hooks/eventos/auditoria do ORM só quando nada disso se aplica, e confirme com o usuário.
- **Índices:** índice novo cobre os filtros e a ordenação reais (em sistemas multi-tenant, quase sempre começando pelo tenant) e entra via migration. Avalie o custo nas escritas e o tamanho da tabela em produção.
- **Parâmetros:** nunca construir consulta concatenando strings. Listas `IN` muito grandes devem ser divididas em lotes.
- **Concorrência:** não troque a estratégia de concorrência/locking ou de retry por desempenho sem um teste que prove o mesmo resultado.

## 4. Memória e alocação

- Arquivos e importações grandes: processe em streaming (leitura incremental) em vez de carregar tudo em memória. Libere streams, respostas HTTP e handles.
- Evite materializar coleções intermediárias em cadeias grandes; pré-dimensione coleções quando o tamanho for conhecido; use builders de string em concatenação dentro de loop.
- Clientes HTTP, pools de conexão, serializadores configurados e regex compiladas são reutilizáveis: crie uma vez, não a cada requisição.
- Micro-otimizações de baixo nível só em caminho quente comprovado pelo profiler (KISS).
- Para vazamentos, compare snapshots de heap ao longo do tempo e procure retenção por singletons, caches sem limite e listeners não removidos.

## 5. Caching

Cache é decisão de arquitetura: proponha ao usuário antes de implementar.

- Candidatos: dados de referência raramente alterados e muito lidos, resultados caros e estáveis.
- A chave **inclui tudo que varia a resposta**: tenant, usuário/perfil, idioma, parâmetros. Vazar cache entre usuários ou tenants é falha de segurança.
- Defina expiração e invalidação explícita nas escritas. Com várias instâncias, cache em memória local fica inconsistente entre elas: avalie cache distribuído ou híbrido, e só aceite cache local quando dado desatualizado por alguns minutos for tolerável.
- Não faça cache de dados sensíveis a tempo real (preço, saldo, status, estoque) sem validar com o usuário.
- Considere cache HTTP (`Cache-Control`, `ETag`) e CDN para respostas e assets públicos.
- No frontend, ajuste o tempo de validade do cache de dados por tipo de dado e invalide o que as mutações afetam.

## 6. Assincronismo e concorrência

- Assíncrono de ponta a ponta onde a stack for assíncrona, com cancelamento/timeout propagado. Nunca bloqueie esperando operação assíncrona (esgota threads/event loop).
- Não compartilhe objetos não thread-safe (sessões/contextos de ORM, conexões) entre tarefas concorrentes; use uma instância por tarefa e meça se compensa.
- Chamadas externas independentes podem rodar em paralelo, com limite de concorrência para não sobrecarregar parceiros.
- Trabalho longo fora da requisição vai para fila ou worker em segundo plano, nunca disparado e esquecido dentro do handler.
- Locks em memória só para estado local curto; para consistência entre instâncias, use o banco (concorrência otimista, constraint única) ou lock distribuído.
- Sinais de saturação: fila de trabalho crescendo com CPU baixa indica bloqueio síncrono ou pool esgotado.

## 7. Benchmarking

- **Micro-benchmark** (função pura, serialização, parsing, cálculo): use a ferramenta de benchmark da linguagem, em build otimizado, com aquecimento e medição de alocação. Projeto/arquivo de benchmark novo não é versionado sem combinar.
- **Endpoint:** meça com a aplicação em modo produção, dados de volume realista e aquecimento, repetindo N requisições com uma ferramenta de carga (k6, wrk, autocannon, bombardier, hey, Locust…). Compare p50 e p95, não uma execução isolada.
- **Consulta:** compare plano e estatísticas de I/O/tempo e a contagem de consultas antes e depois, no mesmo banco e com os mesmos dados.
- Registre o ambiente (máquina, container, banco local ou remoto, versão) junto com os números.

## 8. Implementar e validar

1. Mude uma coisa por vez e meça depois de cada mudança.
2. Garanta que o comportamento não mudou: rode os testes da área (veja a skill `test-engineering`). Mudança de consulta que altera filtro, ordenação ou escopo de acesso precisa de teste, de preferência contra o banco real.
3. Prefira a otimização mais simples que atinge a meta (KISS). Cache, paralelismo e SQL manual vêm depois de consulta correta, índice e projeção.
4. Mudanças em banco (índice, coluna) exigem migration e avaliação de impacto nos consumidores, como o `CLAUDE.md` pede.

## 9. Entrega

Resuma para o usuário:
- o gargalo encontrado e a evidência (trace, profile, SQL, contagem de consultas, plano);
- as mudanças feitas;
- a tabela antes × depois com a métrica e o ambiente;
- os testes executados;
- os riscos e o que ficou como recomendação não implementada.
