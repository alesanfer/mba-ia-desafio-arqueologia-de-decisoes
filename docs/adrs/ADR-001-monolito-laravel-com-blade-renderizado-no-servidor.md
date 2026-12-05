# ADR-001: Monólito Laravel com telas Blade renderizadas no servidor

- **Status:** Accepted
- **Data:** 2019-04-01
- **Decisores:** Helena Duarte (CEO), Rafael Lima (CTO), Juliana Prado
- **Relações:**
  - relates to [ADR-008](ADR-008-api-rest-versionada-na-url-no-monolito.md)

## Contexto e problema

O MVP precisava estar em produção para três clínicas parceiras em três meses (começo de julho de 2019), prazo que a CEO chamou de "inegociável" porque as mensalidades começavam a contar em julho. O time era de duas pessoas, Rafael e Juliana. Faltava decidir a stack e a forma de construir: aplicação única ou back-end e front-end separados (ata do kickoff, seções 1 e 2).

## Fatores de decisão

- Domínio do time: os dois "dominam PHP e Laravel e já entregaram projetos assim".
- O prazo não comportava aprender uma stack nova nem manter dois projetos (API + front).
- As telas do MVP eram formulários e listagens, sem interface dinâmica.

## Opções consideradas

1. Monólito PHP/Laravel com telas renderizadas no servidor em Blade.
2. Back-end em Node com uma SPA em React.

## Decisão

Opção 1. O primeiro registro da decisão está no git: em 2019-04-01, mesmo dia do commit inicial (`c5c258b`, Laravel 5.8), o commit `92b00f0` ("remove frontend do skeleton, vamos de blade puro") apagou o scaffolding de Vue/Sass/webpack (`webpack.mix.js`, `resources/js/bootstrap.js`). A ata do kickoff, no dia seguinte, formaliza a decisão e registra os motivos: "um monólito em **PHP com Laravel**, com as telas renderizadas no servidor em **Blade**. Sem front-end separado". Esta ADR usa a data do primeiro registro.

A opção 2 foi descartada porque "ninguém do time tem experiência real com essa combinação e o prazo do MVP não comporta a curva de aprendizado". O Rafael ressalvou que "pode fazer sentido rever no futuro se houver app ou front mais rico".

## Consequências

### Positivas

- Um projeto só para manter, sem build de JavaScript: o visual vem de um CSS simples em `public/css/painel.css` (`docs/ARQUITETURA.md`).
- A decisão continua vigente: o painel no HEAD são views Blade servidas por `routes/web.php`.
- Quando surgiu o app do paciente, em 2021, a API foi criada dentro do mesmo monólito, em `routes/api.php`, e não como serviço separado ([ADR-008](ADR-008-api-rest-versionada-na-url-no-monolito.md)).

### Negativas

- Sem front-end rico, qualquer interação mais dinâmica no painel depende de páginas inteiras renderizadas no servidor.
- O app mobile, quando veio, precisou de uma segunda interface (a API) no mesmo código, sem compartilhar a camada de apresentação com o painel.
- Os "Próximos passos" do `docs/ARQUITETURA.md` previam separar a agenda num microsserviço em 2020. Isso nunca aconteceu, e o documento ficou desatualizado sem registro de que a ideia foi abandonada.

## Needs Input

- **Needs Input:** por que a ideia de separar a agenda em microsserviço ("quando o número de clínicas justificar", `docs/ARQUITETURA.md`) foi abandonada. As fontes não registram a discussão. O HEAD mostra que a agenda continua no monólito (`app/Agenda/Disponibilidade.php`, extraída como serviço interno em `e3b2252`, 2025-01-21).

## Evidências

- Rastro: `contexto/atas/2019-04-02-kickoff-tecnico.md`, seção 2 (2019-04-02: formalização, motivos e alternativa descartada).
- Rastro: `docs/ARQUITETURA.md` (seção "Visão geral" e "Próximos passos").
- Commits: `c5c258b` (2019-04-01, projeto inicial Laravel 5.8) e `92b00f0` (2019-04-01, remove frontend do skeleton).
- Arquivos: `routes/web.php`, `public/css/painel.css`, `webpack.mix.js` (removido em `92b00f0`).
