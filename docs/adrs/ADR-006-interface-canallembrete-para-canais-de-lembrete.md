# ADR-006: Interface `CanalLembrete` para os canais de lembrete

- **Status:** Accepted
- **Data:** 2020-03-10
- **Decisores:** Rafael Lima
- **Relações:**
  - relates to [ADR-007](ADR-007-sms-via-twilio-como-canal-de-lembrete.md)
  - relates to [ADR-015](ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md)

## Contexto e problema

O time ia acrescentar SMS aos lembretes ([ADR-007](ADR-007-sms-via-twilio-como-canal-de-lembrete.md)), e a CEO pediu: "um dia vai ter WhatsApp, deixa preparado" (#arquitetura, 2020-03-10). Até então, o job de lembrete chamava o envio de e-mail diretamente (`app/Mail/LembreteConsulta.php`).

## Opções consideradas

1. O job chama o provedor de SMS diretamente, como fazia com o e-mail.
2. Uma interface de canal da qual e-mail e SMS são implementações, com a escolha feita fora do job.

## Decisão

Opção 2. O Rafael decidiu: "o job não chama o Twilio direto. cria uma interface `CanalLembrete` com `enviar($paciente, $mensagem)`, e o e-mail vira só uma implementação dela. o SMS é outra implementação. quando vier whatsapp é só mais uma". Sobre quem escolhe o canal: "por enquanto simples: um canal pra todo mundo, configurado no .env".

Implementação: `850b301` (`app/Lembretes/CanalLembrete.php` e `app/Lembretes/Canais/EmailCanal.php`, ligados no `app/Providers/AppServiceProvider.php`) e `ecca671` (canal configurado no env). Em `8e6ba6a` (2020-07-08) veio um canal de log para desenvolvimento, que embrulha outro canal.

## Consequências

### Positivas

- O WhatsApp, em 2023, entrou "como mais uma implementação do `CanalLembrete`, com uma cadeia que tenta o whatsapp e cai pro sms. quase não mexemos no job" (Marcos). A Juliana resumiu: "a interface de 2020 se pagou" (#geral, 2023-09-12).
- Vigente no HEAD: `app/Lembretes/CanalLembrete.php` define `nome()`, `aceita()` e `enviar()`. `app/Lembretes/FabricaDeCanais.php` monta os canais, e `app/Lembretes/Canais/LogCanal.php` substitui o envio real quando o driver é `log`.

### Negativas

- A escolha do canal ficou global (uma configuração para todas as clínicas). As fontes não registram se a escolha por clínica, perguntada pela Juliana, foi retomada depois.
- O `EmailCanal` ficou no código depois de deixar de ser usado e só foi apagado em `5b4aca3` (2023-12-05).

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2020-03-10 (decisão).
- Rastro: `contexto/slack/geral.md`, 2023-09-12 (consequência).
- Commits: `850b301` (2020-03-10), `ecca671`, `8e6ba6a`, `16d93d2`.
- Arquivos: `app/Lembretes/CanalLembrete.php`, `app/Lembretes/FabricaDeCanais.php`, `app/Providers/AppServiceProvider.php`, `app/Lembretes/Canais/EmailCanal.php` (removido em `5b4aca3`).
