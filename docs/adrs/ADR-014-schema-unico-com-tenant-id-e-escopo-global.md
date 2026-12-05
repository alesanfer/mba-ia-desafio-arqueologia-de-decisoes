# ADR-014: Schema único com `tenant_id` e escopo global na aplicação

- **Status:** Accepted
- **Data:** 2022-05-20
- **Decisores:** Rafael Lima, Marcos Teixeira, Juliana Prado, Thiago Fonseca, Beatriz Nogueira
- **Relações:**
  - supersedes [ADR-003](ADR-003-isolamento-de-clinicas-por-schema-no-postgresql.md)
  - depends on [ADR-013](ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md)
  - amends [ADR-009](ADR-009-autenticacao-do-app-com-laravel-sanctum.md)

## Contexto e problema

Em 2022-04-12, a release 2.14 precisava de uma coluna nova em `agendamentos`. O `tenants:migrate` levou cerca de 5h30 para passar pelos 380 schemas da [ADR-003](ADR-003-isolamento-de-clinicas-por-schema-no-postgresql.md), e as clínicas ainda não migradas ficaram com erro 500. Cerca de 300 lembretes não saíram. O postmortem abriu a ação "Avaliar o modelo de multi-tenancy".

Na reunião de 2022-05-20, o Rafael listou os dois problemas que qualquer opção precisava resolver:

1. o tempo de migration cresce com o número de clínicas (380, com previsão de mais de 600 até o fim de 2023);
2. durante o deploy existe um estado misto.

## Opções consideradas

1. **Manter um schema por clínica, com migrations em paralelo** (protótipo da Juliana: de 5h30 para cerca de 50 min com 8 processos). Descartada: "só reduz o tempo; não muda a natureza do problema". O estado misto continua, e o paralelismo é limitado pela carga do banco.
2. **Um banco por clínica.** Descartada: piora a migração e a gestão de conexões, e "o limite de conexões do RDS já é uma preocupação hoje".
3. **Schema único com Row Level Security do PostgreSQL.** Descartada porque conflita com o pool de conexões (risco de herdar a variável de sessão de outra requisição) e porque "ninguém do time domina RLS".
4. **Schema único com coluna `tenant_id` e escopo global na aplicação.** Escolhida.

## Decisão

Opção 4. Todas as tabelas de clínica ganham `tenant_id`. A trait `BelongsToTenant` aplica um escopo global que filtra pela clínica e preenche o campo na criação. Um middleware identifica a clínica do usuário logado ("ou do token, na API"), e os jobs carregam o `tenant_id`. O `tenants:migrate` deixa de existir.

Motivo registrado na ata: "A migration passa a rodar uma vez só, independentemente do número de clínicas, e o deploy deixa de ter estado misto". A condição para começar foi a criptografia por campo já em produção ([ADR-013](ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md)).

Implementação:

- `396964c` (2022-06-07): `app/Tenancy/BelongsToTenant.php`, `app/Tenancy/TenantScope.php` e `app/Tenancy/TenantContext.php`;
- `e75b0d0` (2022-06-08): `app/Http/Middleware/IdentificarTenant.php`;
- `08fab1a` (2022-06-09): `database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`;
- `f60eb60`: cópia dos dados dos schemas;
- `f61f605`: testes de isolamento;
- `827b1b7` (2022-06-28): remoção do schema por clínica.

A janela de produção foi num sábado, concluída em 2022-06-27. Na API, a clínica passou a ser identificada pelo dono do token Sanctum (`9356b12`, 2022-07-12), o que emenda a [ADR-009](ADR-009-autenticacao-do-app-com-laravel-sanctum.md).

## Divergência entre fontes

Sobre o **motivo** da unificação:

- **Ata de 2022-05-20** (`contexto/atas/2022-05-20-reuniao-tenancy.md`): o motivo é o deploy (tempo de migration e estado misto). O Thiago citou como efeito colateral que talvez desse para usar uma instância de RDS menor, e a ata registra: "**Não foi motivo da escolha**; Rafael pediu para não vender a mudança internamente como economia, porque o motivo é o deploy".
- **#geral, 2023-10-17** (`contexto/slack/geral.md`): a CEO, montando a apresentação para o conselho, diz que "a unificação do banco foi pra economizar no RDS", e o Thiago confirma que "a conta caiu bastante depois disso".

**Fonte adotada: a ata.** Ela foi escrita no dia da decisão, por quem participou da reunião, e trata a questão de forma explícita, inclusive descartando a economia como motivo. A conversa de 2023 aconteceu um ano e meio depois, num contexto de apresentação comercial, e foi dita de memória (o `contexto/LEIA-ME.md` alerta que "as pessoas falam de memória"). O que o Thiago confirma é a queda de custo, que a própria ata previa como efeito colateral, não o motivo. A redução de custo entra abaixo como consequência.

## Consequências

### Positivas

- Uma migration roda uma vez só, para todas as clínicas, e o deploy deixa de ter estado misto.
- Menos conexões e metadados. A conta de infraestrutura caiu depois da migração (#geral, 2023-10-17), como efeito colateral.
- Vigente no HEAD: 9 models usam `BelongsToTenant` (`app/Models/`), as rotas do painel e da API passam pelo middleware `tenant` (`routes/web.php`, `routes/api.php`), e existem testes de isolamento entre clínicas (`tests/Feature/Tenancy`).

### Negativas

- O isolamento passou a depender da aplicação. "Uma consulta que fuja do escopo global (SQL cru, `DB::table`, `withoutGlobalScopes`) pode trazer dados de outra clínica" (ata). A mitigação prevista era revisão obrigatória e testes. O HEAD tem consultas que filtram `tenant_id` à mão, como `app/Console/Commands/EnfileirarLembretes.php`, e `DB::table` sem escopo, como `app/Console/Commands/CriptografarDadosPacientes.php`.
- A reescrita do comando de lembretes na unificação introduziu um bug de fuso: lembretes saíam 3 horas adiantados até a correção de 2022-11-08 (`81c9949`; #geral 2022-11-08).
- **Needs Input:** as fontes não confirmam se a DPO foi avisada para atualizar o RIPD depois da migração, uma ação da ata sem registro de conclusão.

## Evidências

- Rastro: `docs/postmortems/2022-04-12-deploy-travado.md` (gatilho).
- Rastro: `contexto/atas/2022-05-20-reuniao-tenancy.md` (opções, decisão, riscos, condição).
- Rastro: `contexto/slack/arquitetura.md`, 2022-06-27 (janela concluída).
- Rastro: `contexto/slack/geral.md`, 2022-11-08 e 2023-10-17 (bug de fuso e divergência).
- Commits: `396964c`, `e75b0d0`, `08fab1a`, `f60eb60`, `f61f605`, `827b1b7`, `9356b12`, `d7a7363`.
- Arquivos: `app/Tenancy/BelongsToTenant.php`, `app/Tenancy/TenantScope.php`, `app/Http/Middleware/IdentificarTenant.php`, `database/migrations/2022_06_28_113000_remove_schema_from_tenants_table.php`.
