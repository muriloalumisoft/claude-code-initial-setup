---
name: test-engineering
description: Orienta o trabalho de testes em qualquer projeto. Cobre estratégia, mapeamento de cobertura, testes unitários, de integração e e2e, dublês (mocks/stubs/fakes), fixtures, builders, regressão, execução seletiva ou completa e diagnóstico de testes flaky.
argument-hint: "[objetivo, ex.: cobrir OrderService | investigar teste flaky X | regressão do bug Y]"
disable-model-invocation: true
---

# Test engineering

Objetivo informado: **$ARGUMENTS**

Siga as etapas na ordem e pule as que não se aplicam ao objetivo. As regras de `.claude/rules/` continuam valendo, principalmente `coding-standards.md` e `design-principles.md` (refatoração sem mudar comportamento).

## 0. Descobrir o ferramental do projeto

Antes de escrever qualquer teste, descubra (no `CLAUDE.md`, e se não estiver lá, nos arquivos do projeto):

- Framework(s) de teste, biblioteca de asserção e de dublês já usados.
- Onde ficam os testes (pasta separada, ao lado do código) e a convenção de nomes de arquivos e de casos.
- Comandos para rodar tudo, um arquivo, um teste por nome e com cobertura (scripts do gerenciador de pacotes, `Makefile`, task runner, pipeline de CI).
- Fixtures, factories, builders e helpers de teste existentes.
- Dependências de infraestrutura (banco, containers, emuladores) e como os testes se comportam quando ela não está disponível.

Use o que existe. **Não adicione framework, biblioteca de asserção, de dublês ou de cobertura sem pedir ao usuário.**

## 1. Entender o alvo e escolher a estratégia

1. Leia o código alvo e a spec da funcionalidade, se houver. O teste verifica a regra documentada, não o que o código faz hoje. Se os dois divergirem, avise antes de seguir.
2. Escolha a camada mais barata que ainda prova o comportamento:

| Camada | Quando usar |
| --- | --- |
| Unitário de domínio | Invariantes, transições de estado, cálculos puros |
| Unitário de caso de uso | Orquestração, resultados/erros, filtro de dono/tenant, com dublês nas fronteiras |
| Integração com banco real | Tradução de consultas, constraints, índices únicos, transações, concorrência, migrations |
| Integração HTTP/API | Rota, status, corpo, autenticação, autorização, middlewares |
| Contrato | Formato de mensagens/eventos e APIs consumidas por terceiros |
| Componente/UI | Componentes, hooks/estado, utilitários de frontend |
| E2E | Fluxo crítico de ponta a ponta, poucos e estáveis |

3. **Bancos em memória/fakes** não reproduzem fielmente constraints, transações, concorrência nem a tradução de consultas do banco real. Para esses comportamentos use o banco real (container, instância local) seguindo o padrão do projeto.
4. Recurso com dono/tenant sempre ganha um caso provando que **outro dono/tenant não acessa** (lê, altera ou lista).
5. Para cada cenário, cubra o caminho feliz, o caminho negativo (entrada inválida, não encontrado, sem permissão), os limites e, quando houver, idempotência e concorrência.

## 2. Mapear a cobertura existente

- Procure testes que já citam o alvo (busca pelo nome da unidade/função nas pastas de teste).
- Se o projeto já tiver cobertura configurada, gere o relatório e leia linhas e branches da unidade alvo, não só o percentual global.
- Sem ferramenta de cobertura configurada, mapeie pelos testes existentes e não instale nada sem pedir.
- Entregue a lacuna como lista objetiva: cenário, camada sugerida e prioridade, com o risco de negócio na frente.

## 3. Escrever os testes

### Estrutura

- Um comportamento por teste, com Arrange/Act/Assert (Given/When/Then) visualmente separados.
- Nome descreve comportamento e resultado esperado, na convenção do projeto (ex.: `aprovar_com_versao_expirada_retorna_erro`).
- Testes parametrizados/tabelados para variações da mesma regra (status, perfis, limites).
- Teste assíncrono aguarda corretamente; nunca deixe promessa/tarefa solta.
- Testes que dependem de infraestrutura externa são marcados/pulados de forma explícita quando ela não está disponível, seguindo o padrão do projeto — nunca falham só por isso.

