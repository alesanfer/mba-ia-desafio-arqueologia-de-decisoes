# Decisões arquiteturais da Horalis (2019–2025)

Porta de entrada das ADRs reconstruídas a partir do código, do histórico do git e dos rastros (`contexto/`, `docs/ARQUITETURA.md`, `docs/postmortems/`). As ADRs seguem o formato MADR, em português, e cada uma cita os commits e arquivos em que se apoia. **Needs Input** marca o que as fontes não respondem.

- Visão do sistema de hoje: [HLD](../HLD.md) e [diagramas C4](../c4/).
- Rascunho do levantamento e erros da IA corrigidos: [_mapeamento.md](_mapeamento.md).
- Verificação automática (numeração, datas, hashes, caminhos, relações e diagrama): `bash docs/adrs/_verificar.sh`.

## Linha do tempo

| ADR | Título | Status | Data |
|---|---|---|---|
| [ADR-001](ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md) | Monólito Laravel com telas Blade renderizadas no servidor | Accepted | 2019-04-01 |
| [ADR-002](ADR-002-postgresql-como-banco-de-dados.md) | PostgreSQL como banco de dados | Accepted | 2019-04-01 |
| [ADR-003](ADR-003-isolamento-de-clinicas-por-schema-no-postgresql.md) | Isolamento das clínicas por schema no PostgreSQL | Superseded | 2019-04-02 |
| [ADR-004](ADR-004-envio-sincrono-de-lembretes-por-comando-agendado.md) | Envio síncrono de lembretes por comando agendado no cron | Superseded | 2019-06-03 |
| [ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md) | Fila no Redis com worker dedicado para os lembretes | Accepted | 2020-02-12 |
| [ADR-006](ADR-006-interface-canallembrete-para-canais-de-lembrete.md) | Interface `CanalLembrete` para os canais de lembrete | Accepted | 2020-03-10 |
| [ADR-007](ADR-007-sms-via-twilio-como-canal-de-lembrete.md) | SMS via Twilio como canal dos lembretes | Accepted | 2020-03-10 |
| [ADR-008](ADR-008-api-rest-versionada-na-url-no-monolito.md) | API REST versionada na URL (`/api/v1`) dentro do monólito | Accepted | 2021-02-17 |
| [ADR-009](ADR-009-autenticacao-do-app-com-laravel-sanctum.md) | Autenticação do app do paciente com Laravel Sanctum | Accepted | 2021-02-17 |
| [ADR-010](ADR-010-migracao-da-vps-para-a-aws.md) | Migração da hospedagem de uma VPS para a AWS | Accepted | 2021-06-07 |
| [ADR-011](ADR-011-anexos-no-s3-com-url-pre-assinada.md) | Anexos no S3 com download por URL pré-assinada | Accepted | 2021-08-10 |
| [ADR-012](ADR-012-sessoes-no-redis.md) | Sessões do painel no Redis | Accepted | 2021-08-10 |
| [ADR-013](ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md) | Criptografia de CPF e notas clínicas em nível de campo, com hash para busca | Accepted | 2022-05-04 |
| [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md) | Schema único com `tenant_id` e escopo global na aplicação | Accepted | 2022-05-20 |
| [ADR-015](ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md) | WhatsApp pela Cloud API da Meta como canal principal, com fallback para SMS | Accepted | 2023-09-12 |

```mermaid
timeline
    title Decisões da Horalis
    2019 : ADR-001 Monólito Laravel e Blade
         : ADR-002 PostgreSQL
         : ADR-003 Schema por clínica
         : ADR-004 Lembretes síncronos no cron
    2020 : ADR-005 Fila Redis e worker
         : ADR-006 Interface CanalLembrete
         : ADR-007 SMS via Twilio
    2021 : ADR-008 API REST v1
         : ADR-009 Sanctum
         : ADR-010 VPS para AWS
         : ADR-011 Anexos no S3
         : ADR-012 Sessões no Redis
    2022 : ADR-013 Criptografia por campo
         : ADR-014 Schema único com tenant_id
    2023 : ADR-015 WhatsApp com fallback SMS
```

### Pontos de atenção registrados nas ADRs

