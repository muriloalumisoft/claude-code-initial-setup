# Segurança

Base: seções "Autenticação e autorização" e "Multi-tenancy" (se existir) do `CLAUDE.md`, que descrevem perfis, permissões, middlewares e helpers de identidade do projeto. Aqui só o que vale para qualquer stack.

## Isolamento de dados (prioridade máxima)

- Identificadores de acesso (tenant, usuário, cliente) nunca vêm do corpo, query string ou header enviado pelo cliente — vêm da identidade autenticada.
- Buscar recurso por id sempre junto do dono/tenant (`id = ? AND tenant_id = ?`); buscar só por id e checar depois é aceitável apenas se o retorno para quem não é dono for 404.
- Ao criar recurso com dono/tenant, atribuir a partir da identidade autenticada no servidor.
- Jobs, consumidores de fila e integrações recebem/derivam identidade de forma confiável (mensagem gerada pelo próprio sistema, cadastro da API key), nunca de dado de terceiro sem validação.

## Autenticação e autorização

- Todo endpoint declara autorização explicitamente; acesso anônimo é explícito e justificado.
- Checagem de permissão no backend, nunca só escondendo ação no frontend.
- Comparação de secrets/API keys/assinaturas em tempo constante.
- Token em query string só onde o protocolo exige (ex.: handshake de WebSocket).
- Webhooks de terceiros validam assinatura antes de processar.
- Validação de token (assinatura, expiração, issuer, audience) nunca desligada.

## Entrada e dados

- Validar todo input; limitar tamanho de strings, listas, arquivos e páginas.
- Consultas sempre parametrizadas (ORM/query builder/prepared statements); proibido montar SQL/consulta concatenando input.
- Nunca desserializar tipos arbitrários nem executar/avaliar conteúdo vindo do usuário (`eval`, templates não confiáveis, comandos de shell montados com input).
- Upload: validar extensão, tipo e tamanho; nome/caminho gerado pelo servidor; nunca usar caminho vindo do cliente (path traversal).
- Não expor modelos internos, hashes, ids de outros donos ou campos sensíveis nas respostas (mass assignment e excesso de dados).
- Senhas só com algoritmo de hash próprio para senha (Argon2, bcrypt, scrypt, PBKDF2); nunca logar ou retornar.

## Frontend

- Nada sensível em variáveis ou arquivos que vão para o bundle.
- Não renderizar HTML bruto vindo da API/usuário sem sanitização.
- Redirecionamentos com URL vinda de query string só para destinos internos.
- Ocultar ações na UI é UX, não segurança — o backend precisa negar.

## Infraestrutura e dependências

- Não desabilitar validação de certificado nem abrir CORS para qualquer origem com credenciais.
- Endpoints de debug, documentação interativa e métricas não expõem dados em produção.
- Não adicionar dependência com vulnerabilidade conhecida; atualizar quando a correção for simples e compatível.
