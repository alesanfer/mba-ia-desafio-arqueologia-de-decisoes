# ADR-007: SMS via Twilio como canal dos lembretes

- **Status:** Accepted
- **Data:** 2020-03-10
- **Decisores:** Rafael Lima, Helena Duarte
- **Relações:**
  - depends on [ADR-006](ADR-006-interface-canallembrete-para-canais-de-lembrete.md)
  - amended by [ADR-015](ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md)

## Contexto e problema

Os lembretes saíam só por e-mail desde o MVP. Em 2020-03-10, a CEO relatou que seis clínicas diziam a mesma coisa: "paciente não lê e-mail". A Odonto Vila Mariana mediu as faltas em 22% em fevereiro. As clínicas pediam SMS, e muitas pediam WhatsApp (#arquitetura, 2020-03-10).

## Opções consideradas

1. Continuar só no e-mail, melhorando texto e horário (por exemplo, 24 h e 2 h antes). Proposta do Marcos.
2. WhatsApp. A Juliana disse que o canal oficial "hoje é bem burocrático".
3. SMS por um provedor externo.

## Decisão

Opção 3, com o Twilio como provedor. Sobre a opção 1, a CEO disse que "o paciente não abre o e-mail, não é questão de horário", e o Rafael concordou: "ficar só no e-mail não resolve as faltas. vamos de SMS". Sobre o provedor: "provedor externo, não vou inventar nada. olhei o Twilio, API simples e tem número brasileiro".

Implementação: `8aad430` (2020-03-12, `app/Lembretes/Canais/SmsTwilio.php` e `config/lembretes.php`) e `ecca671` (2020-03-16, canal padrão passa de `email` para `sms`). O rollout começou pelas 3 parceiras em 2020-03-16.

## Consequências

### Positivas

- O e-mail deixou de ser o canal padrão. O SMS não depende de o paciente abrir a caixa de entrada.
- Desde a [ADR-015](ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md), o SMS continua como fallback do WhatsApp (`config/lembretes.php`: `'canais' => ['whatsapp', 'sms']`).

### Negativas

- Custo por mensagem: "uns centavos" (Marcos, 2020-03-11). Em 2023, o Rafael apontou o SMS como "caro por mensagem" e menos lido que o WhatsApp. No piloto, as faltas ficaram em 18% com SMS (#geral, 2023-09-12).
- Dependência de um provedor externo. Quando o Twilio ficou instável, jobs ficaram presos e alguns SMS saíram repetidos (#arquitetura, 2024-03-12).
- Problemas de formato de telefone, como números sem DDD (`13eb367`). O HEAD normaliza para E.164 em `app/Lembretes/Telefone.php`.

## Needs Input

- **Needs Input:** se outros provedores de SMS foram comparados com o Twilio, e por quais critérios além de "API simples e tem número brasileiro".
- **Needs Input:** o custo por SMS e a planilha que o Marcos mandou à CEO não estão nas fontes.

## Evidências

- Rastro: `contexto/slack/arquitetura.md`, 2020-03-10 a 2020-03-16.
- Rastro: `contexto/slack/geral.md`, 2023-09-12.
- Commits: `8aad430`, `ecca671`, `13eb367`, `4c4d6a8`.
- Arquivos: `app/Lembretes/Canais/SmsTwilio.php`, `config/lembretes.php`, `app/Lembretes/Telefone.php`.
