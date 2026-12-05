# ADR-008: API REST versionada na URL (`/api/v1`) dentro do monólito

- **Status:** Accepted
- **Data:** 2021-02-17
- **Decisores:** Rafael Lima, Beatriz Nogueira
- **Relações:**
  - relates to [ADR-001](ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md)
  - relates to [ADR-009](ADR-009-autenticacao-do-app-com-laravel-sanctum.md)

## Contexto e problema

Em 2021-02-17, Rafael e Beatriz fecharam o escopo da primeira versão do app do paciente: ver horários livres, marcar, ver os agendamentos e cancelar. Até então, tudo era Blade ([ADR-001](ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md)), então o app precisaria de uma API.

Um app de loja não pode ser obrigado a atualizar: "tem paciente que vai ficar meses com a versão velha instalada", e por isso "a gente não pode quebrar contrato" (Beatriz).

## Opções consideradas

1. REST com a versão na URL (`/api/v1/...`), no mesmo monólito.
2. REST com a versão em header.
3. GraphQL. O `docs/ARQUITETURA.md` (2019) previa "App do paciente em React Native, consumindo uma API GraphQL" nos próximos passos.

## Decisão

Opção 1. O Rafael definiu que "a api mora no mesmo monolito, em routes/api.php". A Beatriz propôs a versão na URL: se o contrato mudar muito, "vira /api/v2 e a v1 continua viva até o pessoal atualizar". O Marcos perguntou se versão no header não seria mais "correto", e a Beatriz respondeu: "na URL é mais fácil de enxergar no log e de rotear. e no app é só a base url". O Rafael fechou: "vai de URL. simples" (#arquitetura, 2021-02-17).

Implementação: `e75f608`, `c1f87bc`, `5d1b376`, `b267361` e `4f09b9c` (março de 2021). A v1 entrou em produção em 2021-03-24.

## Divergência entre fontes

O `docs/ARQUITETURA.md` (2019) anunciava GraphQL para o app. O #arquitetura de 2021 registra REST, e nenhuma fonte discute o abandono do GraphQL.

**Fonte adotada:** o #arquitetura de 2021-02-17. Ela é posterior, é a conversa em que a decisão foi tomada, e o código confirma o REST (`routes/api.php`). O documento de 2019 era só um plano ("Próximos passos") e nunca foi atualizado.

## Consequências

### Positivas

- O contrato da v1 se manteve: "o app 3.0 continua usando /api/v1, não precisou de v2" (Beatriz, #arquitetura 2023-08-01). Novos recursos, como o reagendamento (`09c6423`), entraram como campos opcionais (`reagendar_de`) sem quebrar a v1.
- A API reaproveita models, regras e serviços do monólito. Desde `8cd4f7d`, os horários livres usam o mesmo serviço de disponibilidade do painel (`app/Agenda/Disponibilidade.php`).
- Vigente no HEAD: `routes/api.php` com prefixo `v1` e os controllers em `app/Http/Controllers/Api/V1/`.

### Negativas

- Painel e API compartilham processo e deploy. No incidente de 2022-04-12, a API teve erro 500 junto com o painel (`docs/postmortems/2022-04-12-deploy-travado.md`).
- Manter a v1 sem quebra limita mudanças de contrato.

## Needs Input

- **Needs Input:** por que o GraphQL previsto em 2019 foi abandonado. A conversa de 2021 nem o menciona.
- **Needs Input:** o contrato da v1 foi documentado num workspace do Postman (#arquitetura 2021-02-22 e 2022-01-19), que não está no repositório nem nos rastros.

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2021-02-17 (decisão), 2021-03-24 (produção) e 2023-08-01 (contrato preservado).
- Rastro: `docs/ARQUITETURA.md`, "Próximos passos".
- Commits: `e75f608`, `c1f87bc`, `5d1b376`, `b267361`, `4f09b9c`, `09c6423`.
- Arquivos: `routes/api.php`, `app/Http/Controllers/Api/V1/HorarioController.php`, `app/Http/Controllers/Api/V1/AgendamentoController.php`.
