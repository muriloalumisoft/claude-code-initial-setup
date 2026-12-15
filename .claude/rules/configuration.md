# Configuração

Ambientes, onde ficam as configurações de cada um (variáveis de ambiente, cofre de secrets, secrets do CI) e o arquivo de dev (`.env.example`, `docker-compose.yml`, arquivo de settings local) estão descritos no `CLAUDE.md`.

## Leitura de configuração

- Configuração é lida num ponto central e exposta como objeto tipado/estruturado por área (ex.: `PaymentsSettings`), não lida de variáveis de ambiente espalhadas pelo código.
- Defaults seguros para desenvolvimento quando fizer sentido; nunca default para secret.
- Configuração obrigatória é validada no startup — falhar cedo, com mensagem clara, não na primeira requisição.

## Ambientes

- Ao adicionar configuração nova: default em código (se seguro), valor de exemplo no arquivo de dev do projeto (`.env.example` ou equivalente) e aviso no PR sobre quais ambientes precisam do valor.
- Comportamento por ambiente via configuração/feature flag, não via `if (ambiente == "produção")` espalhado.

## Secrets

- Nunca versionar secrets — vale também para testes, exemplos, comentários, fixtures e defaults.
- Arquivos com secrets locais (`.env`, `*.local.*`) ficam no `.gitignore`; versionar só o exemplo sem valores reais.
- Ao logar configuração, mascarar valores sensíveis.
- Valores de dev são exclusivamente de dev; nunca reaproveitar em outros ambientes.

## Frontend

- Toda variável injetada no bundle do frontend é pública — nunca colocar segredo nela.
- Proxies e certificados de desenvolvimento são só para desenvolvimento.

## Resiliência de integrações

- Timeout, retry (com backoff e só para operações idempotentes) e circuit breaker de integrações externas são configuráveis e aplicados de forma centralizada no cliente, seguindo o padrão já existente no projeto.
- Nunca chamada externa sem timeout.
