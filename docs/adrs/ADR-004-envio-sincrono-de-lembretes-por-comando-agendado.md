# ADR-004: Envio síncrono de lembretes por comando agendado no cron

- **Status:** Superseded
- **Data:** 2019-06-03
- **Decisores:** Juliana Prado, Rafael Lima
- **Relações:**
  - superseded by [ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)

## Contexto e problema

O escopo do MVP incluía o "lembrete do atendimento para o paciente por e-mail". A ata do kickoff já previa "Lembretes: comando agendado no cron (detalhes com a Juliana)" e "Envio de e-mail: SMTP do provedor da VPS por enquanto". Faltava definir como o comando enviaria as mensagens.

## Opções consideradas

1. O comando agendado envia cada e-mail na hora, de forma síncrona, dentro da própria execução.
2. **Needs Input:** as fontes não registram outra opção discutida em 2019. A fila só aparece como alternativa em 2020, ver [ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md).

## Decisão

Opção 1. A Juliana anunciou: "comando `lembretes:enviar` no cron a cada 10 min, pega quem tem atendimento nas próximas 24h e manda". O Rafael respondeu: "por enquanto síncrono mesmo, são 3 clínicas" (#arquitetura, 2019-06-03).

O commit `2187466` (2019-06-04) criou `app/Console/Commands/EnviarLembretes.php`, agendado com `everyTenMinutes()` em `app/Console/Kernel.php`, e a coluna `lembrete_enviado_em`. O cron do servidor chamava `schedule:run` a cada minuto (`scripts/crontab`, commit `48fa4b5`).

## Consequências

### Positivas

- Nenhuma infraestrutura além do cron e do SMTP. Com 3 clínicas, a execução levava cerca de 20 segundos (#arquitetura, 2020-02-11).

### Negativas

- O tempo de execução crescia com o volume. Em 2020-02-10, o comando levou 14 minutos. Como o cron o chama a cada 10, a execução seguinte começava antes da anterior acabar, e as duas pegavam os mesmos agendamentos. Resultado: pacientes recebiam o lembrete duas ou três vezes (#arquitetura, 2020-02-11).
- Cada e-mail abria uma conexão SMTP, e "o smtp da VPS fica lento de tarde" (Juliana, 2020-02-11).
- Substituída pela fila com worker dedicado ([ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)).

## Evidências

- Rastro: `contexto/atas/2019-04-02-kickoff-tecnico.md`, seção 2.
- Rastro: `contexto/slack/arquitetura.md`, 2019-06-03 (decisão) e 2020-02-11 (problemas).
- Rastro: `docs/ARQUITETURA.md`, seção "Lembretes".
- Commits: `2187466` (2019-06-04), `48fa4b5` (2019-06-25, crontab), `d79772d` (2020-02-17, comando substituído).
- Arquivos: `app/Console/Commands/EnviarLembretes.php` (removido em `d79772d`), `app/Console/Kernel.php`, `scripts/crontab`.
