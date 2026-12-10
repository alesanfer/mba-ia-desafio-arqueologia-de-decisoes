# HLD: Horalis (estado atual)

> **Escopo:** o sistema como está no HEAD do repositório (último commit de código: `989d7cc`, 2025-11-18), conferido no código.
> O que só aparece nos rastros, como a infraestrutura de produção, está marcado com a fonte e a data, porque o repositório só traz o ambiente de desenvolvimento.
> O `docs/ARQUITETURA.md` (2019) descreve um sistema que **não existe mais** e não deve ser usado como referência do estado atual.
> Decisões citadas: [índice das ADRs](adrs/README.md). Diagramas: [C4](c4/).

## 1. Objetivo técnico

A Horalis é um SaaS multi-clínica de agendamento. Tecnicamente, o sistema precisa:

- oferecer à equipe de cada clínica (recepção, profissionais, admin) um **painel web** de agenda, pacientes, agendamentos, anexos e lista de espera;
- oferecer ao **app do paciente** uma API estável para ver horários livres, marcar, reagendar, listar e cancelar consultas, sem quebrar versões antigas do app instaladas;
- enviar **lembretes automáticos** das consultas das próximas 24 horas por WhatsApp, com fallback para SMS;
- **isolar os dados de cada clínica** num banco compartilhado, protegendo dados sensíveis de saúde (LGPD);
- escalar horizontalmente a aplicação atrás de um balanceador, sem estado local.

## 2. Arquitetura geral

Monólito Laravel 10 / PHP 8.2 ([ADR-001](adrs/ADR-001-monolito-laravel-com-blade-renderizado-no-servidor.md)). A mesma base de código roda em três papéis de processo:

| Processo | Comando | Função |
|---|---|---|
| **app** (PHP-FPM) | `php-fpm` (`docker/Dockerfile`) | Painel Blade (`routes/web.php`) e API REST `/api/v1` (`routes/api.php`) ([ADR-008](adrs/ADR-008-api-rest-versionada-na-url-no-monolito.md)) |
| **worker** | `php artisan queue:work redis --queue=notificacoes,default --tries=3 --timeout=60` | Consome os jobs de lembrete ([ADR-005](adrs/ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)) |
| **scheduler** | `php artisan schedule:work` | Dispara `lembretes:enfileirar` a cada 10 minutos (`app/Console/Kernel.php`) |

Infraestrutura de apoio:

- **nginx** na frente do PHP-FPM, por FastCGI;
- **PostgreSQL**, com schema único e `tenant_id` ([ADR-002](adrs/ADR-002-postgresql-como-banco-de-dados.md), [ADR-014](adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md));
- **Redis**, para fila, sessão e cache ([ADR-005](adrs/ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md), [ADR-012](adrs/ADR-012-sessoes-no-redis.md));
- **S3**, para os anexos ([ADR-011](adrs/ADR-011-anexos-no-s3-com-url-pre-assinada.md)).

```text
navegador (equipe) ──HTTPS──▶ [balanceador] ──▶ nginx ──FastCGI──▶ app (Laravel/PHP-FPM) ──SQL──▶ PostgreSQL
app do paciente ────HTTPS/JSON (Bearer)──────▶     │                      │  │  └──S3 API──▶ S3 (anexos)
                                                    │                      │  └──RESP──▶ Redis (sessão, cache, fila)
navegador ◀──── redirect para URL pré-assinada ◀────┘                      │
scheduler ──▶ lembretes:enfileirar ──▶ Redis (fila notificacoes) ──▶ worker ──HTTPS──▶ WhatsApp Cloud API (Meta) / Twilio (SMS)
app / worker ──HTTPS──▶ Sentry (erros)
```

### Ambientes

