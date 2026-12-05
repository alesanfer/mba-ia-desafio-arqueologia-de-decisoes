# ADR-003: Isolamento das clínicas por schema no PostgreSQL

- **Status:** Superseded
- **Data:** 2019-04-02
- **Decisores:** Helena Duarte (CEO), Rafael Lima (CTO), Juliana Prado
- **Relações:**
  - superseded by [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)
  - depends on [ADR-002](ADR-002-postgresql-como-banco-de-dados.md)

## Contexto e problema

O sistema guardaria dados de saúde de pacientes de várias clínicas, que a LGPD trata como dados sensíveis. O advogado da empresa (Dr. Otávio) recomendou "que os dados de cada clínica fiquem isolados uns dos outros da forma mais forte que for viável, para que um erro de programação não exponha pacientes de uma clínica para outra" (ata do kickoff, seção 3).

## Opções consideradas

1. Um schema por clínica (`clinica_<slug>`) no mesmo banco, com as mesmas tabelas.
2. Banco único com uma coluna `clinica_id` em cada tabela, filtrando nas consultas.

## Decisão

Opção 1. A aplicação identifica a clínica pelo usuário logado e aponta para o schema dela em cada requisição. A opção 2 foi descartada "pelo risco de vazamento de dados entre clínicas: basta uma consulta sem o filtro para mostrar dados de outra clínica".

Implementação (maio de 2019):

- `7a4da6a`: migrations das clínicas movidas para `database/migrations/tenant` e middleware `app/Http/Middleware/DefinirSchemaTenant.php`, que troca o `search_path`;
- `797ec44`: comando `tenants:migrate` (`app/Console/Commands/TenantsMigrate.php`), que roda as migrations em cada schema;
- `47031f4`: comando `tenants:criar` (`app/Console/Commands/CriarTenant.php`).

O schema `public` ficou só com `tenants` e `users` (`docs/ARQUITETURA.md`).

## Consequências

### Positivas

- Uma consulta sem filtro não enxerga outra clínica: o isolamento vinha "de graça" pela separação, nas palavras da DPO em 2022 (`contexto/emails/2022-05-03-dpo-criptografia.md`).

### Negativas

- Toda migration de tabela da clínica tinha de ir para `database/migrations/tenant`. Se fosse para a pasta normal, "a tabela é criada só no `public` e a tela quebra" (`docs/ARQUITETURA.md`).
- O tempo de migração crescia com o número de clínicas. Em 2022-04-12, o `tenants:migrate` levou cerca de 5h30 para passar por 380 schemas, e as clínicas ainda não migradas tiveram erro 500 no painel, na API e nos lembretes (`docs/postmortems/2022-04-12-deploy-travado.md`). Com cerca de 60 clínicas em 2020, uma migration parecida levava uns 10 minutos, "e ninguém percebeu a curva".
- Durante o deploy havia um estado misto, com parte dos schemas migrada e parte não.
- Complicações em decisões posteriores: em qual schema ficaria a tabela de jobs de uma fila em banco (#arquitetura 2020-02-12) e em qual schema ficariam os tokens da API (#arquitetura 2021-02-18).
- Esses problemas levaram à substituição pela [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md), concluída em `827b1b7` (2022-06-28, "remove schema por clínica").

## Evidências

- Rastro: `contexto/atas/2019-04-02-kickoff-tecnico.md`, seção 3 (2019-04-02).
- Rastro: `docs/ARQUITETURA.md`, seção "Banco de dados e clínicas" (motivo: LGPD e orientação do advogado, coerente com a ata).
- Rastro: `contexto/slack/arquitetura.md`, 2019-05-14 (middleware e `tenants:migrate` funcionando).
- Rastro: `docs/postmortems/2022-04-12-deploy-travado.md` (consequência negativa).
- Commits: `3b304c1`, `7a4da6a`, `797ec44`, `47031f4`, `827b1b7` (remoção).
- Arquivos: `app/Http/Middleware/DefinirSchemaTenant.php`, `app/Console/Commands/TenantsMigrate.php`, `database/migrations/tenant` (todos removidos em `827b1b7`).
