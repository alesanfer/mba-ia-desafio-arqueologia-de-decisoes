# ADR-010: Migração da hospedagem de uma VPS para a AWS

- **Status:** Accepted
- **Data:** 2021-06-07
- **Decisores:** **Needs Input** (o registro é do Rafael Lima; não há quem tenha decidido nem quando)
- **Relações:**
  - relates to [ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)

## Contexto e problema

Desde o MVP, a produção rodava numa única VPS: nginx, PHP-FPM, PostgreSQL e cron no mesmo servidor, com backup diário feito pelo provedor e deploy por `scripts/deploy.sh` via SSH (`docs/ARQUITETURA.md`; `48fa4b5`).

As fontes mostram alguns sinais de aperto na VPS, mas **nenhuma liga esses sinais à migração**:

- "o Postgres, que já fica apertado na VPS de tarde" (Rafael, 2020-02-12);
- disco da VPS em 85% por dumps antigos (#arquitetura, 2020-05-06);
- SMTP da VPS lento à tarde (Juliana, 2020-02-11).

## Opções consideradas

- **Needs Input:** as fontes não registram as opções avaliadas: outro provedor, VPS maior, outros serviços gerenciados.

## Decisão

Mover a produção para a AWS. O único registro é um aviso posterior: "pra registrar aqui: a migração da VPS pra AWS terminou na sexta. RDS, ElastiCache, aplicação e worker rodando lá. a VPS desliga dia 30" (Rafael, #arquitetura 2021-06-07).

O git mostra a preparação e a limpeza:

- `69b2887` (2021-05-11): "configuração para rodar atrás do load balancer", com `TrustProxies` confiando em todos os proxies e logs em `stderr` em vez de arquivo diário;
- `cad4e26` (2021-06-08): remove `scripts/deploy.sh`, `scripts/crontab` e a config do supervisor;
- `d93c79b` (2021-06-15): scheduler em contêiner próprio, substituindo o cron do servidor.

O postmortem de 2022 descreve o resultado: RDS, duas instâncias atrás de um balanceador, contêiner de worker, ElastiCache para fila e sessões, e deploy por pipeline.

## Consequências

### Positivas

- Serviços gerenciados para banco (RDS) e Redis (ElastiCache), com criptografia de disco ativada no banco (`contexto/emails/2022-05-03-dpo-criptografia.md`).
- Escala horizontal da aplicação. A segunda instância expôs o estado local em disco, que levou às [ADR-011](ADR-011-anexos-no-s3-com-url-pre-assinada.md) e [ADR-012](ADR-012-sessoes-no-redis.md).

### Negativas

- A segunda instância atrás do balanceador quebrou anexos e sessões, que estavam em disco local, até a correção de agosto de 2021 (#arquitetura, 2021-08-10).
- Limite de conexões do RDS passou a ser uma preocupação (ata de 2022-05-20, opção b).
- **Needs Input:** custo da migração e custo mensal antes e depois não estão nas fontes.

## Needs Input

- **Needs Input:** por que a empresa saiu da VPS, quem decidiu e quando. A mensagem de 2021-06-07 só registra o fim da migração. A data desta ADR é a desse registro, e o primeiro commit preparatório (`69b2887`) é de 2021-05-11.
- **Needs Input:** por que AWS e não outro provedor. Em 2020-02-12, o Rafael tinha dito que não abriria conta na AWS "só pra ter fila", o que indica que a ida para a AWS foi decidida por outro motivo, não registrado.

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2021-06-07 (registro da migração), 2020-02-12 e 2020-05-06 (contexto da VPS).
- Rastro: `docs/postmortems/2022-04-12-deploy-travado.md`, seção "Contexto da infraestrutura".
- Rastro: `docs/ARQUITETURA.md`, seção "Infraestrutura" (estado anterior).
- Commits: `48fa4b5`, `69b2887`, `cad4e26`, `d93c79b`.
- Arquivos: `scripts/deploy.sh` (removido em `cad4e26`), `app/Http/Middleware/TrustProxies.php`, `.env.example`, `docker-compose.yml`.
