# Arquitetura

A arquitetura real do projeto (camadas, módulos, pastas, padrões adotados) está na seção "Arquitetura" do `CLAUDE.md` e vence esta rule. Em caso de dúvida, seguir o padrão já usado no módulo vizinho. As regras abaixo são o default para qualquer stack.

## Dependências

- Regra de negócio (domínio) não depende de infraestrutura: banco, framework web, HTTP, filas, SDKs de nuvem.
- Dependências apontam para dentro: interface/entrega → aplicação/casos de uso → domínio. Infraestrutura implementa contratos definidos pelas camadas internas.
- A camada de entrada (controllers, handlers, CLI, consumers) só traduz entrada/saída e delega; não contém regra de negócio.
- A montagem das dependências (DI, wiring, factories) fica num ponto de composição explícito, não espalhada.

## Onde cada coisa fica

- Siga a estrutura de pastas existente. Ao criar algo novo, coloque junto dos seus semelhantes (mesmo módulo/feature/camada).
- Não crie uma estrutura paralela (nova pasta `utils2`, `helpers` duplicado, outra convenção de nomes) para algo que já tem lugar.

## Fluxo de um caso de uso

1. A entrada valida o formato e chama o caso de uso.
2. O caso de uso carrega o que precisa (filtrando por dono/tenant quando aplicável), aplica a regra de negócio (de preferência no próprio modelo de domínio) e persiste.
3. Falha esperada é devolvida de forma explícita (tipo de resultado, erro tipado) — ver `error-handling.md`.
4. A entrada traduz o resultado na resposta (status HTTP, código de saída, ack da mensagem).

## Abstrações

- Não introduzir frameworks, bibliotecas de padrão (mediators, mappers automáticos, repositórios genéricos) ou novas camadas que o projeto ainda não usa sem combinar com o usuário.
- Criar interface/abstração só quando houver mais de uma implementação, necessidade de dublê em teste ou fronteira de camada.

## Dependências externas (pacotes)

- Antes de adicionar pacote, verificar se o projeto ou a biblioteca padrão já resolvem. Pacote novo é decisão a combinar com o usuário.
- Preferir pacotes mantidos, com licença compatível; nunca adicionar pacote só por uma função trivial.

## Serviços distribuídos

- Serviços se comunicam só por contratos explícitos (HTTP, mensageria, gRPC); nunca acessar o banco de outro serviço.
- Mudança em contrato de evento/mensagem atualiza publicador e consumidor juntos e mantém compatibilidade com mensagens já em trânsito.

## Frontend

- Separar renderização, acesso a dados (cliente da API + cache/estado de servidor) e regra/formatação (funções puras testáveis).
- Componentes e telas não chamam o cliente HTTP diretamente; usam a camada de dados do projeto.
- Permissões e somente leitura vêm da API; o frontend só reflete.
