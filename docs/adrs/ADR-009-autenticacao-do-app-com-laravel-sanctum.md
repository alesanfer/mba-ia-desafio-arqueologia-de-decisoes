# ADR-009: Autenticação do app do paciente com Laravel Sanctum

- **Status:** Accepted
- **Data:** 2021-02-17
- **Decisores:** Rafael Lima, Beatriz Nogueira, Juliana Prado
- **Relações:**
  - depends on [ADR-008](ADR-008-api-rest-versionada-na-url-no-monolito.md)
  - amended by [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)

## Contexto e problema

A API do app ([ADR-008](ADR-008-api-rest-versionada-na-url-no-monolito.md)) precisava autenticar pacientes, que até então não tinham login no sistema. Um requisito apareceu na discussão: poder derrubar o acesso. "paciente perde o celular, clínica bloqueia o paciente, como derruba o token?" (Juliana, #arquitetura 2021-02-17).

## Opções consideradas

1. JWT com a biblioteca jwt-auth (pacote do Composer do autor "tymon"), sugerido pela Beatriz, que usava a biblioteca no emprego anterior. A revogação seria por blacklist no cache ou por token curto com refresh.
2. Laravel Sanctum, com token opaco guardado no banco.

## Decisão

Opção 2: "fechado: REST, /api/v1, Sanctum com um token por dispositivo" (Rafael).

Motivos registrados:

- "jwt stateless é chato de revogar" (Juliana);
- blacklist ou refresh seria "reinventar sessão em cima de jwt", enquanto no Sanctum "revogar é apagar a linha" (Rafael);
- "é oficial do laravel, menos uma dependência de terceiro" (Beatriz).

No desenho original, a tabela `personal_access_tokens` ficava no schema de cada clínica. O app enviava o slug da clínica no login e no header `X-Clinica`, e o middleware ajustava o `search_path` antes do Sanctum (#arquitetura 2021-02-18; `4381c6b` criou `database/migrations/tenant/2019_12_14_000001_create_personal_access_tokens_table.php`).

## Consequências

### Positivas

- Revogação simples: o token é uma linha no banco.
- Vigente no HEAD: o pacote do Sanctum (laravel, sanctum) no `composer.json`, `app/Models/Paciente.php` com `HasApiTokens`, login em `app/Http/Controllers/Api/V1/AuthController.php` (cria um token por `dispositivo`) e rotas protegidas por `auth:sanctum` em `routes/api.php`. Em `40d1dc9` (2023-07-11), a tabela de tokens ganhou `expires_at` (`database/migrations/2023_07_11_140500_add_expires_at_to_personal_access_tokens_table.php`).

### Negativas

- Toda requisição autenticada consulta o banco para validar o token.
- Com os tokens no schema da clínica, a identificação da clínica dependia de um header enviado pelo cliente (`X-Clinica`). Isso mudou com a [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md): no schema único, a clínica passou a vir do dono do token (`9356b12`, 2022-07-12, que removeu `app/Http/Middleware/IdentificarTenantPorCabecalho.php`).

## Needs Input

- **Needs Input:** as fontes não dizem se existe hoje algum fluxo para a clínica revogar tokens de um paciente bloqueado, que foi o requisito que motivou a escolha. O HEAD não tem rota nem comando para isso.

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2021-02-17 e 2021-02-18.
- Rastro: `contexto/atas/2022-05-20-reuniao-tenancy.md` (identificação "do token, na API").
- Commits: `4381c6b`, `e75f608`, `7e10085`, `9356b12`, `40d1dc9`.
- Arquivos: `config/sanctum.php`, `app/Http/Controllers/Api/V1/AuthController.php`, `routes/api.php`, `app/Models/Paciente.php`.