- **Needs Input** (as fontes não respondem):
  - motivo do PostgreSQL ([ADR-002](ADR-002-postgresql-como-banco-de-dados.md));
  - motivo, opções e decisores da ida para a AWS ([ADR-010](ADR-010-migracao-da-vps-para-a-aws.md));
  - abandono do GraphQL previsto em 2019 ([ADR-008](ADR-008-api-rest-versionada-na-url-no-monolito.md));
  - alternativas de provedor de SMS ([ADR-007](ADR-007-sms-via-twilio-como-canal-de-lembrete.md));
  - entre outros pontos menores, indicados em cada ADR.
- **Divergência entre fontes:**
  - motivo da unificação dos schemas: a ata de 2022 diz deploy, e o #geral de 2023 diz custo. Adotada a ata ([ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md));
  - GraphQL anunciado no `docs/ARQUITETURA.md` contra o REST decidido em 2021 ([ADR-008](ADR-008-api-rest-versionada-na-url-no-monolito.md)).

## Relações entre as ADRs

Cada seta corresponde a uma relação declarada nos metadados das ADRs, uma seta por par. Em verde estão as decisões vigentes e em cinza as substituídas.

```mermaid
graph LR
    ADR001["ADR-001<br/>Monólito Laravel + Blade"]
    ADR002["ADR-002<br/>PostgreSQL"]
    ADR003["ADR-003<br/>Schema por clínica"]
    ADR004["ADR-004<br/>Lembretes síncronos no cron"]
    ADR005["ADR-005<br/>Fila Redis + worker"]
    ADR006["ADR-006<br/>Interface CanalLembrete"]
    ADR007["ADR-007<br/>SMS via Twilio"]
    ADR008["ADR-008<br/>API REST /api/v1"]
    ADR009["ADR-009<br/>Sanctum"]
    ADR010["ADR-010<br/>VPS → AWS"]
    ADR011["ADR-011<br/>Anexos no S3"]
    ADR012["ADR-012<br/>Sessões no Redis"]
    ADR013["ADR-013<br/>Criptografia por campo"]
    ADR014["ADR-014<br/>Schema único + tenant_id"]
    ADR015["ADR-015<br/>WhatsApp + fallback SMS"]

    ADR014 ==>|supersedes| ADR003
    ADR005 ==>|supersedes| ADR004
    ADR015 -->|amends| ADR007
    ADR014 -->|amends| ADR009
    ADR003 -.->|depends on| ADR002
    ADR007 -.->|depends on| ADR006
    ADR015 -.->|depends on| ADR006
    ADR009 -.->|depends on| ADR008
    ADR011 -.->|depends on| ADR010
    ADR012 -.->|depends on| ADR010
    ADR014 -.->|depends on| ADR013
    ADR008 ---|relates to| ADR001
    ADR010 ---|relates to| ADR005
    ADR012 ---|relates to| ADR005

    classDef vigente fill:#e6f4ea,stroke:#2e7d32,color:#1b1b1b
    classDef substituida fill:#eeeeee,stroke:#757575,color:#555555
    class ADR001,ADR002,ADR005,ADR006,ADR007,ADR008,ADR009,ADR010,ADR011,ADR012,ADR013,ADR014,ADR015 vigente
    class ADR003,ADR004 substituida
```

Legenda: `==>` supersedes; `-->` amends; `-.->` depends on; `---` relates to.

## Candidatos avaliados que não viraram ADR

Critério: a regra dos 3 Es. Para virar ADR, a decisão precisa ser **estrutural** (afeta a forma do sistema e é cara de reverter), **evidente** (há prova de que foi uma escolha, não um acaso) e **estável** (durou o bastante para moldar o sistema).