### Dublês

- Use dublês só nas fronteiras: clientes HTTP externos, mensageria, storage, e-mail, relógio, identidade do usuário atual, aleatoriedade.
- Não faça dublê de entidades, DTOs, funções puras nem do próprio acesso a dados quando um banco de teste é viável.
- Relógio e geradores de id/aleatoriedade injetados e controlados no teste.
- Verifique interações (foi chamado com X) só quando a chamada é o próprio comportamento esperado (publicou o evento, enviou o e-mail). Não verifique detalhe de implementação.

### Fixtures e builders

- Cada teste cria os dados de que precisa e é independente da ordem de execução.
- Estado isolado por teste (banco/esquema/transação por teste, ou limpeza garantida).
- Fixtures caras (containers, banco real) são compartilhadas por classe/arquivo/suíte com setup e teardown explícitos.
- Antes de criar um builder/factory, procure os existentes. Um builder novo tem defaults válidos e só permite variar o que os cenários variam (YAGNI), construindo objetos pelas vias públicas do domínio.
- Arquivos de exemplo (JSON, XML, CSV) ficam numa pasta de fixtures versionada.

### Frontend

- Teste pelo comportamento visível ao usuário: buscar elementos por papel e nome acessível, interagir como o usuário faria. Evite seletor por classe CSS ou estrutura interna.
- Faça dublê da camada de serviço/API do projeto (ou intercepte a rede), não da biblioteca HTTP.
- E2E só para fluxos críticos; rode quando necessário, já que exige a aplicação no ar.

## 4. Testes de regressão

1. Para todo bug, primeiro escreva o teste que reproduz o defeito e **confirme que ele falha** no código atual.
2. Corrija e confirme que o teste passa sem alterar a asserção.
3. Nomeie pelo comportamento, não pelo número do ticket.
4. Antes de refatorar código sem testes, escreva testes de caracterização que fixem o comportamento atual.

## 5. Execução seletiva e completa

- Durante o desenvolvimento, rode o menor conjunto que prova a mudança (um arquivo, um teste por nome/filtro).
- Antes de finalizar, rode a suíte completa dos projetos/pacotes tocados, e o build/typecheck quando a linguagem tiver.
- Rode suítes de outros serviços/pacotes só se o código deles ou um contrato compartilhado mudou.
- Relate os números (aprovados, falhos, ignorados) e o motivo dos ignorados (infraestrutura ausente, por exemplo).

## 6. Diagnóstico de testes flaky

1. **Reproduza:** rode o teste isolado várias vezes (loop no shell) e depois junto com o arquivo/suíte inteira. Se falhar só em conjunto, o problema é estado compartilhado ou ordem de execução.
2. **Causas comuns:**
   - Hora atual real no teste ou no código (expirações, datas perto da meia-noite, fuso). Solução: relógio injetado ou datas fixas.
   - Dados compartilhados entre testes (banco com nome fixo, seed alterado por outro teste).
   - Estado global/estático (caches, singletons) e paralelismo entre testes. Isole o estado; desligar paralelismo é último recurso, justificado.
   - Ordem não determinística: lista sem ordenação comparada com lista esperada, iteração de mapas/conjuntos.
   - `sleep` fixo para esperar trabalho em segundo plano. Prefira aguardar a condição/evento ou controlar o agendador.
   - Cultura/locale e fuso da máquina afetando formatação de números e datas.
   - Frontend: falta de espera por elementos assíncronos, timers falsos não restaurados, mocks não resetados.
   - E2E: dados compartilhados entre specs paralelas, seletores frágeis, esperas por tempo fixo.
3. **Corrija a causa raiz.** Não use retry automático, skip nem aumente timeout para esconder o problema. Se precisar desativar o teste temporariamente, avise o usuário e registre o motivo.
4. Depois da correção, repita o loop de execuções para confirmar a estabilidade.

## 7. Entrega

Resuma para o usuário:
- o que foi testado e em qual camada;
- as lacunas que ficaram, com prioridade;
- os comandos executados e os números de cada suíte;
- qualquer divergência entre spec e código.
