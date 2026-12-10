# ADR-002: PostgreSQL como banco de dados

- **Status:** Accepted
- **Data:** 2019-04-01
- **Decisores:** Rafael Lima (CTO)
- **Relações:** nenhuma declarada nesta ADR (a [ADR-003](ADR-003-isolamento-de-clinicas-por-schema-no-postgresql.md) depende desta)

## Contexto e problema

O MVP precisava de um banco relacional para agenda, pacientes e agendamentos. Na ata do kickoff, o banco aparece só em "Outros pontos de stack", já como fato consumado: "Banco: Postgres (o Rafael já deixou configurado)". O commit inicial, de um dia antes da reunião, já trazia `DB_CONNECTION=pgsql` no `.env.example` e um serviço `postgres:11` no `docker-compose.yml` (`c5c258b`, 2019-04-01).

## Opções consideradas

- PostgreSQL. É a única opção que aparece nas fontes.
- **Needs Input:** quais alternativas (MySQL, o padrão mais comum em projetos Laravel na época, ou outras) foram consideradas, se alguma foi.

## Decisão

Usar PostgreSQL como banco da aplicação. A escolha foi feita pelo Rafael antes do kickoff: o commit inicial de 2019-04-01 (`c5c258b`) já configura o banco. A ata de 2019-04-02 a registra sem discussão. Esta ADR usa a data do primeiro registro, o commit.

## Consequências

### Positivas

- O isolamento por schema decidido no mesmo kickoff ([ADR-003](ADR-003-isolamento-de-clinicas-por-schema-no-postgresql.md)) depende de recursos do PostgreSQL (schemas e `search_path`).
- Em 2022, o PostgreSQL permitiu que Row Level Security fosse avaliado como opção de multi-tenancy (`contexto/atas/2022-05-20-reuniao-tenancy.md`, opção c), embora descartado.
- A decisão segue vigente: o HEAD usa `postgres:16.15-alpine` (`docker-compose.yml`), depois de upgrades para 13 (`ea99585`), 15 (`3962b4f`) e 16 (`c83bd4a`). Em produção, o banco é o RDS da AWS (postmortem de 2022).

### Negativas

- **Needs Input:** as fontes não registram desvantagens consideradas na escolha.
- A busca de pacientes por nome continua no banco, sem tolerância a erro de digitação ou falta de acento (`app/Http/Controllers/PacienteController.php`). Um teste com Scout e Meilisearch em 2023 foi revertido (`a9de541`, `307e564`, `c99efbb`) e não virou decisão (ver os [candidatos descartados no índice](README.md#candidatos-avaliados-que-não-viraram-adr)).

## Needs Input

- **Needs Input:** por que PostgreSQL. A ata só diz que o Rafael "já deixou configurado". Nenhuma fonte registra motivo, critério ou alternativa. Só o Rafael (fora da empresa desde 2024-06-28) poderia responder.

## Evidências

- Rastro: `contexto/atas/2019-04-02-kickoff-tecnico.md`, seção 2, "Outros pontos de stack" (2019-04-02).
- Rastro: `docs/ARQUITETURA.md`, seção "Banco de dados e clínicas".
- Commits: `c5c258b` (2019-04-01, `.env.example` com `DB_CONNECTION=pgsql` e `docker-compose.yml` com `postgres:11`), `c83bd4a` (2024-05-14, Postgres 16).
- Arquivos: `.env.example`, `docker-compose.yml`, `config/database.php`.
