# Princípios de design

Clean Code, SOLID, YAGNI, KISS e design patterns aplicados **ao código que a tarefa toca**, sem refatorar o que não é da tarefa (regra da menor alteração do `CLAUDE.md`). Complementa `architecture.md`, `coding-standards.md` e `error-handling.md`, sem repeti-los. Classes/módulos que já são grandes demais, helpers existentes e backlog de refatoração (se houver) estão no `CLAUDE.md`.

## Refatoração

- Não muda comportamento: contratos, status, códigos e mensagens de erro ficam iguais.
- Testes existentes não são alterados para passar; antes de refatorar código sem testes, escrever teste de caracterização.
- Se as cópias a unificar divergirem, unificar só as idênticas e sinalizar a diferença em vez de escolher um comportamento.
- Refatoração vai em commit `refactor(...)` próprio, separado de `feat`/`fix`.

## SOLID

- **SRP:** uma unidade (classe, módulo, função) por responsabilidade. Não aumentar o que já é grande demais: código novo vai para uma unidade nova e coesa.
- **OCP:** `switch`/`if` que cresce a cada novo tipo, status ou canal vira Strategy, mapa/tabela ou polimorfismo.
- **LSP:** implementações de um contrato são intercambiáveis; não lançar "não suportado" para fugir do contrato.
- **ISP:** contrato pensado para quem o consome; preferir um contrato novo e menor a inchar um existente.
- **DIP:** depender de abstração na fronteira de camada e de serviços externos (critérios em `architecture.md`); não instanciar diretamente dependências com I/O dentro da regra de negócio.

## YAGNI, KISS e DRY

- Nada de abstração, parâmetro, configuração ou extensibilidade para um uso hipotético. Repetir três linhas simples é melhor que uma abstração prematura.
- Unificar duplicação que carrega regra de negócio (cálculo, transição de status, montagem de payload para integração); duplicação acidental e trivial pode ficar.
- Antes de criar um helper, procurar um existente (a lista dos principais está no `CLAUDE.md`; na dúvida, buscar no código).
- Não classificar erro nem decidir fluxo pelo texto de uma mensagem; usar código, tipo ou resultado tipado.

## Consultas e comandos (CQS)

- Operações de leitura (`get`, `list`, `find`, endpoints `GET`) não gravam nem disparam efeito colateral.
- Serviços orquestram (carregam, chamam operações do domínio, persistem); a regra de negócio fica no domínio.

## Design patterns

Usar só quando removem complexidade real; preferir os que já existem no repositório:

| Padrão          | Quando                                                                  |
| --------------- | ----------------------------------------------------------------------- |
| Strategy        | Variação por tipo, status ou canal                                      |
| Template Method | Fluxos com o mesmo esqueleto e passos que variam (webhooks, importações) |
| Factory/Builder | Objeto complexo montado da mesma forma em mais de um lugar              |
| Decorator       | Comportamento transversal sem poluir o serviço (auditoria, cache, retry) |
| State           | Máquina de estados com muitas transições                                |
| Adapter         | Isolar SDK/API externa atrás de um contrato do projeto                  |

## Frontend

- O componente cuida de renderizar; cálculo, formatação e regra ficam em funções/hooks/utilitários testáveis.
- Comparar status com predicados ou constantes, não com literais espalhados.
- Componente muito grande ou com muito estado local é sinal para extrair subcomponente ou hook.
- Telas parecidas compartilham lógica e componentes em vez de copiar a página.
