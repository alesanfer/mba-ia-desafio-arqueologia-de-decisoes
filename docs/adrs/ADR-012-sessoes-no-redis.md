# ADR-012: Sessões do painel no Redis

- **Status:** Accepted
- **Data:** 2021-08-10
- **Decisores:** Rafael Lima, Thiago Fonseca
- **Relações:**
  - depends on [ADR-010](ADR-010-migracao-da-vps-para-a-aws.md)
  - relates to [ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)

## Contexto e problema

A sessão do painel era a padrão do Laravel, em arquivo (`storage/framework/sessions`, segundo o `docs/ARQUITETURA.md`). Com a segunda instância atrás do balanceador, usuários passaram a ser "deslogados do nada": "trocou de instância, perdeu a sessão" (Thiago e Juliana, #arquitetura 2021-08-10). O problema apareceu no mesmo dia do sumiço de anexos ([ADR-011](ADR-011-anexos-no-s3-com-url-pre-assinada.md)).

## Opções consideradas

1. Manter sessão em arquivo, com uma instância só.
2. Sessão no Redis, que já existia para a fila ([ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)) e estava no ElastiCache.

**Needs Input:** as fontes não registram outras alternativas consideradas, como sessão no banco, cookie ou afinidade de sessão (sticky sessions) no balanceador.

## Decisão

Opção 2: "e no mesmo movimento a sessão vai pro Redis, que a gente já tem no ElastiCache"; "sessão é só SESSION_DRIVER=redis, usa a conexão que já existe" (Rafael, #arquitetura 2021-08-10). O commit `4e96d46` (2021-08-17) mudou o driver de sessão e o de cache para Redis.

## Consequências

### Positivas

- Sessão compartilhada entre as instâncias, sem infraestrutura nova. Testes alternando instância passaram (#arquitetura, 2021-08-18).
- Vigente no HEAD: `SESSION_DRIVER=redis` no `.env.example` e `'default' => env('CACHE_DRIVER', 'redis')` em `config/cache.php`. O cache também guarda a trava de lembretes (`Cache::add` em `app/Console/Commands/EnfileirarLembretes.php`).

### Negativas

- O Redis passou a concentrar fila, sessão e cache. Uma indisponibilidade dele afeta login, lembretes e travas ao mesmo tempo.

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2021-08-10 e 2021-08-18.
- Rastro: `docs/ARQUITETURA.md`, seção "Autenticação" (estado anterior).
- Rastro: `docs/postmortems/2022-04-12-deploy-travado.md` ("Redis gerenciado (ElastiCache) para fila e sessões").
- Commit: `4e96d46`.
- Arquivos: `config/session.php`, `config/cache.php`, `.env.example`.