| Candidato | Evidência | Por que ficou de fora (3 Es) |
|---|---|---|
| Upgrades do Laravel e do PHP (5.8 → 6 → 8 → 9 → 10; PHP 7.4 → 8.2) | `5f57d55`, `2069974`, `9cae2ef`, `40d1dc9`; #arquitetura 2023-07-05 | **Não estrutural.** É manutenção da mesma escolha de framework ([ADR-001](ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md)), sem alternativa avaliada e sem mudança de forma no sistema. |
| Versionar o `composer.lock` a partir do Laravel 10 | #arquitetura 2023-07-05 ("o composer.lock vai passar a ser versionado"); `40d1dc9` | **Não estrutural.** É prática de build e de reprodutibilidade de dependências, sem efeito na arquitetura. |
| Troca do php-cs-fixer pelo Pint | `d179407`, `97ab0bf`; #geral 2023-01-10 | **Não estrutural.** Ferramenta de formatação de código. |
| Versões de PostgreSQL e Redis, imagens com tag fixa | `ea99585`, `3962b4f`, `c83bd4a`, `989d7cc` | **Não estrutural.** Atualizações de versão das mesmas tecnologias ([ADR-002](ADR-002-postgresql-como-banco-de-dados.md), [ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)). |
| Ajuste de `timeout`, `tries` e `backoff` dos jobs | `83763e2`; #arquitetura 2024-03-12 | **Não estrutural.** Ajuste operacional dentro da [ADR-005](ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md), registrado como consequência nela. |
| Scheduler em contêiner próprio, rota `/health`, gzip no nginx, entrypoint que espera o banco | `d93c79b`, `3f8c39d`, `239b90b`, `eff7ee9` | **Não estrutural.** Ajustes de infraestrutura e de ambiente sem alternativa debatida. O scheduler em contêiner é consequência registrada na [ADR-010](ADR-010-migracao-da-vps-para-a-aws.md). |
| Busca de pacientes com Laravel Scout e Meilisearch (teste de 2023) | `a08461f`, `0494bd3`, `8629f57`, revertidos em `a9de541`, `307e564`, `c99efbb` (2023-06-06); #geral 2023-05-09 a 2023-06-07 | **Não estável e não estrutural.** Foi uma prova temporária, autorizada como teste ("duas semanas e a gente decide", Rafael, #geral 2023-05-09), e revertida por inteiro quatro semanas depois. Não deixou nada no sistema nem mudou a forma dele: a busca continua no banco ([ADR-002](ADR-002-postgresql-como-banco-de-dados.md)). A limitação da busca por nome aparece como risco no [HLD](../HLD.md). |
| Remoção do canal de e-mail dos lembretes | `5b4aca3` (2023-12-05); `ecca671`; `16d93d2` | **Não evidente como decisão.** O e-mail deixou de ser o padrão em 2020 (`ecca671`, [ADR-007](ADR-007-sms-via-twilio-como-canal-de-lembrete.md)) e ficou inalcançável em `16d93d2` ([ADR-015](ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md)). O commit de 2023-12 só apaga código morto. |
| Remoção do mailhog do compose | `9ca4b39` (2024-06-11) | **Não estrutural.** Ferramenta do ambiente de desenvolvimento; o diff só troca `MAIL_MAILER` para `log`. |
| Evento `AgendamentoStatusAlterado` com listeners (log de status e aviso à lista de espera) | `8aad4ed`, `9c5c3ab`, `3f24942` | **Não evidente.** Nenhum rastro discute a escolha. É um padrão interno do framework usado em uma única funcionalidade, sem alternativa registrada. Aparece no [HLD](../HLD.md) como componente. |
| Extração da disponibilidade para um serviço (`app/Agenda/Disponibilidade.php`) | `e3b2252`, `8cd4f7d` | **Não estrutural.** Refatoração interna que unifica o cálculo de horários do painel e da API, sem mudar containers, dados ou interfaces. |
| Sentry para erros | `2bc64ae` (2019-09-10), `4e03756` | **Não evidente.** Nenhuma fonte registra a escolha nem alternativas, só o uso (postmortem de 2022). Aparece no HLD e no C4 como sistema externo. |
| Correção do fuso dos lembretes | `81c9949`; #geral 2022-11-08 | **Não é decisão.** É correção de bug, consequência registrada na [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md). |
| Deploy fora do horário comercial e congelamento de fim de ano | Postmortem 2022-04-12 (ações); #arquitetura 2022-12-15; #geral 2024-12-13 | **Não estrutural.** Regra de processo, não de arquitetura. |
| Tenant da API identificado pelo dono do token (fim do header `X-Clinica`) | `9356b12` (2022-07-12) | **Não estrutural por si só.** É a implementação, na API, do modelo decidido na [ADR-014](ADR-014-schema-unico-com-tenant-id-e-escopo-global.md) ("ou do token, na API"), registrada lá como emenda à [ADR-009](ADR-009-autenticacao-do-app-com-laravel-sanctum.md). |