- **Desenvolvimento** (no repositório): `docker-compose.yml` com os serviços `nginx` (1.27), `app`, `worker`, `scheduler`, `postgres` (16), `redis` (7.2) e `s3`. Este último é um S3 local (s3mock) que cria o bucket `horalis-anexos` na subida. O entrypoint espera o banco e roda `migrate` e `db:seed` (`docker/entrypoint.sh`). Os testes usam o banco `horalis_test` (`docker/postgres/criar-banco-testes.sql`). Os canais de lembrete usam o driver `log` (`.env.example`).
- **Produção** (fora do repositório; fonte: `docs/postmortems/2022-04-12-deploy-travado.md` e #arquitetura 2021): AWS ([ADR-010](adrs/ADR-010-migracao-da-vps-para-a-aws.md)), com RDS PostgreSQL, ElastiCache Redis, bucket S3 privado com criptografia, duas instâncias da aplicação atrás de um balanceador, contêiner de worker e deploy por pipeline. *O retrato mais recente de produção nas fontes é de 2022. Não há infraestrutura como código no repositório para confirmá-lo hoje.*

## 3. Componentes

Componentes do container da aplicação (detalhados no [C3](c4/horalis-c3.puml)):

| Componente | Onde | Responsabilidade |
|---|---|---|
| Controllers do painel | `app/Http/Controllers/*Controller.php`, views em `resources/views/` | Login por sessão, agenda do dia, agendamentos e status, pacientes (busca por nome e por CPF), profissionais, anexos, lista de espera |
| Controllers da API v1 | `app/Http/Controllers/Api/V1/` | `AuthController` (emite token Sanctum), `HorarioController` (horários livres), `AgendamentoController` (listar, marcar, reagendar, cancelar). Respostas em `app/Http/Resources/AgendamentoResource.php` |
| Identificação da clínica (tenancy) | `app/Http/Middleware/IdentificarTenant.php`, `app/Tenancy/` | O middleware `tenant` define a clínica do usuário autenticado (equipe ou paciente) no `TenantContext`. A trait `BelongsToTenant` aplica o `TenantScope` e preenche o `tenant_id` ([ADR-014](adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)) |
| Serviço de disponibilidade | `app/Agenda/Disponibilidade.php` | Horários livres, conflito de horários e dias bloqueados (bloqueios e `config/feriados.php`). É usado pelo painel e pela API |
| Armazenamento de anexos | `app/Anexos/ArmazenamentoAnexos.php` | Grava no disco `s3` e gera URL temporária de 10 minutos ([ADR-011](adrs/ADR-011-anexos-no-s3-com-url-pre-assinada.md)) |
| Criptografia de dados sensíveis | casts `encrypted` em `app/Models/Paciente.php` e `app/Models/Agendamento.php`; `app/Criptografia/HashCpf.php` | `cpf` e `notas_clinicas` cifrados; `cpf_hash` (HMAC-SHA256) para busca ([ADR-013](adrs/ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md)) |
| Enfileiramento de lembretes | `app/Console/Commands/EnfileirarLembretes.php` | Para cada clínica, calcula "agora" no fuso dela, seleciona agendamentos ativos sem lembrete nas próximas 24 h e despacha um job, com trava `Cache::add` ([ADR-005](adrs/ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)) |
| Job de lembrete | `app/Jobs/EnviarLembreteAgendamento.php` | Fila `notificacoes`, 3 tentativas, timeout de 30 s, backoff de 30/120/300 s. Monta a mensagem e grava `lembrete_enviado_em` |
| Canais de lembrete | `app/Lembretes/` | `CanalLembrete` (interface, [ADR-006](adrs/ADR-006-interface-canallembrete-para-canais-de-lembrete.md)); `FabricaDeCanais` monta `CanalComFallback` com `WhatsAppCloud` e `SmsTwilio` ([ADR-007](adrs/ADR-007-sms-via-twilio-como-canal-de-lembrete.md), [ADR-015](adrs/ADR-015-whatsapp-cloud-api-como-canal-principal-com-fallback-para-sms.md)); `LogCanal` quando o driver é `log`; `Telefone` normaliza para E.164 |
| Eventos de agendamento | `app/Events/AgendamentoStatusAlterado.php`, `app/Listeners/` | Toda mudança de status (`Agendamento::alterarStatus`) dispara o evento. `RegistrarMudancaDeStatus` grava no log, e `AvisarListaEspera` marca `avisado_em` nas entradas da lista de espera quando há cancelamento. Os listeners são síncronos |
| Relatório de faltas | `app/Console/Commands/RelatorioFaltas.php` | `relatorios:faltas {clinica} --mes=`: taxa de faltas por profissional |
| Comando de manutenção | `app/Console/Commands/CriptografarDadosPacientes.php` | `pacientes:criptografar`, para a conversão de dados legados ([ADR-013](adrs/ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md)) |

## 4. Fluxo de requisição

### 4.1 Painel: marcar uma consulta

1. O navegador faz `POST /agendamentos` (HTTPS). O nginx repassa por FastCGI ao PHP-FPM. Em produção, há um balanceador antes, e `TrustProxies` confia no proxy.
2. Grupo `web`: cookies criptografados, sessão (lida do Redis), CSRF. Depois o middleware `auth` (guard `web`, sessão) e o `tenant` (`IdentificarTenant`), que coloca a clínica do usuário no `TenantContext`.
3. O `AgendamentoController` valida e usa `Disponibilidade` para checar o conflito. Os models com `BelongsToTenant` filtram e preenchem o `tenant_id` automaticamente.
4. O `Agendamento` é gravado no PostgreSQL. As mudanças de status posteriores disparam `AgendamentoStatusAlterado`.
5. Resposta HTML (Blade) ou redirect.

### 4.2 App do paciente: reagendar

1. Login: `POST /api/v1/auth/token` com `email`, `senha`, `clinica` (slug) e `dispositivo`. O controller define a clínica pelo slug, autentica o paciente e devolve um token Bearer (Sanctum, um por dispositivo) ([ADR-009](adrs/ADR-009-autenticacao-do-app-com-laravel-sanctum.md)).
2. `GET /api/v1/horarios?profissional_id&servico_id&data`, com o middleware `auth:sanctum`, o `tenant` (clínica do **dono do token**) e o throttle de 60 req/min. A resposta traz os horários livres no fuso da clínica.
3. `POST /api/v1/agendamentos` com `reagendar_de`. Numa transação com `lockForUpdate` no profissional, o sistema checa o conflito (409 se ocupado; 422 se fora da agenda), cria o novo agendamento e cancela o anterior, o que dispara o evento e o aviso à lista de espera.

### 4.3 Lembretes (assíncrono)

1. A cada 10 minutos, o `scheduler` roda `lembretes:enfileirar` (`withoutOverlapping`).
2. Para cada clínica: agendamentos `agendado`/`confirmado`, sem `lembrete_enviado_em`, com início entre agora e +24 h no fuso da clínica. Cada um ganha `Cache::add("lembretes:enfileirado:{id}")` e o despacho de `EnviarLembreteAgendamento` na fila `notificacoes` (Redis).
3. O `worker` executa o job: recarrega o agendamento, ignora se não está mais ativo ou se já foi lembrado, e chama `CanalLembrete`. O `CanalComFallback` tenta o WhatsApp (só se `aceita_whatsapp` e houver telefone) e, se falhar ou não se aplicar, o SMS via Twilio. Se tudo falhar, lança `FalhaNoEnvioDoLembrete` e o job entra em retry.
4. Em caso de sucesso, grava `lembrete_enviado_em`.

### 4.4 Anexos

- **Upload:** `POST /agendamentos/{id}/anexos` (até 10 MB; pdf/jpg/jpeg/png/txt). O arquivo vai para o S3 sob um prefixo da clínica e do agendamento.
- **Download:** `GET /anexos/{id}` confere o login e a clínica e responde com um redirect para uma URL pré-assinada válida por 10 minutos. O arquivo não passa pela aplicação.

## 5. Modelo de dados

Banco PostgreSQL **único, schema `public`**. Todas as tabelas da clínica têm `tenant_id` ([ADR-014](adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)). Na unificação, sete tabelas ganharam a coluna, anulável, com FK para `tenants` e índice: profissionais, serviços, disponibilidades, bloqueios, pacientes, agendamentos e anexos (`database/migrations/2022_06_09_162000_add_tenant_id_to_tabelas_da_clinica.php`, que também cria o único `(tenant_id, email)` em `pacientes`). `users` já tinha a coluna, e `lista_espera` nasceu com ela.

| Tabela | Principais colunas | Observações |
|---|---|---|
| `tenants` | `nome`, `slug`, `timezone` | A clínica. A coluna `schema` foi removida em 2022 |
| `users` | `tenant_id`, `name`, `email`, `password`, `papel` (admin, recepcao, profissional) | Equipe da clínica; login por sessão |
| `profissionais` | `tenant_id`, `nome`, `especialidade`, `registro`, `ativo` | |
| `servicos` | `tenant_id`, `nome`, `duracao_minutos` | A duração define o `fim` do agendamento |
| `disponibilidades` | `profissional_id`, `dia_semana`, `hora_inicio`, `hora_fim` | Faixas semanais |
| `bloqueios` | `profissional_id` (nulo = clínica toda), `data`, `data_fim`, `motivo` | Feriados vêm de `config/feriados.php` |
| `pacientes` | `tenant_id`, `nome`, **`cpf` (cifrado)**, **`cpf_hash`**, `telefone`, `email`, `data_nascimento`, `senha` (hash), `aceita_whatsapp` | Também é o "usuário" do app (Sanctum) |
| `agendamentos` | `tenant_id`, `paciente_id`, `profissional_id`, `servico_id`, `inicio`, `fim`, `status` (agendado, confirmado, cancelado, faltou, realizado), **`notas_clinicas` (cifrado)**, `link_teleconsulta`, `convenio`, `lembrete_enviado_em` | |
| `anexos` | `tenant_id`, `agendamento_id`, `caminho` (chave no S3), `nome_original`, `tipo`, `tamanho` | O binário fica no S3 |
| `lista_espera` | `tenant_id`, `paciente_id`, `profissional_id` (opcional), `servico_id`, `data_desejada`, `observacao`, `avisado_em` | |
| `personal_access_tokens` | `tokenable` (paciente), `name` (dispositivo), `token`, `abilities`, `last_used_at`, `expires_at` | Tokens Sanctum |
| `failed_jobs`, `password_resets` | padrão Laravel | |

Fora do banco: **Redis** (fila `notificacoes`/`default`, sessões, cache e travas de lembrete) e **S3** (binários dos anexos).

## 6. Interfaces públicas

**Painel web** (HTML, sessão + CSRF; middleware `auth` + `tenant`, exceto login e health):

| Método e rota | Uso |
|---|---|
| `GET/POST /login`, `POST /logout` | Autenticação da equipe |
| `GET /agenda` | Agenda do dia (`/` redireciona para cá) |
| `GET /agendamentos/novo`, `POST /agendamentos`, `PATCH /agendamentos/{id}/status` | Agendamentos |
| `POST /agendamentos/{id}/anexos`, `GET /anexos/{id}` | Anexos (download por redirect para URL pré-assinada) |
| `GET /pacientes`, `GET /pacientes/busca` (CPF), `GET /pacientes/{id}`, `POST /pacientes` | Pacientes |
| `GET /profissionais`, `GET /lista-espera` | Consultas |
| `GET /health` | Health check: `{"status":"ok"}`, sem autenticação |

**API REST v1** para o app do paciente (JSON; `/api/v1`; versão na URL, contrato estável, [ADR-008](adrs/ADR-008-api-rest-versionada-na-url-no-monolito.md)):

| Método e rota | Autenticação | Descrição |
|---|---|---|
| `POST /api/v1/auth/token` | pública | `email`, `senha`, `clinica`, `dispositivo?` → `201 {token, tipo: "Bearer", paciente}`; 422 se as credenciais forem inválidas |
| `GET /api/v1/horarios` | Bearer | `profissional_id`, `servico_id`, `data` (não pode ser passada) → horários livres `HH:MM` |
| `GET /api/v1/agendamentos` | Bearer | Agendamentos do paciente, paginados (20) |
| `POST /api/v1/agendamentos` | Bearer | `profissional_id`, `servico_id`, `inicio` (`Y-m-d H:i`), `convenio?`, `reagendar_de?` → 201; 409 se ocupado; 422 se fora da agenda |
| `DELETE /api/v1/agendamentos/{id}` | Bearer | Cancela (204). Agendamento de outro paciente → 404 |

**Integrações de saída:**

- WhatsApp Cloud API: `graph.facebook.com/{versão}/{phone_number_id}/messages`, template `lembrete_consulta`, `pt_BR`;
- Twilio: `api.twilio.com/2010-04-01/Accounts/{sid}/Messages.json`;
- S3 API;
- Sentry.

**Interfaces de linha de comando** (operação):

- `lembretes:enfileirar`, agendado;
- `relatorios:faltas {clinica} --mes=AAAA-MM`;
- `pacientes:criptografar`.

## 7. Escalabilidade

- **Aplicação sem estado local:** sessão no Redis ([ADR-012](adrs/ADR-012-sessoes-no-redis.md)) e anexos no S3 ([ADR-011](adrs/ADR-011-anexos-no-s3-com-url-pre-assinada.md)) permitem várias instâncias atrás do balanceador. Produção tinha duas instâncias em 2022.
- **Trabalho assíncrono:** o envio de lembretes sai da requisição e do scheduler e vai para a fila. É possível escalar o número de workers. A trava por agendamento evita duplicidade ([ADR-005](adrs/ADR-005-fila-redis-com-worker-dedicado-para-lembretes.md)).
- **Banco:** com schema único, cada migration roda uma vez, independentemente do número de clínicas. A base passou de 380 clínicas em 2022 para 900 em 2025-02 (#geral). Todas as tabelas da clínica têm índice em `tenant_id` ([ADR-014](adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)).
- **Limites conhecidos:**
  - `lembretes:enfileirar` percorre todas as clínicas em sequência, num único processo, a cada 10 minutos;
  - a busca por nome usa `ilike '%termo%'`, sem índice de texto (um teste com Meilisearch em 2023 foi revertido sem virar decisão, ver os [candidatos descartados](adrs/README.md#candidatos-avaliados-que-não-viraram-adr));
  - o RDS tem limite de conexões (ata de 2022-05-20);
  - API com throttle de 60 req/min por usuário ou IP.

## 8. Segurança

- **Isolamento entre clínicas:** feito na aplicação. O `TenantScope` é global nos 9 models da clínica, e o middleware `tenant` deriva a clínica do usuário autenticado: na API, do dono do token, nunca de um header ([ADR-014](adrs/ADR-014-schema-unico-com-tenant-id-e-escopo-global.md)). Testes em `tests/Feature/Tenancy/`.
- **Dados sensíveis (LGPD):**
  - `cpf` e `notas_clinicas` são cifrados na aplicação com a `APP_KEY` (cast `encrypted`);
  - a busca por CPF usa o HMAC-SHA256 com `CPF_HASH_KEY`;
  - o CPF fica fora da serialização (`$hidden`);
  - ver [ADR-013](adrs/ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md).
- **Autenticação:**
  - equipe: sessão (cookie criptografado, CSRF, regeneração no login);
  - paciente: Sanctum, com token opaco por dispositivo ([ADR-009](adrs/ADR-009-autenticacao-do-app-com-laravel-sanctum.md)) e senha com hash.
- **Anexos:** bucket privado; download só por URL pré-assinada de 10 minutos, gerada depois de checar login e clínica; tipos e tamanho validados no upload.
- **Rede e borda:** nginx nega arquivos ocultos e limita o corpo a 20 MB. `TrustProxies` confia em qualquer proxy (`'*'`), o que pressupõe que só o balanceador alcança a aplicação.
- **Segredos:** credenciais de Twilio, WhatsApp, AWS, Sentry e as chaves de criptografia vêm do `.env`. O `.env.example` traz valores **apenas de desenvolvimento**.

## 9. Observabilidade

- **Erros:** Sentry (`sentry/sentry-laravel` 4). Toda exceção reportável é enviada em `app/Exceptions/Handler.php`. Tracing desligado por padrão (`SENTRY_TRACES_SAMPLE_RATE=0`) e `send_default_pii` falso. No incidente de 2022, o Sentry detectou o problema em 2 minutos (postmortem).
- **Logs:** canal `stderr` (`LOG_CHANNEL=stderr`, desde a ida para contêineres e balanceador). São coletados pelo ambiente de execução. Eventos de negócio logados:
  - mudança de status de agendamento, com clínica, de/para e usuário;
  - aviso à lista de espera;
  - falha por canal de lembrete (`warning`);
  - lembrete em modo `log`.
- **Saúde:** `GET /health` para o balanceador e healthchecks dos serviços no compose (`pg_isready`, `redis-cli ping` e arquivo de prontidão do `app`).
- **Fila:** jobs que esgotam as tentativas vão para `failed_jobs` e podem ser reprocessados com `queue:retry`.
- **Lacunas:**
  - não há métricas de negócio exportadas, como taxa de entrega por canal ou fila pendente;
  - o alerta de "mais de 500 eventos em 5 minutos" no Sentry, ação do postmortem de 2022, não tem evidência no repositório.

## 10. Riscos

Riscos observados no HEAD. São avaliação deste documento, não decisões registradas.

| # | Risco | Evidência | Impacto |
|---|---|---|---|
| R1 | **Vazamento entre clínicas por consulta fora do escopo global.** O isolamento depende de toda consulta passar pelo `TenantScope`. Há `DB::table` sem escopo (`CriptografarDadosPacientes`) e filtros manuais por `tenant_id` (`EnfileirarLembretes`, `RelatorioFaltas`, `AvisarListaEspera`) | Ata de 2022-05-20 (risco previsto); código citado | Exposição de dados de saúde de outra clínica (LGPD) |
| R2 | **Escopo inativo fora de requisições.** O `TenantScope` só filtra quando o `TenantContext` está definido. Em comandos e jobs, ele não é definido, e qualquer consulta nova nesses pontos sem filtro manual enxerga todas as clínicas | `app/Tenancy/TenantScope.php` (`if ($contexto->ativo())`) | Igual a R1 |
| R3 | **Tokens do app sem expiração.** `config/sanctum.php` tem `'expiration' => null`, e não há rota nem comando para revogar tokens de um paciente, requisito citado na escolha do Sanctum | [ADR-009](adrs/ADR-009-autenticacao-do-app-com-laravel-sanctum.md) | Celular perdido mantém o acesso indefinidamente |
| R4 | **Papéis não aplicados.** `users.papel` existe, mas não há autorização por papel nas rotas: só é exibido no layout | `resources/views/layouts/painel.blade.php`; `routes/web.php` sem `can:` | Profissional ou recepção com o mesmo acesso de admin |
| R5 | **Chaves de criptografia.** Perder ou trocar `APP_KEY` torna `cpf` e `notas_clinicas` ilegíveis. Perder `CPF_HASH_KEY` quebra a busca por CPF. Não há registro de guarda ou rotação | [ADR-013](adrs/ADR-013-criptografia-de-cpf-e-notas-clinicas-em-nivel-de-campo.md) | Perda de dados ou de funcionalidade |
| R6 | **Redis como ponto único** para fila, sessão, cache e trava de lembretes | `.env.example`, `config/cache.php` | Queda derruba login e lembretes juntos |
| R7 | **Dependência de dois provedores de mensagem** e de template aprovado pela Meta. O fallback cobre falha de um, não dos dois | `app/Lembretes/CanalComFallback.php` | Lembretes não enviados e aumento de faltas |
| R8 | **Lembrete marcado só depois do envio.** Se o provedor aceitar a mensagem e o job falhar antes de gravar `lembrete_enviado_em`, o retry reenvia. Já ocorreu com timeouts em 2024 | #arquitetura 2024-03-12; `EnviarLembreteAgendamento` | Mensagens duplicadas |
| R9 | **Documentação desatualizada.** O `docs/ARQUITETURA.md` descreve schema por clínica, e-mail síncrono, disco local, sessão em arquivo e VPS; agentes de IA e pessoas novas podem tomá-lo como vigente | Comparação com este HLD | Mudanças propostas sobre premissas falsas |
| R10 | **Produção sem retrato verificável.** Não há IaC nem documentação de produção posterior a 2022 | Ausência no repositório | Este HLD pode divergir de produção |
| R11 | **Deploy com migration ainda arriscado.** Com schema único, uma migration lenta (índice em tabela grande) bloqueia todas as clínicas de uma vez. Não há evidência de que a pausa do worker durante deploys, ação do postmortem, foi feita | Postmortem 2022-04-12 (ações) | Indisponibilidade geral durante o deploy |
| R12 | **Busca por nome sem tolerância a erros** e sem índice de texto, problema que motivou o teste revertido de 2023 | `PacienteController`; [candidatos descartados](adrs/README.md#candidatos-avaliados-que-não-viraram-adr) | Experiência ruim na recepção; custo cresce com a base |
