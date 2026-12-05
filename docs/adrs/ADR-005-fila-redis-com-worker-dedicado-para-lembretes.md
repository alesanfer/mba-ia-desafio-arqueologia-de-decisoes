# ADR-005: Fila no Redis com worker dedicado para os lembretes

- **Status:** Accepted
- **Data:** 2020-02-12
- **Decisores:** Rafael Lima, Marcos Teixeira, Juliana Prado
- **Relações:**
  - supersedes [ADR-004](ADR-004-envio-sincrono-de-lembretes-por-comando-agendado.md)

## Contexto e problema

O envio síncrono do [ADR-004](ADR-004-envio-sincrono-de-lembretes-por-comando-agendado.md) chegou a levar 14 minutos, mais que o intervalo de 10 minutos do cron. Execuções sobrepostas mandavam o mesmo lembrete duas ou três vezes, e a Clínica Movimento reclamou (#arquitetura, 2020-02-11).

Colocar `withoutOverlapping` no schedule foi considerado como paliativo. A Juliana apontou que isso "resolve a duplicação, não o tempo": a execução seguinte só pula, e os lembretes atrasam. O Rafael decidiu "tirar o envio de dentro do comando, e o withoutOverlapping entra junto".

## Opções consideradas

1. Só `withoutOverlapping` no schedule, mantendo o envio síncrono.
2. Fila com driver `database` (tabela `jobs` no PostgreSQL).
3. Fila no Redis com worker em contêiner separado.
4. Fila no Amazon SQS.

## Decisão

Opção 3: "fechado: redis + worker dedicado" (Rafael, #arquitetura 2020-02-12). O comando passa a ser `lembretes:enfileirar` e só seleciona o que precisa sair, despachando um job `EnviarLembreteAgendamento` por lembrete na fila `notificacoes`, separada da `default` "pq vai ter outras coisas lá". Uma trava no cache por agendamento evita despachar o mesmo lembrete duas vezes.

Motivos dos descartes, segundo o mesmo canal:

- **Opção 1:** não resolve o tempo de execução.
- **Opção 2:** "o worker fica fazendo polling e lock na tabela jobs o tempo todo, isso pesaria no Postgres, que já fica apertado na VPS de tarde", "e ainda tem a dúvida de em qual schema essa tabela ficaria".
- **Opção 4:** "a gente nem tá na aws"; "não vou abrir conta na aws só pra ter fila. se um dia a gente for pra lá a gente revê".

Implementação: `e4cf1d5` (Redis e worker no compose, supervisor), `2fb26b9` (job e `QUEUE_CONNECTION=redis`), `d79772d` (`lembretes:enfileirar` com `withoutOverlapping`), `6252025` (failed jobs) e `8142e75` (trava contra duplicidade).

## Consequências

### Positivas

- O comando de enfileirar passou a rodar em 3 segundos, e não houve mais reclamação de duplicados (#arquitetura, 2020-02-17/18).
- No incidente de 2022-04-12, os jobs ficaram no Redis e puderam ser reprocessados com `queue:retry` (`docs/postmortems/2022-04-12-deploy-travado.md`).
- Vigente no HEAD: `app/Console/Commands/EnfileirarLembretes.php` usa `Cache::add` como trava, `app/Jobs/EnviarLembreteAgendamento.php` usa a fila `notificacoes`, e o compose tem o serviço `worker` com `queue:work redis --queue=notificacoes,default`.

### Negativas

- Mais um serviço (Redis) e mais um processo (worker) para operar.
- Timeouts mal combinados entre job e worker causaram jobs presos e SMS repetidos quando o Twilio ficou instável. O problema foi ajustado em `83763e2` (2024-03-12: `$timeout = 30`, `$tries = 3`, backoff de 30/120/300 s; `retry_after` 90; ver #arquitetura 2024-03-12).
- **Needs Input:** quando a empresa foi para a AWS ([ADR-010](ADR-010-migracao-da-vps-para-a-aws.md)), o Redis foi para o ElastiCache. As fontes não registram se o SQS foi reavaliado, como o Rafael tinha sugerido ("se um dia a gente for pra lá a gente revê").

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2020-02-11 a 2020-02-18 (problema, opções, decisão e resultado) e 2024-03-12 (ajuste de timeouts).
- Commits: `e4cf1d5`, `2fb26b9`, `d79772d`, `6252025`, `8142e75`, `83763e2`.
- Arquivos: `app/Jobs/EnviarLembreteAgendamento.php`, `app/Console/Commands/EnfileirarLembretes.php`, `app/Console/Kernel.php`, `config/queue.php`, `docker-compose.yml`, `scripts/supervisor/horalis-worker.conf` (removido em `cad4e26`).
