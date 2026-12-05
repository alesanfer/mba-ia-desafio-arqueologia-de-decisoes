# ADR-016: WhatsApp pela Cloud API da Meta como canal principal, com fallback para SMS

- **Status:** Accepted
- **Data:** 2023-09-12
- **Decisores:** Rafael Lima, Juliana Prado, Marcos Teixeira
- **Relações:**
  - amends [ADR-007](ADR-007-sms-via-twilio-como-canal-de-lembrete.md)
  - depends on [ADR-006](ADR-006-interface-canallembrete-para-canais-de-lembrete.md)

## Contexto e problema

Desde 2020, os lembretes saíam por SMS ([ADR-007](ADR-007-sms-via-twilio-como-canal-de-lembrete.md)). As clínicas pediam WhatsApp desde então, mas o canal oficial era "bem burocrático" (#arquitetura, 2020-03-10).

Em 2023, um piloto com 40 clínicas, em julho e agosto, mediu a queda das faltas de 18% para 11% (Rafael, #geral 2023-09-12). Sobre ficar só no SMS: "o SMS é o 18% do piloto. é caro por mensagem e paciente lê muito menos que whatsapp" (Rafael).

## Opções consideradas

1. Continuar só com SMS.
2. WhatsApp por um BSP (provedor intermediário de WhatsApp Business).
3. WhatsApp direto pela Cloud API da Meta.

## Decisão

Opção 3, com WhatsApp como canal principal em todas as clínicas e SMS como fallback: "o whatsapp só vai pra paciente com `aceita_whatsapp` marcado. sem aceite, ou se a mensagem falhar, sai SMS como antes" (Rafael, #geral 2023-09-12).

Sobre os BSPs: "olhamos dois BSPs. cobram por mensagem em cima do que a meta já cobra, e seria mais um intermediário guardando dado de paciente" (Juliana). Sobre a Cloud API: "ficou simples: template aprovado no gerenciador da Meta e uma chamada HTTP por lembrete" (Rafael).

Implementação:

- `174d1ba` (2023-09-05): `app/Lembretes/Canais/WhatsAppCloud.php`;
- `e1dc55f` (2023-09-06): opt-in `aceita_whatsapp` no cadastro;
- `16d93d2` (2023-09-12): `app/Lembretes/FabricaDeCanais.php` e `app/Lembretes/CanalComFallback.php`, com `config/lembretes.php` passando a `'canais' => ['whatsapp', 'sms']`;
- `0e38e8f`: testes do fallback.

## Consequências

### Positivas

- Faltas menores nas clínicas do piloto (18% para 11%).
- Entrou "como mais uma implementação do `CanalLembrete`" ([ADR-006](ADR-006-interface-canallembrete-para-canais-de-lembrete.md)), quase sem mexer no job.
- Sem intermediário extra guardando dado de paciente.
- O SMS segue como rede de segurança: `CanalComFallback` tenta os canais em ordem e só falha se nenhum conseguir (`FalhaNoEnvioDoLembrete`).

### Negativas

- Depende de template aprovado pela Meta e de dois provedores externos (Meta e Twilio).
- Exige consentimento explícito do paciente (`aceita_whatsapp`). No lançamento, o aceite só existia no painel; no app, ficou "na próxima versão" (Beatriz). As fontes não confirmam se entrou.
- Com o fallback, um paciente sem aceite continua no canal mais caro e menos lido.
- A cadeia `whatsapp > sms` deixou o canal de e-mail inalcançável: o `EmailCanal` só foi apagado depois, em `5b4aca3` (2023-12-05).

## Evidências

- Rastro: `contexto/slack/geral.md`, 2023-09-12 (anúncio, números, opções e motivos).
- Rastro: `contexto/slack/arquitetura.md`, 2020-03-10 (pedido de WhatsApp desde 2020).
- Commits: `174d1ba`, `e1dc55f`, `16d93d2`, `0e38e8f`, `5b4aca3`.
- Arquivos: `app/Lembretes/Canais/WhatsAppCloud.php`, `app/Lembretes/CanalComFallback.php`, `app/Lembretes/FabricaDeCanais.php`, `config/lembretes.php`, `database/migrations/2023_09_06_104000_add_aceita_whatsapp_to_pacientes_table.php`.
