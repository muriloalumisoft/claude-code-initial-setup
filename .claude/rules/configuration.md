---
paths:
  - "**/Program.cs"
  - "**/DependencyInjection.cs"
  - "**/Configuration/**/*.cs"
  - "**/appsettings*.json"
  - "docker-compose*.yml"
  - "deploy/**"
  - ".azure-pipelines/**"
  - "frontend/vite.config.ts"
  - "frontend/.env*"
---

# Configuração

## Settings tipados

- Cada integração/feature tem uma classe em `Infrastructure/Configuration/<Nome>Settings.cs` com `public const string SectionName` e defaults seguros para dev.
- Registrar com `services.Configure<T>(configuration.GetSection(T.SectionName))` no `DependencyInjection.cs` e consumir via `IOptions<T>` no construtor.
- Não ler `IConfiguration["..."]` espalhado em services; `Program.cs` só lê o que é necessário para montar o pipeline.
- Configuração obrigatória em produção deve ser validada no startup (`ValidateRequiredConfiguration`) — falhar cedo, não na primeira requisição.

## Arquivos e ambientes

- HML/PRD recebem configuração pelas App Settings do Azure App Service.
- Chaves aninhadas em variáveis de ambiente usam `__`: `Integration__CemDesktop__ApiUrl`, `Cors__AllowedOrigins`.
- Ao adicionar configuração nova: default em código (se seguro), valor de dev no `docker-compose.yml`, e avisar no PR que HML/PRD precisam da App Setting.
- Feature flags/comportamento por ambiente via configuração (`Swagger:Enabled`, `Database:AutoMigrate`), não via `if (env == "Production")` espalhado.

## Secrets

- A proibição de expor secrets do `CLAUDE.md` vale também para testes, exemplos, comentários e defaults de settings (incluindo `AppSecret` da Meta e chave JWT).
- Ao logar configuração, mascarar com `MaskSecret`/`DescribeConnectionString` como no `Program.cs`.
- Valores de dev no `docker-compose.yml` são exclusivamente de dev; nunca reaproveitar em HML/PRD.

## Frontend

- Variáveis só via `import.meta.env.VITE_*`; tudo com prefixo `VITE_` vai para o bundle público — nunca colocar segredo.
- Proxy de dev (`VITE_DEV_API_PROXY`) e HTTPS (`VITE_DEV_HTTPS`) são só para desenvolvimento.

## Resiliência de clientes HTTP

- Timeout, retry e circuit breaker de integrações externas vêm do settings (`TimeoutSeconds`, `RetryCount`, `CircuitBreaker*`) e são aplicados com Polly no `AddHttpClient`, seguindo `GetRetryPolicy`/`GetCircuitBreakerPolicy` existentes.
