---
paths:
  - "backend/**/*.cs"
  - "gateway/**/*.cs"
  - "whatsapp/**/*.cs"
  - "frontend/src/**/*.{ts,tsx}"
---

# Segurança

Base: "Multi-tenancy na prática" e "Autenticação e integrações" do `CLAUDE.md`. Aqui só o que complementa.

## Isolamento de tenant (prioridade máxima)

- `TenantId` nunca vem do body, query string ou header enviado pelo cliente.
- Buscar por id sempre com `TenantId` junto (`Where(x => x.Id == id && x.TenantId == tenantId)`); buscar só por id e checar depois é aceitável apenas se o retorno para outro tenant for 404.
- Ao criar entidade tenant-scoped, atribuir `TenantId` do contexto no service.
- Jobs, consumidores de fila e integrações sem `HttpContext` devem receber/derivar o tenant de forma confiável (mensagem assinada pelo próprio sistema ou cadastro da API key), nunca de dado do parceiro sem validação.

## Autenticação e autorização

- Todo controller declara autorização na classe: `[Authorize]`, `[Authorize(Policy = ...)]`, `[ApiKeyAuth(...)]` ou `[AllowAnonymous]` explícito e justificado.
- Checagem de perfil no backend, nunca só escondendo botão no frontend.
- No portal, o `customerId` vem do token; cliente nunca acessa dados de outro cliente do mesmo tenant.
- Respeitar `SellerLinkMiddleware` e `DefaultResellerReadOnlyMiddleware` (cliente da revenda padrão é somente leitura); rota nova de escrita do portal precisa ser coberta por eles.
- API keys de ERP/CEM comparadas em tempo constante.
- Token JWT na query (`access_token`) é aceito só em `/hubs`.
- Webhooks da Meta validam assinatura (`X-Hub-Signature-256`/`signed_request`) antes de processar.

## Entrada e dados

- Validar todo input com FluentValidation; limitar tamanho de strings, listas e `pageSize`.
- EF Core com LINQ/parâmetros; `FromSqlRaw`/`ExecuteSqlRaw` com interpolação de input é proibido (usar `FromSqlInterpolated` ou parâmetros).
- Upload: validar extensão, content-type e tamanho; nome de blob gerado pelo servidor e prefixado pelo tenant; nunca usar caminho vindo do cliente.
- Não expor entidades, ids internos de outros tenants, hashes ou campos sensíveis em DTOs.
- Senhas só via `IPasswordHasher<T>`; nunca logar ou retornar.

## Frontend

- Nada sensível em `VITE_*` ou no bundle.
- Não usar `dangerouslySetInnerHTML` com conteúdo vindo da API/usuário (mensagens do WhatsApp, observações de pedido) sem sanitização.
- Redirecionamentos com URL vinda de query string só para destinos internos.
- Ocultar ações no UI é UX, não segurança — o backend precisa negar.

## Infraestrutura

- Não desabilitar validação de certificado, CORS aberto (`AllowAnyOrigin` com credenciais) ou `ValidateLifetime`/`ValidateIssuer` do JWT.
- `DebugController` e Swagger não podem expor dados em produção (Swagger controlado por `Swagger:Enabled`).
